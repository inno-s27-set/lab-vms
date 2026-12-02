import {cp, mkdir, writeFile} from 'node:fs/promises';
import {resolve, join} from 'node:path';
import {fileURLToPath} from 'node:url';
import {loadInstance} from '../../archive/roomette/lib.mjs';

const directory = resolve(process.argv[2] || '.scratch/go-unkernel-trial');
// Refuse reuse here: only the runner may restart a prepared experiment.
await mkdir(directory, {mode: 0o700});
const state = await loadInstance(directory);
await cp(fileURLToPath(new URL('./init', import.meta.url)), join(directory, 'init'), {recursive: true});
await writeFile(join(directory, 'init/probe-instance.json'), JSON.stringify(state), {mode: 0o600});
console.log(`Prepared ${directory}`);
