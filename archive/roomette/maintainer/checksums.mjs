import {createHash} from 'node:crypto';
import {createReadStream} from 'node:fs';
import {readdir, writeFile} from 'node:fs/promises';
import {join} from 'node:path';
const root = process.argv[2];
const hashes = {};
async function walk(directory = '') {
  for (const entry of (await readdir(join(root, directory), {withFileTypes: true})).sort((a,b) => a.name.localeCompare(b.name))) {
    const path = directory ? `${directory}/${entry.name}` : entry.name;
    if (['checksums.json', 'node_modules', 'instances', '.env', '.venv', '__pycache__', '.pytest_cache', 'result'].includes(entry.name)) continue;
    if (entry.isDirectory()) {await walk(path); continue;}
    const hash = createHash('sha256');
    for await (const bytes of createReadStream(join(root, path))) hash.update(bytes);
    hashes[path] = hash.digest('hex');
  }
}
await walk();
await writeFile(join(root, 'checksums.json'), JSON.stringify(hashes, null, 2) + '\n');
