// Assemble the native runtime for the current host beside a built root image.
import {execFile} from 'node:child_process';
import {promisify, parseArgs} from 'node:util';
import {existsSync} from 'node:fs';
import {access, constants, copyFile, mkdir, rm, writeFile} from 'node:fs/promises';
import {join, resolve} from 'node:path';
import {fileURLToPath} from 'node:url';
import {runtimeRevision} from '../lib.mjs';

const execute = promisify(execFile);
const root = fileURLToPath(new URL('..', import.meta.url));
const {values} = parseArgs({options: {'runtime-source': {type: 'string'}, 'root-image': {type: 'string'}}});
const repoCheckout = join(root, '../../roomette');
const upstream = resolve(values['runtime-source'] || (
  existsSync(join(repoCheckout, '.git')) ? repoCheckout : join(root, '../roomette')
));
const goos = {linux: 'linux', darwin: 'darwin', win32: 'windows'}[process.platform];
const goarch = {x64: 'amd64', arm64: 'arm64'}[process.arch];
if (!goos || !goarch) throw new Error(`Unsupported native build host: ${process.platform}-${process.arch}`);
const buildEnv = {...process.env, GOWORK: 'off', GOOS: goos, GOARCH: goarch, CGO_ENABLED: '0'};
const head = (await execute('git', ['-C', upstream, 'rev-parse', 'HEAD'])).stdout.trim();
if (head !== runtimeRevision) throw new Error(`The Roomette checkout must be at ${runtimeRevision}.`);
await execute('git', ['-C', upstream, 'diff', '--quiet', 'HEAD', '--']);
const untracked = (await execute('git', ['-C', upstream, 'ls-files', '--others', '--exclude-standard'])).stdout;
if (untracked.trim()) throw new Error('The Roomette checkout has untracked files; use a clean pinned checkout.');
await mkdir(join(root, 'assets'), {recursive: true});
if (values['root-image']) await copyFile(resolve(values['root-image']), join(root, 'assets/root.ext4'), constants.COPYFILE_EXCL);
await access(join(root, 'assets/root.ext4'));
const executable = `assets/lab-runtime-${process.platform}-${process.arch}${process.platform === 'win32' ? '.exe' : ''}`;
const modfile = join(root, 'assets/runtime-build.mod');
try {
  await copyFile(join(root, 'runtime/go.mod'), modfile);
  await copyFile(join(root, 'runtime/go.sum'), modfile.replace(/\.mod$/, '.sum'));
  await execute('go', ['mod', 'edit', `-modfile=${modfile}`, `-replace=github.com/adrianliechti/go-unkernel=${upstream}`], {cwd: join(root, 'runtime'), env: buildEnv});
  await execute('go', ['build', '-trimpath', `-modfile=${modfile}`, '-o', join(root, executable), '.'], {cwd: join(root, 'runtime'), env: buildEnv, maxBuffer: 1024*1024});
} finally {
  await rm(modfile, {force: true});
  await rm(modfile.replace(/\.mod$/, '.sum'), {force: true});
}
for (const name of ['LICENSE', 'LICENSE-MIT', 'THIRD-PARTY.md', 'release.txt'])
  await copyFile(join(upstream, 'bundle', name), join(root, 'assets', name));
await writeFile(join(root, 'runtime.json'), JSON.stringify({revision: runtimeRevision, executables: {[`${process.platform}-${process.arch}`]: executable}}, null, 2) + '\n');
await execute(process.execPath, [join(root, 'maintainer/checksums.mjs'), root]);
console.log(`Prepared Go Unkernel for ${process.platform}-${process.arch}. Start with node launcher.mjs.`);
