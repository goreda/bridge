#!/usr/bin/env node
// middots: what recoveryStatus() publishes when the profile scope could not be computed.
// Rule 173/174: the fixture runs the real function and reads the object the page acts on (broken, records, unack).
// The store's own failure is not this card's new behaviour - recAll already answers recBroken - so it is measured
// here as preservation, and the claim is the failed digest only.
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
const statusSrc = extract('async function recoveryStatus(');
const allSrc = extract('const recAll = ');

if (mode === 'baseline') {
  say('broken-is-only-the-sticky-flag', statusSrc.includes('broken: recBroken,'),
    'the published flag is the sticky store flag only');
  say('the-scope-failure-is-not-consulted', !statusSrc.includes('failed'),
    'profileScope()\'s failure answer never reaches the page');
  say('a-missing-scope-reads-as-empty', statusSrc.includes('const { scope } = await profileScope();')
    && statusSrc.includes('filter(r => scope && r.scope === scope)'),
    'a scope that is not there filters the list to nothing and marks nothing');
  say('the-store-failure-arrives-through-recAll', allSrc.includes('recBroken = true; return [];'),
    'recAll already answers recBroken and an empty list when the store will not read - the behaviour this card keeps');
  console.log(`CHECKS ${checks} fail=${fails}`);
  process.exit(fails === 0 ? 0 : 1);
}

say('records-are-the-ones-read', statusSrc.includes('filter(r => scope && r.scope === scope)'),
  'the records are still filtered to the profile scope');
say('the-store-failure-is-kept', allSrc.includes('recBroken = true; return [];'),
  'recAll still answers recBroken and an empty list on a read failure, so the page still flags a broken store');

const mod = `
let quotaWriteFailed = false, recBroken = false;
let __scope = { scope: 'S', failed: false }, __records = [];
const profileScope = async () => __scope;
const recAll = async () => { if (__recFails) { recBroken = true; return []; } return __records; };
let __recFails = false;
const contentHash = (r) => 'h:' + r.pieceId + ':' + (r.at || 0);
${statusSrc}
export { recoveryStatus };
export const __set = (o) => { __scope = o.scope; __records = o.records || []; __recFails = !!o.recFails; recBroken = !!o.broken; };
`;
const m = await import('data:text/javascript;base64,' + Buffer.from(mod, 'utf8').toString('base64'));

m.__set({ scope: { scope: 'S', failed: false }, records: [{ scope: 'S', pieceId: 'p1', title: 'one', lines: ['a'], at: 1, ack: null },
                                                        { scope: 'S', pieceId: 'p2', title: 'two', lines: ['b'], at: 2, ack: 'h:p2:2' }] });
const good = await m.recoveryStatus();
say('a-readable-store-reports-its-records', good.records.length === 2 && good.unack === 1 && good.broken === false,
  'a readable store with a good digest reports its two records, one unacknowledged, and no flag');

m.__set({ scope: { scope: null, failed: true }, records: [] });
const failedDigest = await m.recoveryStatus();
say('a-failed-digest-is-flagged', failedDigest.broken === true && failedDigest.records.length === 0,
  'a digest that could not be computed is published as broken, not as an empty quiet answer');

m.__set({ scope: { scope: null, failed: false }, records: [] });
const loggedOut = await m.recoveryStatus();
say('a-logged-out-page-stays-quiet', loggedOut.broken === false,
  'no token is not a failure: the page with no profile stays quiet');

m.__set({ scope: { scope: 'S', failed: false }, records: [], recFails: true });
const brokenStore = await m.recoveryStatus();
say('a-broken-store-still-flags', brokenStore.broken === true,
  'a store that will not read still reaches the page as broken through recBroken, unchanged');

console.log(`CHECKS ${checks} fail=${fails}`);
process.exit(fails === 0 ? 0 : 1);
