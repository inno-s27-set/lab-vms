import test from 'node:test';
import assert from 'node:assert/strict';
import {execFile} from 'node:child_process';
import {promisify} from 'node:util';
import {link, mkdtemp, open, readFile, rm, writeFile, symlink, stat} from 'node:fs/promises';
import {tmpdir} from 'node:os';
import {join} from 'node:path';
import {createHash} from 'node:crypto';
import {acquireLock, checkDataDisk, generateIdentity, loadInstance, saveHostKey, sshConfig, verifyBundle} from '../lib.mjs';
const execute = promisify(execFile);

async function temporary(t) {
  const directory = await mkdtemp(join(tmpdir(), 'lab test '));
  t.after(() => rm(directory, {recursive: true, force: true}));
  return directory;
}

test('generated ed25519 identity is accepted by OpenSSH', async t => {
  const directory = await temporary(t), identity = generateIdentity();
  const path = join(directory, 'identity');
  await writeFile(path, identity.privateKey, {mode: 0o600});
  const publicKey = (await execute('ssh-keygen', ['-y', '-f', path])).stdout.trim().split(' ').slice(0, 2).join(' ');
  assert.equal(publicKey, identity.publicKey);
});

test('exclusive lock also refuses an alias of the same instance', async t => {
  const directory = await temporary(t), lock = await acquireLock(join(directory, 'data'));
  const alias = join(directory, 'alias');
  await symlink(lock.directory, alias);
  await assert.rejects(acquireLock(alias), /locked/);
  await lock.release();
  const next = await acquireLock(alias);
  await next.release();
});

test('shared disk aliases are refused without changing their contents', async t => {
  const directory = await temporary(t), path = join(directory, 'data.ext4');
  const file = await open(path, 'wx');
  await file.truncate(16 * 1024 ** 3);
  await file.close();
  await checkDataDisk(path);
  const alias = join(directory, 'alias');
  await symlink(path, alias);
  await assert.rejects(checkDataDisk(alias), /regular file/);
  await rm(alias);
  await link(path, alias);
  await assert.rejects(checkDataDisk(path), /one link/);
  assert.equal((await stat(path)).size, 16 * 1024 ** 3);
});

test('restart retains credentials and private identity; incomplete state is preserved', async t => {
  const directory = await temporary(t);
  const first = await loadInstance(directory), key = await readFile(join(directory, 'id_ed25519'));
  assert.deepEqual(await loadInstance(directory), first);
  assert.deepEqual(await readFile(join(directory, 'id_ed25519')), key);
  assert.equal((await stat(join(directory, 'id_ed25519'))).mode & 0o777, 0o600);
  await rm(join(directory, 'instance.json'));
  await assert.rejects(loadInstance(directory), /Incomplete instance/);
  assert.deepEqual(await readFile(join(directory, 'id_ed25519')), key);
});

test('missing private key does not regenerate existing instance credentials', async t => {
  const directory = await temporary(t);
  await loadInstance(directory);
  const state = await readFile(join(directory, 'instance.json'));
  await rm(join(directory, 'id_ed25519'));
  await assert.rejects(loadInstance(directory), {code: 'ENOENT'});
  assert.deepEqual(await readFile(join(directory, 'instance.json')), state);
});

test('host key pinning rejects identity changes and SSH paths support spaces', async t => {
  const directory = await temporary(t), key = generateIdentity().publicKey;
  await saveHostKey(directory, key + ' guest');
  await saveHostKey(directory, key);
  await assert.rejects(saveHostKey(directory, generateIdentity().publicKey), /identity changed/);
  const config = sshConfig(directory);
  assert.match(config, /StrictHostKeyChecking yes/);
  const evaluated = (await execute('ssh', ['-G', '-F', join(directory, 'ssh_config'), 'unkernel-lab'])).stdout;
  assert.match(evaluated, /hostname 127\.0\.0\.1/);
  assert.ok(evaluated.includes(join(directory, 'id_ed25519')));
});

test('bundle requires a pinned native runtime and rejects tampering', async t => {
  const directory = await temporary(t);
  const runtime = {revision: '9dbf0440bcf699a2609bb5c070e976868c987286',
    executables: {[`${process.platform}-${process.arch}`]: 'runner'}};
  await writeFile(join(directory, 'runner'), 'native-runtime');
  // The manifest must require the root image even if it omits that hash.
  await writeFile(join(directory, 'runtime.json'), JSON.stringify(runtime));
  await writeFile(join(directory, 'checksums.json'), '{}');
  await assert.rejects(verifyBundle(directory), /missing assets\/root.ext4/);
  const {mkdir} = await import('node:fs/promises');
  await mkdir(join(directory, 'assets'));
  await writeFile(join(directory, 'assets/root.ext4'), 'root-image');
  const hashes = {};
  for (const file of ['runner', 'runtime.json', 'assets/root.ext4'])
    hashes[file] = createHash('sha256').update(await readFile(join(directory, file))).digest('hex');
  await writeFile(join(directory, 'checksums.json'), JSON.stringify(hashes));
  await verifyBundle(directory);
  await writeFile(join(directory, 'runner'), 'changed-runtime');
  await assert.rejects(verifyBundle(directory), /checksum mismatch: runner/);
});
