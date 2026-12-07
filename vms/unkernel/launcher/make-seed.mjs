import {readFile, writeFile} from 'node:fs/promises';
import {gzipSync} from 'node:zlib';
import {encodeKwsparse} from 'unkernel/node';

const [source, destination] = process.argv.slice(2);
const bytes = await readFile(source);
function* blocks() {
  for (let offset = 0; offset < bytes.length; offset += 4096) {
    yield [offset / 4096, bytes.subarray(offset, offset + 4096)];
  }
}
await writeFile(destination, gzipSync(encodeKwsparse({size: bytes.length, blocks: blocks()})));
