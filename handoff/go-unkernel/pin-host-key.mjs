import {readFile} from 'node:fs/promises';
import {resolve} from 'node:path';
import {saveHostKey} from '../../archive/roomette/lib.mjs';

const [directory, log] = process.argv.slice(2);
if (!directory || !log) throw new Error('Usage: node pin-host-key.mjs INSTANCE CONSOLE_LOG');
const key = (await readFile(log, 'utf8')).split(/\r?\n/).find(line => line.startsWith('ssh-ed25519 '));
if (!key) throw new Error('No provisioned host key in the console log yet.');
await saveHostKey(resolve(directory), key);
console.log('Pinned the experiment host key and wrote ssh_config.');
