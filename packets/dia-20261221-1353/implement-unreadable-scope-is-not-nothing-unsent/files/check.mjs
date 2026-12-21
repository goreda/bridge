#!/usr/bin/env node
// middots: whether a device copy is kept when the recovery scope cannot be read (the 401 path's decision).
// Rule 173: the checks read the value the caller acts on (recoveryRecordsScopedState().known and the caller's
// expression), not a private counter.
// Usage: node files/check.mjs <sync.js> [baseline|patched]
import fs from 'node:fs';

const file = process.argv[2];
const mode = process.argv[3] || 'baseline';
const src = fs.readFileSync(file, 'utf8');
let fails = 0, checks = 0;
const say = (n, ok, d) => { checks++; if (!ok) fails++; console.log(`CHECK ${n} ${ok ? 'PASS' : 'FAIL'} ${d}`); };

const extractFn = (sig) => {
  const s = src.indexOf(sig);
  if (s < 0) return '';
  let depth = 0, started = false;
  for (let i = s; i < src.length; i++) {
    if (src[i] === '{') { depth++; started = true; }
    else if (src[i] === '}') { depth--; if (started && depth === 0) return src.slice(s, i + 1); }
  }
  return '';
};
const scopedSrc = extractFn('async function recoveryRecordsScoped(');
const stateSrc = extractFn('const recoveryRecordsScopedState = async () =>');
const pullSrc = extractFn('async function pull(');

if (mode === 'baseline') {
  say('scope-null-answers-empty', scopedSrc.includes('filter(r => scope && r.scope === scope)'),
    'sync.js:625-628 drops every record when the scope is null, so an unreadable scope answers an empty list');
  say('caller-treats-empty-as-nothing-unsent', pullSrc.includes('unsent = (await recoveryRecordsScoped()).length > 0;'),
    'pull() at :447 reads that empty list as "nothing unsent"');
  say('the-401-path-then-clears-the-profile', pullSrc.includes('leave();') && pullSrc.includes('onGone(unsent);'),
    'the same branch then calls leave(), which clears the device copy');
  say('the-comment-promises-the-copy-stays', pullSrc.includes('never wiped by this'),
    'the branch comment says the device copy is never wiped by this path');
  console.log(`CHECKS ${checks} fail=${fails}`);
  process.exit(fails === 0 ? 0 : 1);
}

say('state-carries-known', stateSrc.includes('known:') && stateSrc.includes('records:'),
  'the state answers known: false when the scope cannot be read');
say('caller-fails-closed', pullSrc.includes('unsent = !st.known || st.records.length > 0;'),
  'the 401 path treats an unknown scope as unsent, so the copy is kept');

const mod = `
let __scope = null;
let __records = [];
const profileScope = async () => __scope;
const recAll = async () => __records;
${scopedSrc}
${stateSrc}
export { recoveryRecordsScoped, recoveryRecordsScopedState };
export const __set = (s, r) => { __scope = s; __records = r; };
`;
const m = await import('data:text/javascript;base64,' + Buffer.from(mod, 'utf8').toString('base64'));

m.__set(null, [{ scope: 'S', pieceId: 'p1' }]);
const unreadable = await m.recoveryRecordsScopedState();
say('unreadable-scope-says-unknown', unreadable.known === false && unreadable.records.length === 0,
  'an unreadable scope answers known: false instead of an empty list');

m.__set('S', [{ scope: 'S', pieceId: 'p1' }, { scope: 'OTHER', pieceId: 'p2' }]);
const readable = await m.recoveryRecordsScopedState();
say('readable-scope-says-known', readable.known === true && readable.records.length === 1,
  'a readable scope answers known: true with only its own records');

const legacy = await m.recoveryRecordsScoped();
say('existing-reader-unchanged', Array.isArray(legacy) && legacy.length === 1,
  'the existing reader still answers an array of this profile records');

m.__set(null, []);
const empty = await m.recoveryRecordsScopedState();
say('records-shape-unchanged', Array.isArray(empty.records) && Array.isArray(readable.records),
  'the records field is an array in both answers, so an existing consumer can still read it');

console.log(`CHECKS ${checks} fail=${fails}`);
process.exit(fails === 0 ? 0 : 1);
