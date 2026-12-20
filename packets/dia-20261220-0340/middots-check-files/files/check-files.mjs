import { createHash } from 'node:crypto';
import { readFileSync, readdirSync, statSync } from 'node:fs';
import { join, relative } from 'node:path';
const root = process.argv[2] || '.';
const rows = readFileSync(join(root, 'FILES.tsv'), 'utf8').trim().split('\n').slice(1)
  .map(l => l.split('\t')).map(c => ({ path: c[0], bytes: Number(c[4]), sha: c[3] }));
let ok = 0, bad = 0;
for (const r of rows) {
  let buf;
  try { buf = readFileSync(join(root, r.path)); } catch { console.log(`missing ${r.path}`); bad++; continue; }
  const h = createHash('sha256').update(buf).digest('hex');
  if (h === r.sha && buf.length === r.bytes) ok++;
  else { console.log(`content_sha256 mismatch ${r.path}`); bad++; }
}
const walk = d => readdirSync(d).flatMap(f => {
  const p = join(d, f);
  return statSync(p).isDirectory() ? walk(p) : [relative(root, p)];
});
const listed = new Set(rows.map(r => r.path));
const skip = p => p === 'FILES.tsv' || p === 'MAIN-SHA.txt' || p.startsWith('tools/');
const unlisted = walk(root).filter(p => !listed.has(p) && !skip(p));
for (const u of unlisted) console.log(`unlisted ${u}`);
const pass = bad === 0 && unlisted.length === 0;
console.log(`${pass ? 'FILES_OK' : 'FILES_FAIL'} ${ok}/${rows.length} listed, ${unlisted.length} unlisted`);
process.exit(pass ? 0 : 1);
