import {createServer} from 'node:net';
import {lstat, open, readFile, rename, writeFile} from 'node:fs/promises';
import {createWriteStream} from 'node:fs';
import {join, resolve} from 'node:path';
import {fileURLToPath} from 'node:url';
import {parseArgs} from 'node:util';
import {acquireLock, checkDataDisk, loadInstance, saveHostKey, verifyBundle} from './lib.mjs';

const root = fileURLToPath(new URL('.', import.meta.url));
const {values} = parseArgs({options: {instance: {type: 'string'}, help: {type: 'boolean'}}});
if (values.help) {
  console.log('Usage: node launcher.mjs [--instance PATH]\nDefault: instances/default beside this launcher. Use a new directory for a fresh lab.');
  process.exit(0);
}
if (Number(process.versions.node.split('.')[0]) < 24) throw new Error('Node.js 24 or newer is required.');

let lock, vm, log, stopping, exited = false, ready = false;
const servers = [], sockets = new Set();
const started = performance.now();
let peakRss = process.memoryUsage().rss;
const metrics = setInterval(() => {peakRss = Math.max(peakRss, process.memoryUsage().rss);}, 1000);
metrics.unref();

async function guest(file, args = [], options = {}) {
  const result = await vm.exec(file, args, {user: 'root', timeout: 600_000,
    signal: AbortSignal.timeout(600_000),
    env: {PATH: '/run/current-system/sw/bin:/run/wrappers/bin:/usr/bin:/bin'}, ...options});
  if (result.exitCode !== 0) throw new Error(`${file} failed (${result.exitCode}): ${result.stderr || result.stdout}`);
  return result.stdout;
}

async function forward(socket, port) {
  sockets.add(socket);
  socket.once('close', () => sockets.delete(socket));
  socket.on('error', () => {});
  if (!ready || stopping) {socket.destroy(); return;}
  let connection;
  try {
    connection = await vm.connect(port, {timeout: 15_000});
    const writer = connection.writable.getWriter(), reader = connection.readable.getReader();
    socket.once('close', () => {void connection.close().catch(() => {});});
    socket.on('data', bytes => {
      socket.pause();
      writer.write(bytes).then(() => socket.resume(), () => socket.destroy());
    });
    socket.once('end', () => {void writer.close().catch(() => socket.destroy());});
    socket.resume();
    for (;;) {
      const {done, value} = await reader.read();
      if (done) break;
      if (!socket.write(value)) await new Promise(resolve => {
        const done = () => {socket.off('drain', done); socket.off('close', done); resolve();};
        socket.once('drain', done); socket.once('close', done);
      });
    }
    socket.end();
  } catch {socket.destroy(); await connection?.close().catch(() => {});}
}

async function shutdown() {
  if (stopping) {
    console.error('Second interrupt: FORCED STOP. The filesystem may need recovery; the data disk is retained.');
    process.exitCode = 1;
    await vm?.stop({code: 1, reason: 'explicit forced stop'});
    return;
  }
  stopping = true;
  ready = false;
  console.log('Requesting guest poweroff and waiting for disk flushes. Press Ctrl+C again only to force a stop.');
  if (!vm) return;
  try {await guest('/run/current-system/sw/bin/systemctl', ['poweroff', '--no-block']);}
  catch (error) {if (!exited) console.error(`Poweroff request failed: ${error.message}. Press Ctrl+C again to force a stop.`);}
}
process.on('SIGINT', () => {void shutdown();});
process.on('SIGTERM', () => {void shutdown();});

