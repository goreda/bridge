#!/usr/bin/env node
// middots wipe-recovery compute(): whether a v2 marker that lost its account binding answers as its own fact.
// Usage: node files/check.mjs <wipe-recovery.js> [baseline|patched]
import fs from 'node:fs';

const file = process.argv[2];
const mode = process.argv[3] || 'baseline';
const src = fs.readFileSync(file, 'utf8');
const lines = src.split('\n');
let fails = 0, checks = 0;
const say = (n, ok, d) => { checks++; if (!ok) fails++; console.log(`CHECK ${n} ${ok ? 'PASS' : 'FAIL'} ${d}`); };
const at = (n) => lines[n - 1] || '';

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
const computeSrc = extractFn('async function compute(');
const hashSrc = extractFn('async function accountHash(');

if (mode === 'baseline') {
  say('binding-is-the-only-discriminator', at(65).includes('if (m.v === 2 && m.account) {'),
    'wipe-recovery.js:65 asks whether the marker carries an account before it can block');
  say('v2-without-binding-takes-the-legacy-line', at(70).includes("return { status: 'notice', marker: m };"),
    'wipe-recovery.js:70 is the same answer for a legacy v1 marker and for a v2 marker that lost its binding');
  say('answer-carries-no-binding-field', !/[,{]\s*unbound\s*:/.test(computeSrc),
    'no field in the answer says the binding was missing');
  say('malformed-and-dismissed-are-unchanged', at(63).includes('malformed') && at(64).includes('m.dismissed'),
    'the malformed and dismissed answers are where they were');
  console.log(`CHECKS ${checks} fail=${fails}`);
  process.exit(fails === 0 ? 0 : 1);
}

// source checks
say('unbound-is-named', computeSrc.includes('unbound'),
  'the answer names a v2 marker that lost its binding');
say('binding-test-unchanged', computeSrc.includes('if (m.v === 2 && m.account) {'),
  'the block path still asks the same question');

// runtime checks: the extracted compute() driven with a stubbed digest
const mod = `
const enc = new TextEncoder();
let __token = 'T';
const token = () => __token;
const crypto = { subtle: { digest: async () => {
  const b = new Uint8Array(32); b[0] = 7; return b.buffer;
} } };
${hashSrc}
${computeSrc}
export { compute };
export const __setToken = (t) => { __token = t; };
`;
const m = await import('data:text/javascript;base64,' + Buffer.from(mod, 'utf8').toString('base64'));
const me = '07' + '0'.repeat(62);
const v2 = { v: 2, kind: 'wipe-unknown', at: '2026-12-21T00:00:00Z' };
const rUnbound = await m.compute({ store: 'ok', marker: { ...v2 } });
const rLegacy = await m.compute({ store: 'ok', marker: { v: 1, kind: 'wipe-unknown', at: '2026-12-21T00:00:00Z' } });
const rBound = await m.compute({ store: 'ok', marker: { ...v2, account: me } });
const rForeign = await m.compute({ store: 'ok', marker: { ...v2, account: 'f'.repeat(64) } });
const rMalformed = await m.compute({ store: 'ok', marker: 'malformed' });
say('v2-unbound-is-its-own-answer', rUnbound.status === 'notice' && rUnbound.unbound === true,
  'a v2 marker without its binding answers notice with unbound true, so the downgrade is visible');
say('legacy-v1-is-not-unbound', rLegacy.status === 'notice' && !rLegacy.unbound,
  'a legacy v1 marker still answers the plain notice it always did');
say('bound-marker-still-blocks', rBound.status === 'block',
  'a marker bound to this account still blocks');
say('foreign-account-still-notice-and-not-unbound', rForeign.status === 'notice' && !rForeign.unbound,
  'a marker bound to another account is still notice-only and is not reported as unbound');
say('malformed-still-notice', rMalformed.status === 'notice',
  'a malformed marker is unchanged');

console.log(`CHECKS ${checks} fail=${fails}`);
process.exit(fails === 0 ? 0 : 1);
