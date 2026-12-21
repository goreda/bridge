#!/usr/bin/env node
// middots: the recovery READ boundary - a storage error is not the same fact as "no records".
// Rule 173/174: the fixture runs the real recAllState and recAll with recTx standing in for the storage, and reads
// their answers. Nothing about the 401 branch, the logout or the leave path is claimed here.
// Usage: node files/check.mjs <sync.js> [baseline|patched]
import fs from 'node:fs';

const src = fs.readFileSync(process.argv[2], 'utf8');
const mode = process.argv[3] || 'baseline';
let fails = 0, checks = 0;
const say = (n, ok, d) => { checks++; if (!ok) fails++; console.log(`CHECK ${n} ${ok ? 'PASS' : 'FAIL'} ${d}`); };
const extract = (sig) => {
  const s = src.indexOf(sig);
  if (s < 0) return '';
  let depth = 0, started = false;
  for (let i = s; i < src.length; i++) {
    if (src[i] === '{') { depth++; started = true; }
    else if (src[i] === '}') { depth--; if (started && depth === 0) return src.slice(s, i + 1); }
  }
  return '';
};
const stateSrc = extract('async function recAllState(');
const recAllLine = (src.match(/^const recAll = .*$/m) || [''])[0];

if (mode === 'baseline') {
  say('the-read-swallows-the-error', recAllLine.includes("catch(() => { recBroken = true; return []; })"),
    'recAll turns a failed read into an empty list');
  say('a-failed-read-answers-an-empty-list', recAllLine.includes('return [];'),
    'the failed read and the empty store answer the same value');
  say('recBroken-is-the-only-signal', recAllLine.includes('recBroken = true'),
    'the only trace of a failed read is the sticky module flag');
  say('no-state-reader-exists', !src.includes('recAllState'),
    'there is no read that answers its own failure');
  console.log(`CHECKS ${checks} fail=${fails}`);
  process.exit(fails === 0 ? 0 : 1);
}

say('the-read-answers-its-own-failure', stateSrc.includes('failed:') && stateSrc.includes('recBroken = true'),
  'the read carries a failure answer next to its records');
say('recAll-is-built-on-the-state-reader', recAllLine.includes('recAllState()'),
  'recAll is built on the state reader, so no caller reads the store on its own');

const mod = `
let recBroken = false;
let __rows = [], __readFails = false;
const recTx = async () => { if (__readFails) throw new Error('storage unreadable'); return __rows; };
${stateSrc}
${recAllLine}
export { recAll, recAllState };
export const __set = (o) => { __rows = o.rows || []; __readFails = !!o.readFails; recBroken = false; };
export const __broken = () => recBroken;
`;
const m = await import('data:text/javascript;base64,' + Buffer.from(mod, 'utf8').toString('base64'));

m.__set({ rows: [{ pieceId: 'p1' }, { pieceId: 'p2' }] });
const good = await m.recAllState();
say('a-good-read-reports-no-failure', good.failed === false && good.records.length === 2,
  'a good read answers its records with failed false');

m.__set({ readFails: true });
const bad = await m.recAllState();
say('a-failed-read-is-reported', bad.failed === true && bad.records.length === 0,
  'a failed read answers failed true instead of an empty store');

m.__set({ readFails: true });
await m.recAllState();
say('a-failed-read-still-flags-recBroken', m.__broken() === true,
  'the sticky flag is still set, so every existing reader keeps its signal');

m.__set({ rows: [{ pieceId: 'p1' }] });
const arr = await m.recAll();
m.__set({ readFails: true });
const arr2 = await m.recAll();
say('recAll-still-answers-an-array', Array.isArray(arr) && arr.length === 1 && Array.isArray(arr2) && arr2.length === 0,
  'recAll still answers an array for every caller, good read or failed');

console.log(`CHECKS ${checks} fail=${fails}`);
process.exit(fails === 0 ? 0 : 1);
