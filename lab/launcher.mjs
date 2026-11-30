import {spawn} from 'node:child_process';
import {createInterface} from 'node:readline';
import {lstat, readFile, rename, writeFile} from 'node:fs/promises';
import {createWriteStream} from 'node:fs';
import {join, resolve} from 'node:path';
import {fileURLToPath} from 'node:url';
import {parseArgs} from 'node:util';
import {acquireLock, checkDataDisk, loadInstance, saveHostKey, verifyBundle} from './lib.mjs';

const root = fileURLToPath(new URL('.', import.meta.url));
const {values} = parseArgs({
  options: {instance: {type: 'string'}, cpus: {type: 'string', default: '1'}, help: {type: 'boolean'}},
});
if (values.help) {
  console.log('Usage: node launcher.mjs [--instance PATH] [--cpus COUNT]\nDefaults: instances/default beside this launcher and 1 CPU. Use a new directory for a fresh lab.');
  process.exit(0);
}
if (Number(process.versions.node.split('.')[0]) < 24) throw new Error('Node.js 24 or newer is required.');
const cpus = Number(values.cpus);
if (!/^\d+$/.test(values.cpus) || cpus < 1 || cpus > 16) {
  console.error('--cpus must be an integer from 1 to 16.');
  process.exit(1);
}

let lock, child, completion, log, stopping = false, forced = false, poweredOff = false, ready = false, readinessError;
const started = performance.now();
let peakRss = process.memoryUsage().rss;
const metrics = setInterval(() => {peakRss = Math.max(peakRss, process.memoryUsage().rss);}, 1000);
metrics.unref();
function shutdown() {
  if (stopping) {
    forced = true;
    console.error('Second interrupt: FORCED STOP. The filesystem may need recovery; the data disk is retained.');
    child?.stdin.write('force\n');
  } else {
    stopping = true;
    console.log('Requesting guest poweroff and waiting for disk flushes. Press Ctrl+C again only to force a stop.');
    child?.stdin.write('poweroff\n');
  }
}
process.on('SIGINT', shutdown);
process.on('SIGTERM', shutdown);

async function seed(runtime, path) {
  const job = spawn(runtime, ['--seed', path], {stdio: ['ignore', 'ignore', 'inherit']});
  await new Promise((resolve, reject) => {
    job.once('error', reject);
    job.once('exit', (code, signal) => code === 0 ? resolve() : reject(new Error(`Disk seed failed: ${code ?? signal}`)));
  });
}

try {
  lock = await acquireLock(resolve(values.instance || join(root, 'instances/default')));
  console.log('Verifying bundle checksums…');
  await verifyBundle(root);
  const runtimeInfo = JSON.parse(await readFile(join(root, 'runtime.json'), 'utf8'));
  const runtime = join(root, runtimeInfo.executables[`${process.platform}-${process.arch}`]);
  const state = await loadInstance(lock.directory);
  const disk = join(lock.directory, 'data.ext4');
  try {await lstat(disk);}
  catch (error) {
    if (error.code !== 'ENOENT') throw error;
    const temporary = join(lock.directory, 'new-data.ext4');
    await seed(runtime, temporary);
    await rename(temporary, disk);
  }
  await checkDataDisk(disk);
  if (stopping) throw new Error('Startup cancelled before boot.');
  log = createWriteStream(join(lock.directory, 'console.log'), {flags: 'a', mode: 0o600});
  log.on('error', error => {console.error(`Console log: ${error.message}`); if (!stopping) shutdown();});
  console.log(`Booting NixOS with Go Unkernel using 3072 MiB and ${cpus} guest CPU${cpus === 1 ? '' : 's'}.`);
  child = spawn(runtime, ['--root', join(root, 'assets/root.ext4'), '--data', disk, '--cpus', String(cpus)], {
    stdio: ['pipe', 'pipe', 'pipe'], detached: process.platform !== 'win32',
  });
  child.stdin.on('error', () => {});
  child.stderr.on('data', bytes => {log.write(bytes); process.stdout.write(bytes);});
  const lines = createInterface({input: child.stdout});
  // Serialize readiness work so host identity is pinned before reporting ready.
  let events = Promise.resolve();
  lines.on('line', line => {
    events = events.then(async () => {
      const event = JSON.parse(line);
      if (event.event === 'ready') {
        await saveHostKey(lock.directory, event.hostKey);
        ready = true;
        if (!stopping) console.log(`\nLab ready in ${((performance.now() - started) / 1000).toFixed(1)}s.\nSSH configuration: ${join(lock.directory, 'ssh_config')}\nProject: /home/student/lab\nApplication: http://127.0.0.1:8080\nOpenObserve: http://127.0.0.1:5080\nRun docker compose up --build -d in the guest project. Ctrl+C requests clean shutdown.`);
      } else if (event.event === 'poweroff') poweredOff = true;
      else throw new Error('Unknown Go runtime event.');
    }).catch(error => {readinessError = error; if (!stopping) shutdown();});
  });
  completion = new Promise((resolve, reject) => {
    child.once('error', reject);
    child.once('close', (code, signal) => resolve({code, signal}));
  });
  child.stdin.write(JSON.stringify(state) + '\n');
  const result = await completion;
  await events;
  if (readinessError) throw readinessError;
  if (result.code !== 0 || !poweredOff || forced) throw new Error(`Guest stopped without clean poweroff (${result.code ?? result.signal}).`);
  if (!ready && !stopping) throw new Error('Guest powered off before successful provisioning. Inspect console.log.');
  console.log('Guest powered off; disk writes flushed.');
} catch (error) {
  console.error(error.message);
  process.exitCode = 1;
} finally {
  clearInterval(metrics);
  // Never release the disk while its Go process can still write to it.
  if (child && child.exitCode === null && child.signalCode === null && completion) {
    if (!stopping) shutdown();
    await completion.catch(() => {});
  }
  if (log) await new Promise(resolve => log.end(resolve));
  if (lock) {
    await writeFile(join(lock.directory, 'last-run.json'), JSON.stringify({
      date: new Date().toISOString(), durationSeconds: (performance.now() - started) / 1000,
      runtime: 'go-unkernel', cpus, launcherPeakRssBytes: peakRss,
      clean: poweredOff && !forced && process.exitCode !== 1,
      note: 'Node launcher RSS excludes the Go runtime child, VS Code and browser. Measure the full host process tree separately.',
    }, null, 2) + '\n', {mode: 0o600});
    await lock.release();
  }
}
