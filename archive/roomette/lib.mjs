import {createHash, generateKeyPairSync, randomBytes} from 'node:crypto';
import {createReadStream} from 'node:fs';
import {lstat, mkdir, open, readFile, realpath, rm, stat, writeFile} from 'node:fs/promises';
import {isAbsolute, join, resolve} from 'node:path';

export const runtimeRevision = '0656b85360b100c99e4052d833d17883c41d1ae7';

const uint32 = value => {const b = Buffer.alloc(4); b.writeUInt32BE(value); return b;};
const field = value => {const b = Buffer.from(value); return Buffer.concat([uint32(b.length), b]);};

// OpenSSH's unencrypted ed25519 key format. Generating through Node keeps
// ssh-keygen and POSIX shells out of the cross-platform student setup path.
export function generateIdentity() {
  const {privateKey, publicKey} = generateKeyPairSync('ed25519');
  const seed = Buffer.from(privateKey.export({format: 'jwk'}).d, 'base64url');
  const publicBytes = Buffer.from(publicKey.export({format: 'jwk'}).x, 'base64url');
  const publicBlob = Buffer.concat([field('ssh-ed25519'), field(publicBytes)]);
  const check = randomBytes(4);
  let privateBlob = Buffer.concat([check, check, field('ssh-ed25519'), field(publicBytes),
    field(Buffer.concat([seed, publicBytes])), field('unkernel-lab')]);
  const padding = 8 - privateBlob.length % 8;
  privateBlob = Buffer.concat([privateBlob, Buffer.from(Array.from({length: padding}, (_, i) => i + 1))]);
  const bytes = Buffer.concat([Buffer.from('openssh-key-v1\0'), field('none'), field('none'),
    field(''), uint32(1), field(publicBlob), field(privateBlob)]);
  return {
    publicKey: `ssh-ed25519 ${publicBlob.toString('base64')}`,
    privateKey: `-----BEGIN OPENSSH PRIVATE KEY-----\n${bytes.toString('base64').match(/.{1,70}/g).join('\n')}\n-----END OPENSSH PRIVATE KEY-----\n`,
  };
}

export async function acquireLock(directory) {
  await mkdir(directory, {recursive: true, mode: 0o700});
  const canonical = await realpath(directory);
  const path = join(canonical, 'running.lock');
  let file;
  try {file = await open(path, 'wx', 0o600);}
  catch (error) {
    if (error.code === 'EEXIST') throw new Error(`Instance is locked: ${path}. Stop its launcher first. After a crash, follow README recovery instructions.`);
    throw error;
  }
  try {await file.writeFile(JSON.stringify({pid: process.pid, started: new Date().toISOString()}) + '\n');}
  catch (error) {await file.close(); await rm(path); throw error;}
  return {directory: canonical, release: async () => {await file.close(); await rm(path);}};
}

export async function checkDataDisk(path) {
  const info = await lstat(path);
  if (!info.isFile() || info.nlink !== 1)
    throw new Error('Data disk must be a regular file with one link; shared or symlinked images cannot be locked safely.');
  if (info.size !== 16 * 1024 ** 3)
    throw new Error('Unexpected data disk capacity. Follow the recovery instructions; the disk was left intact.');
}

export async function loadInstance(directory) {
  const statePath = join(directory, 'instance.json');
  let state;
  try {
    state = JSON.parse(await readFile(statePath, 'utf8'));
  } catch (error) {if (error.code !== 'ENOENT') throw error;}
  if (state) {
    if (state.version !== 1 || !/^ssh-ed25519 [A-Za-z0-9+/=]+$/.test(state.publicKey)
      || !/^[a-f0-9]{48}$/.test(state.databasePassword) || !/^Lab[a-f0-9]{48}!$/.test(state.observePassword))
      throw new Error('Invalid instance state; restore its backup instead of regenerating credentials.');
    await readFile(join(directory, 'id_ed25519'));
    return state;
  }
  // An incomplete setup must never replace an existing identity or data disk.
  for (const name of ['id_ed25519', 'data.ext4']) {
    try {await stat(join(directory, name));}
    catch (error) {if (error.code === 'ENOENT') continue; throw error;}
    throw new Error(`Incomplete instance (${name} exists); restore instance.json from backup or choose a fresh --instance directory.`);
  }
  const identity = generateIdentity();
  state = {version: 1, publicKey: identity.publicKey,
    databasePassword: randomBytes(24).toString('hex'), observePassword: `Lab${randomBytes(24).toString('hex')}!`};
  await writeFile(join(directory, 'id_ed25519'), identity.privateKey, {flag: 'wx', mode: 0o600});
  await writeFile(statePath, JSON.stringify(state, null, 2) + '\n', {flag: 'wx', mode: 0o600});
  return state;
}

export function sshConfig(directory) {
  const quote = name => `"${join(directory, name).replaceAll('\\', '/').replaceAll('"', '\\"')}"`;
  if (/[\r\n]/.test(directory)) throw new Error('Instance paths cannot contain line breaks.');
  return `Host unkernel-lab\n  HostName 127.0.0.1\n  Port 2222\n  User student\n  IdentityFile ${quote('id_ed25519')}\n  IdentitiesOnly yes\n  UserKnownHostsFile ${quote('known_hosts')}\n  StrictHostKeyChecking yes\n`;
}

export async function saveHostKey(directory, output) {
  const match = /^ssh-ed25519 ([A-Za-z0-9+/=]+)(?: [^\r\n]*)?\s*$/.exec(output.trim());
  if (!match) throw new Error('Control transport did not return a single ed25519 SSH host key.');
  const line = `[127.0.0.1]:2222 ssh-ed25519 ${match[1]}\n`;
  const path = join(directory, 'known_hosts');
  try {await writeFile(path, line, {flag: 'wx', mode: 0o600});}
  catch (error) {
    if (error.code !== 'EEXIST') throw error;
    if (await readFile(path, 'utf8') !== line) throw new Error('Guest SSH identity changed. Inspect the data disk and known_hosts before reconnecting.');
  }
  await writeFile(join(directory, 'ssh_config'), sshConfig(directory), {mode: 0o600});
}

export async function verifyBundle(root) {
  const hashes = JSON.parse(await readFile(join(root, 'checksums.json'), 'utf8'));
  const runtime = JSON.parse(await readFile(join(root, 'runtime.json'), 'utf8'));
  const executable = runtime.executables?.[`${process.platform}-${process.arch}`];
  if (runtime.revision !== runtimeRevision || !executable)
    throw new Error(`No pinned Go Unkernel executable for ${process.platform}-${process.arch}. Run the maintainer preparation step for this host.`);
  for (const required of ['assets/root.ext4', 'runtime.json', executable])
    if (!hashes[required]) throw new Error(`Bundle manifest is missing ${required}.`);
  for (const [relative, expected] of Object.entries(hashes)) {
    const path = resolve(root, relative);
    if (isAbsolute(relative) || !path.startsWith(resolve(root) + '/') && !path.startsWith(resolve(root) + '\\'))
      throw new Error(`Invalid bundle manifest path: ${relative}`);
    const hash = createHash('sha256');
    for await (const bytes of createReadStream(path)) hash.update(bytes);
    if (hash.digest('hex') !== expected) throw new Error(`Bundle checksum mismatch: ${relative}`);
  }
}