try {
  lock = await acquireLock(resolve(values.instance || join(root, 'instances/default')));
  console.log('Verifying bundle checksums…');
  await verifyBundle(root);
  const {createKernel, createImageFromKwsparse, checkSupport} = await import('unkernel/node');
  const support = await checkSupport();
  if (!support.ok) throw new Error(`Required WebAssembly support is unavailable: ${JSON.stringify(support)}`);
  const state = await loadInstance(lock.directory);
  for (const [host, target] of [[2222, 22]]) {
    const server = createServer({allowHalfOpen: true, pauseOnConnect: true}, socket => {void forward(socket, target);});
    servers.push(server);
    await new Promise((resolve, reject) => {
      server.once('error', reject);
      server.listen(host, '127.0.0.1', () => {server.off('error', reject); resolve();});
    });
    server.on('error', error => console.error(`Forward ${host}: ${error.message}`));
  }
  const disk = join(lock.directory, 'data.ext4');
  try {await lstat(disk);}
  catch (error) {
    if (error.code !== 'ENOENT') throw error;
    const temporary = join(lock.directory, 'new-data.ext4');
    await createImageFromKwsparse(temporary, await readFile(join(root, 'assets/data.kwsparse.gz')));
    const file = await open(temporary, 'r+');
    try {await file.truncate(16 * 1024 ** 3); await file.sync();} finally {await file.close();}
    await rename(temporary, disk);
  }
  await checkDataDisk(disk);
  log = createWriteStream(join(lock.directory, 'console.log'), {flags: 'a', mode: 0o600});
  log.on('error', error => {console.error(`Console log: ${error.message}`); if (!stopping) void shutdown();});
  if (stopping) throw new Error('Startup cancelled before boot.');
  console.log('Booting NixOS: 3072 MiB, four guest CPUs.');
  vm = await createKernel({worker: true, distro: join(root, 'assets/root.ext4'),
    disks: [{kind: 'file', path: disk}], memoryMiB: 3072, memoryFallbackMiB: [], cpus: 4,
    net: {kind: 'net', backend: {kind: 'direct'}},
    onOutput: bytes => {log.write(bytes); process.stdout.write(bytes);},
    log: message => console.error(message)});
  vm.exited.then(() => {exited = true;});
  if (stopping) {stopping = false; await shutdown();}
  else {
    const boot = async () => {
      await guest('/run/current-system/sw/bin/systemctl', ['start', 'sshd.service', 'docker.service']);
      const hostKey = await guest('/run/current-system/sw/bin/lab-provision', [],
        {input: JSON.stringify({publicKey: state.publicKey})});
      await saveHostKey(lock.directory, hostKey);
      await guest('/run/current-system/sw/bin/lab-ready');
      if (stopping || exited) return;
      ready = true;
      console.log(`\nLab ready in ${((performance.now() - started) / 1000).toFixed(1)}s.\nSSH configuration: ${join(lock.directory, 'ssh_config')}\nUse VS Code Remote-SSH for exercise ports. Ctrl+C requests clean shutdown.`);
    };
    await Promise.race([boot(), vm.exited.then(result => {throw new Error(`Guest exited before readiness: ${JSON.stringify(result)}`);})]);
  }
  const result = await vm.exited;
  if (result.kind !== 'halt' || result.code !== 0) throw new Error(`Guest stopped without clean poweroff: ${JSON.stringify(result)}`);
  console.log('Guest powered off; disk writes flushed.');
} catch (error) {
  console.error(error.message);
  process.exitCode = 1;
  if (vm && !exited) {
    if (!stopping) await shutdown();
    // Do not release a writable disk lock while its worker is still running.
    await vm.exited;
  }
} finally {
  clearInterval(metrics);
  for (const socket of sockets) socket.destroy();
  for (const server of servers) server.close();
  log?.end();
  if (lock) {
    await writeFile(join(lock.directory, 'last-run.json'), JSON.stringify({
      date: new Date().toISOString(), durationSeconds: (performance.now() - started) / 1000,
      launcherPeakRssBytes: peakRss, clean: exited && process.exitCode !== 1,
      note: 'Launcher process RSS includes its worker; VS Code/browser/child-process memory must be measured separately.',
    }, null, 2) + '\n', {mode: 0o600});
    await lock.release();
  }
}
