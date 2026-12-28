import { createHash } from 'node:crypto';
import { readFileSync,writeFileSync,readdirSync } from 'node:fs';
import { gzipSync } from 'node:zlib';
import { version } from '../protocol.mjs';

const root = new URL('../public/game/',import.meta.url);
const hash = createHash('sha256').update(version);
let original = 0, compressed = 0;
for(const name of readdirSync(root).sort()){
  if(!/\.(wasm|pck|js|png|html)$/.test(name)) continue;
  const data = readFileSync(new URL(name,root));
  hash.update(name).update(data);
  if(!/\.(wasm|pck|js)$/.test(name)) continue;
  const packed = gzipSync(data,{level:6});
  writeFileSync(new URL(name+'.gz',root),packed);
  original+=data.length;
  compressed+=packed.length;
}
const build = hash.digest('hex').slice(0,16);
writeFileSync(new URL('release.json',root), JSON.stringify({build,version,original,compressed}));
console.log('Web',build,original,'bytes / gzip',compressed);
