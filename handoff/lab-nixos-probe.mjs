// Historical Node SDK probe: use the matching legacy bundle and its helpers.
import {open, readFile, lstat} from 'node:fs/promises';
import {join} from 'node:path';
import {setTimeout as delay} from 'node:timers/promises';
import {createKernel, createImageFromKwsparse} from '/tmp/unkernel-lab-runtime/dist/node.mjs';
import {acquireLock, checkDataDisk, loadInstance, saveHostKey, verifyBundle} from '/tmp/unkernel-lab-bundle/lib.mjs';

const bundle = '/tmp/unkernel-lab-bundle';
const lock = await acquireLock('/tmp/unkernel-lab-nixos-integration');
let vm, exited = false, clean = false;
const started = performance.now();
const timer = setTimeout(() => {
  console.error('PROBE watchdog: forcing stop of the dedicated test guest.');
  void vm?.stop({code: 1, reason: 'integration probe watchdog'});
}, 600_000);
async function guest(file, args = [], options = {}) {
  const result = await vm.exec(file, args, {user: 0, timeout: 300_000,
    signal: AbortSignal.timeout(300_000), maxBuffer: 8 * 1024 ** 2,
    env: {PATH: '/run/current-system/sw/bin:/run/wrappers/bin:/usr/bin:/bin'}, ...options});
  if (result.stdout) process.stdout.write(result.stdout);
  if (result.stderr) process.stderr.write(result.stderr);
  if (result.exitCode !== 0) throw new Error(`${file}: exit ${result.exitCode}`);
  return result.stdout;
}
try {
  await verifyBundle(bundle);
  const state = await loadInstance(lock.directory);
  const disk = join(lock.directory, 'data.ext4');
  try {await lstat(disk);} catch (error) {
    if (error.code !== 'ENOENT') throw error;
    await createImageFromKwsparse(disk, await readFile(join(bundle, 'assets/data.kwsparse.gz')));
    const file = await open(disk, 'r+');
    try {await file.truncate(16 * 1024 ** 3); await file.sync();} finally {await file.close();}
  }
  await checkDataDisk(disk);
  console.log('PROBE booting built NixOS image, one CPU, 3072 MiB, separate persistent test disk.');
  vm = await createKernel({worker: true, distro: join(bundle, 'assets/root.ext4'),
    disks: [{kind: 'file', path: disk}], memoryMiB: 3072, memoryFallbackMiB: [], cpus: 1,
    net: {kind: 'net', backend: {kind: 'direct'}}, onOutput: bytes => process.stdout.write(bytes),
    log: message => console.error(message)});
  vm.exited.then(() => {exited = true;});
  await guest('/bin/sh', ['-c', 'cat /etc/os-release; printf "PID1="; cat /proc/1/comm; systemctl --failed --no-pager; findmnt -M /data; findmnt -M /home; ip -4 addr; ip -4 route']);
  console.log('PROBE starting Docker and SSH.');
  await guest('/run/current-system/sw/bin/systemctl', ['start', 'docker.service', 'sshd.service']);
  const key = await guest('/run/current-system/sw/bin/lab-provision', [], {input: JSON.stringify(state)});
  await saveHostKey(lock.directory, key);
  await guest('/run/current-system/sw/bin/lab-ready');
  await guest('/bin/sh', ['-c', 'docker version; docker info --format "{{.DockerRootDir}} {{.Driver}}"; id student; ls -ld /home/student/lab; test -f /nix/var/nix/.lab-registered']);
  console.log('PROBE NIXOS READY', {seconds: (performance.now() - started) / 1000, nodeRssBytes: process.memoryUsage().rss});
} catch (error) {
  console.error('PROBE FAILURE', error);
  process.exitCode = 1;
  if (vm && !exited) {
    await guest('/bin/sh', ['-c', 'systemctl --failed --no-pager; systemctl status lab-storage lab-control register-nix-paths docker sshd --no-pager; journalctl -b --no-pager -n 120'],
      {timeout: 15_000, signal: AbortSignal.timeout(20_000)}).catch(error => console.error('PROBE diagnostics unavailable:', error.message));
  }
} finally {
  if (vm && !exited) {
    console.log('PROBE requesting clean poweroff.');
    await guest('/run/current-system/sw/bin/systemctl', ['poweroff', '--no-block'],
      {timeout: 15_000, signal: AbortSignal.timeout(20_000)}).catch(error => console.error('PROBE poweroff request:', error.message));
    const shutdownWait = new AbortController();
    const stopped = await Promise.race([vm.exited,
      delay(60_000, null, {signal: shutdownWait.signal}).catch(() => null)]);
    shutdownWait.abort();
    if (!stopped) {
      console.error('PROBE FORCED STOP: guest did not power off; retaining the test disk.');
      await vm.stop({code: 1, reason: 'integration probe shutdown timeout'});
      process.exitCode = 1;
    } else {
      console.log('PROBE EXIT', stopped);
      clean = stopped.kind === 'halt' && stopped.code === 0;
      if (!clean) process.exitCode = 1;
    }
    await vm.exited;
  }
  clearTimeout(timer);
  await lock.release();
  console.log('PROBE FINISHED', {clean, seconds: (performance.now() - started) / 1000});
}
