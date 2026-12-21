#!/usr/bin/env node
// middots write(): whether a storage failure that is not a full quota is still reported as one.
// Usage: node files/check.mjs <sync.js> [baseline|patched]
import fs from 'node:fs';

const file = process.argv[2];
const mode = process.argv[3] || 'baseline';
const src = fs.readFileSync(file, 'utf8');
const lines = src.split('\n');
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

if (mode === 'baseline') {
  say('any-throw-is-quota', /catch\s*(\(\w*\))?\s*\{\s*\n\s*quotaWriteFailed = true;/.test(writeSrc),
    'sync.js:53-55 sets quotaWriteFailed for every exception, whatever the store said');
  say('no-reason-is-named', !src.includes('writeFailure'),
    'no field in the module says why the write failed');
  say('success-clears-the-flag', src.includes('quotaWriteFailed = false; recoveryChanged();'),
    'a successful write still clears the flag');
  say('write-has-callers-in-this-file', (src.match(/\bwrite\(/g) || []).length >= 6,
    'write is called from the sync flow in this same file (:200-202, :325-328), so a change here is reachable');
  console.log(`CHECKS ${checks} fail=${fails}`);
  process.exit(fails === 0 ? 0 : 1);
}

say('reason-is-named', writeSrc.includes('writeFailure ='),
  'the write records why it failed');
say('quota-path-keeps-the-flag', writeSrc.includes('quotaWriteFailed = quota'),
  'the quota flag now means a quota failure, not any failure');
say('success-clears-the-reason', writeSrc.includes('writeFailure = null'),
  'a successful write clears the reason');

const mod = `
let quotaWriteFailed = false;
let writeFailure = null;
let __throw = null;
let __events = 0;
const recoveryChanged = () => { __events++; };
const localStorage = { setItem: () => { if (__throw) throw __throw; }, removeItem: () => { if (__throw) throw __throw; } };
${writeSrc}
export { write };
export const __setThrow = (e) => { __throw = e; };
export const __state = () => ({ quota: quotaWriteFailed, reason: writeFailure, events: __events });
`;
const m = await import('data:text/javascript;base64,' + Buffer.from(mod, 'utf8').toString('base64'));
const quotaErr = Object.assign(new Error('quota'), { name: 'QuotaExceededError', code: 22 });
const disabledErr = Object.assign(new Error('store disabled'), { name: 'SecurityError' });

m.__setThrow(quotaErr);
m.write('k', 'v');
const sQuota = m.__state();
say('quota-is-reported-as-quota', sQuota.quota === true && sQuota.reason === 'quota',
  'a full store still answers quota, and says so');

m.__setThrow(disabledErr);
m.write('k', 'v');
const sDisabled = m.__state();
say('unavailable-is-not-quota', sDisabled.quota === false && sDisabled.reason === 'unavailable',
  'a store that refuses the call is reported as unavailable, not as a full quota');

m.__setThrow(null);
m.write('k', 'v');
const sOk = m.__state();
say('success-clears-both', sOk.quota === false && sOk.reason === null,
  'a successful write clears the flag and the reason');

console.log(`CHECKS ${checks} fail=${fails}`);
process.exit(fails === 0 ? 0 : 1);
