#!/usr/bin/env node
// middots: what a 401 does with the unsent edits when the scope or the READ itself failed.
// Rule 173/174: the fixture runs the real decision and the real read (recAllState), with recTx standing in for the
// storage, and observes what the page's registered callback sees. Nothing after onUnsent answers is claimed here.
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
const fnSrc = extract('async function keepUnsentOn401(');
const readSrc = extract('async function recAllState(');
const pullSrc = extract('async function pull(');
const recAllLine = (src.match(/^const recAll = .*$/m) || [''])[0];

if (mode === 'baseline') {
  say('the-branch-decides-in-place',
    pullSrc.includes('unsent = (await recoveryRecordsScoped()).length > 0;'),
    'pull decides unsent inside its own 401 branch, from the length of the scoped record list');
  say('the-read-answers-an-empty-list-on-failure',
    recAllLine.includes('catch(() => { recBroken = true; return []; })'),
    'recAll turns a failed read into an empty list, so a storage error and an empty store answer the same');
  say('no-failed-flag-is-consulted',
    !pullSrc.includes('failed') && !src.includes('keepUnsentOn401') && !src.includes('recAllState'),
    'the 401 path consults neither profileScope()\'s failure nor the read\'s failure');
  say('the-handler-is-reached-only-through-the-length-test',
    pullSrc.includes('if (unsent && !(await onUnsent())) return null;'),
    'onUnsent is only reached when the record list was non-empty');
  console.log(`CHECKS ${checks} fail=${fails}`);
  process.exit(fails === 0 ? 0 : 1);
}

say('the-read-reports-its-own-failure',
  readSrc.includes('failed: false') && readSrc.includes('failed: true') && readSrc.includes('recBroken = true'),
  'the read answers whether it failed, and recAll keeps its shape by projecting the records');
say('the-branch-routes-to-the-decision', pullSrc.includes('return await keepUnsentOn401(stillCurrent);'),
  'the 401 branch hands the decision to the named function');

const mod = `
let pending = null, recBroken = false;
let __scope = { scope: 'S', failed: false }, __rows = [], __readFails = false;
let __calls = { onUnsent: 0, leave: 0, onGone: [] }, __answer = true;
const profileScope = async () => __scope;
const recTx = async () => { if (__readFails) throw new Error('storage unreadable'); return __rows; };
const onUnsent = async () => { __calls.onUnsent++; return __answer; };
const leave = () => { __calls.leave++; };
const onGone = (u) => { __calls.onGone.push(u); };
${readSrc}
${fnSrc}
export { keepUnsentOn401 };
export const __set = (o) => {
  __scope = o.scope; __rows = o.rows || []; __readFails = !!o.readFails; pending = o.pending ?? null;
  __answer = o.answer ?? true; recBroken = false;
  __calls = { onUnsent: 0, leave: 0, onGone: [] };
};
export const __getCalls = () => __calls;
`;
const m = await import('data:text/javascript;base64,' + Buffer.from(mod, 'utf8').toString('base64'));
const still = () => true;

m.__set({ scope: { scope: null, failed: true }, answer: false });
await m.keepUnsentOn401(still);
const a = m.__getCalls();
say('an-unreadable-scope-reaches-the-handler', a.onUnsent === 1 && a.leave === 0,
  'a scope that could not be computed hands the decision to onUnsent, and a refusal leaves the profile alone');

m.__set({ scope: { scope: 'S', failed: false }, readFails: true, answer: false });
await m.keepUnsentOn401(still);
const b = m.__getCalls();
say('a-failed-read-reaches-the-handler', b.onUnsent === 1 && b.leave === 0,
  'a READ that failed hands the decision to onUnsent instead of reading as an empty store');

m.__set({ scope: { scope: 'S', failed: false }, rows: [{ scope: 'OTHER', pieceId: 'x' }], answer: true });
await m.keepUnsentOn401(still);
const c = m.__getCalls();
say('a-readable-store-with-no-own-records-still-leaves', c.onUnsent === 0 && c.leave === 1 && c.onGone[0] === false,
  'a readable store with no record of its own leaves the profile with unsent false, and never calls the handler');

m.__set({ scope: { scope: 'S', failed: false }, rows: [{ scope: 'S', pieceId: 'p1' }], answer: true });
await m.keepUnsentOn401(still);
const d = m.__getCalls();
say('a-held-record-is-handed-over', d.onUnsent === 1 && d.leave === 1 && d.onGone[0] === true,
  'a record of this scope reaches onUnsent and, when the handler keeps it, the profile is left with unsent true');

console.log(`CHECKS ${checks} fail=${fails}`);
process.exit(fails === 0 ? 0 : 1);
