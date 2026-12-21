#!/usr/bin/env node
// middots: whether a write failure's reason reaches the reader the product has (recoveryStatus), and whether the
// event that wakes that reader already carries the cleared reason. Rule 173: the checks read recoveryStatus()'s
// published object, not a private getter.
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
const writeSrc = extractFn('function write(key, v)');
const statusSrc = extractFn('async function recoveryStatus(');

if (mode === 'baseline') {
  say('any-throw-is-quota', /catch\s*\(\w*\)?\s*\{[\s\S]*?quotaWriteFailed = true;/.test(writeSrc) || /catch\s*\{[\s\S]*?quotaWriteFailed = true;/.test(writeSrc),
    'sync.js:53-56 answers every exception with quotaWriteFailed = true');
  say('status-publishes-only-the-flag', statusSrc.includes('quota: quotaWriteFailed, broken: recBroken'),
    'recoveryStatus() publishes the flag and nothing that says why the write failed');
  say('no-reason-in-the-module', !src.includes('writeFailure'),
    'the module holds no reason at all');
  say('write-has-callers-in-this-file', (src.match(/\bwrite\(/g) || []).length >= 6,
    'write is called from the sync flow in this same file (:200-202, :325-328)');
  console.log(`CHECKS ${checks} fail=${fails}`);
  process.exit(fails === 0 ? 0 : 1);
}

say('status-publishes-the-reason', statusSrc.includes('write: writeFailure'),
  'recoveryStatus() publishes the reason on its own field');
say('reason-cleared-before-the-event', writeSrc.indexOf('writeFailure = null') < writeSrc.indexOf('if (recovered) recoveryChanged()'),
  'the success path clears the reason before it fires the event');

const mod = `
let quotaWriteFailed = false;
let writeFailure = null;
let recBroken = false;
let __throw = null;
let __events = 0;
const recoveryChanged = () => { __events++; };
const localStorage = { setItem: () => { if (__throw) throw __throw; }, removeItem: () => { if (__throw) throw __throw; } };
const profileScope = async () => 'S';
const recAll = async () => [];
const contentHash = () => 'h';
${writeSrc}
${statusSrc}
export { write, recoveryStatus };
export const __setThrow = (e) => { __throw = e; };
export const __eventCount = () => __events;
`;
const m = await import('data:text/javascript;base64,' + Buffer.from(mod, 'utf8').toString('base64'));
const quotaErr = Object.assign(new Error('quota'), { name: 'QuotaExceededError', code: 22 });
const disabledErr = Object.assign(new Error('store disabled'), { name: 'SecurityError' });

m.__setThrow(quotaErr); m.write('k', 'v');
const sQuota = await m.recoveryStatus();
say('quota-is-reported-as-quota', sQuota.quota === true && sQuota.write === 'quota',
  'a full store reaches the reader as a quota failure, flag and reason both');

m.__setThrow(disabledErr); m.write('k', 'v');
const sDisabled = await m.recoveryStatus();
say('unavailable-is-not-quota', sDisabled.quota === false && sDisabled.write === 'unavailable',
  'a store that refuses the call reaches the reader as unavailable, not as a full quota');

// The store's own quota answer is not always a name: older Safari and Firefox answer only a numeric code, and a
// two-name classifier calls that a disabled store - the diagnosis moves the wrong way.
m.__setThrow(Object.assign(new Error('quota'), { code: 22 })); m.write('k', 'v');
const sCode22 = await m.recoveryStatus();
m.__setThrow(Object.assign(new Error('quota'), { code: 1014 })); m.write('k', 'v');
const sCode1014 = await m.recoveryStatus();
say('numeric-code-is-quota', sCode22.quota === true && sCode22.write === 'quota' && sCode1014.quota === true && sCode1014.write === 'quota',
  'a quota answer that carries only a numeric code (22, 1014) reaches the reader as quota, flag and reason both');

// success is its own step: an unavailable failure first, then a good write, so nothing here depends on what the
// numeric-code step left behind.
m.__setThrow(disabledErr); m.write('k', 'v');
const before = m.__eventCount();
m.__setThrow(null); m.write('k', 'v');
const sOk = await m.recoveryStatus();
say('success-clears-the-reader', sOk.quota === false && sOk.write === null,
  'a successful write clears both fields on the published object');
say('success-after-unavailable-notifies', m.__eventCount() > before,
  'a success after an unavailable failure fires the event, so the rail re-reads');

console.log(`CHECKS ${checks} fail=${fails}`);
process.exit(fails === 0 ? 0 : 1);
