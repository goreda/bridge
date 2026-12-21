#!/usr/bin/env node
// middots profileScope: whether a digest failure answers as that call's own failure, with nothing cached and no token kept.
// Usage: node files/check.mjs <sync.js> [baseline|patched]
import fs from 'node:fs';

const file = process.argv[2];
const mode = process.argv[3] || 'baseline';
const src = fs.readFileSync(file, 'utf8');
const lines = src.split('\n');
let fails = 0, checks = 0;
const say = (name, ok, detail) => {
  checks++; if (!ok) fails++;
  console.log(`CHECK ${name} ${ok ? 'PASS' : 'FAIL'} ${detail}`);
};
const at = (n) => lines[n - 1] || '';

// the catch block of profileScope, brace-balanced, and the function's own source
const fnStart = src.indexOf('async function profileScope(');
const extractFn = (signature) => {
  const start = src.indexOf(signature);
  if (start < 0) return '';
  let depth = 0, started = false;
  for (let i = start; i < src.length; i++) {
    if (src[i] === '{') { depth++; started = true; }
    else if (src[i] === '}') { depth--; if (started && depth === 0) return src.slice(start, i + 1); }
  }
  return '';
};
const fnSrc = extractFn('async function profileScope(');
const confirmSrc = extractFn('async function confirmRecovery(');
const catchBlock = (() => {
  const i = fnSrc.indexOf('} catch');
  if (i < 0) return '';
  let depth = 0, started = false;
  for (let k = i; k < fnSrc.length; k++) {
    if (fnSrc[k] === '{') { depth++; started = true; }
    else if (fnSrc[k] === '}') { depth--; if (started && depth === 0) return fnSrc.slice(i, k + 1); }
  }
  return '';
})();

if (mode === 'baseline') {
  say('failure-is-cached', at(76).includes('scopeHashCache = { token: t, hash: null };'),
    'sync.js:76 writes a null hash into the cache when the digest throws, so :72 answers that null forever');
  say('failure-and-no-token-are-one-answer', at(71).includes('if (!t) return null;') && at(77).includes('return scopeHashCache.hash;'),
    'sync.js:71 returns null for no token and :77 returns null for a digest failure: one answer for two facts');
  say('recovery-skip-is-silent', at(99).includes('if (!scope) return;') && !/if \(!scope\)[^\n]*\n\s*[^\n]*recBroken/.test(src),
    'sync.js:99 drops the recovery copy on a null scope without setting recBroken, so nothing reports it');
  say('no-symbol-names-a-failure', !fnSrc.includes('failed') && !src.includes('scopeFailure'),
    'no symbol in the file names a digest failure');
  console.log(`CHECKS ${checks} fail=${fails}`);
  process.exit(fails === 0 ? 0 : 1);
}

// ---- text checks on the candidate
say('no-module-level-failure-flag', !/^\s*let\s+scopeFailure/m.test(src),
  'no module-level failure flag: nothing outside a call can hold a digest result');
say('failure-is-not-cached', !catchBlock.includes('scopeHashCache'),
  'the catch touches no cache, so a failed attempt is not remembered as a scope');
say('failure-carries-no-token', !catchBlock.includes('token: t'),
  'the failure answer carries no copy of the token');
say('success-still-cached', fnSrc.includes('scopeHashCache = { token: t, hash:'),
  'a successful digest still fills the cache with the hex hash, in the same shape');
const otherCallers = ['confirmRecovery', 'recoveryStatus', 'recoveryAcknowledge', 'recoveryRecordsScoped'];
const otherOk = otherCallers.every((name) => {
  const i = src.indexOf('async function ' + name);
  if (i < 0) return false;
  const seg = src.slice(i, i + 400);
  return seg.includes('const { scope } = await profileScope();');
});
say('other-callers-take-only-the-scope', otherOk,
  'the four other callers read the scope and nothing else, so their behaviour is unchanged');
say('recovery-skip-is-reported', /if \(!scope\)[^}]*recBroken = true/s.test(src),
  'the recovery copy that cannot be kept is reported instead of dropped silently');

// ---- runtime checks: the extracted function, with a stubbed digest and token
const norm = (x) => (x && typeof x === 'object' && 'scope' in x)
  ? { scope: x.scope, failed: !!x.failed }
  : { scope: x === undefined ? null : x, failed: false };
const mod = `
let scopeHashCache = { token: null, hash: null };
let scopeFailure = false; // only a candidate that keeps a module-level flag will use this
let recBroken = false;
let __alwaysStep = null;
const recAll = async () => [];
const recTx = async () => undefined;
const pieceTitle = (p) => (p && p.title) || '';
const pieceLines = (p) => (p && Array.isArray(p.versions) && p.versions[p.current || 0] && p.versions[p.current || 0].lines) || [];
const recoveryChanged = () => {};
let __token = '';
let __behavior = [];
let __count = 0;
let __release = null;
const token = () => __token;
const crypto = { subtle: { digest: (alg, bytes) => {
  __count++;
  const step = __alwaysStep || (__behavior.shift() || 'ok');
  if (step === 'fail') return Promise.reject(new Error('digest failed'));
  if (step === 'hold') return new Promise((res) => { __release = () => res(new ArrayBuffer(4)); });
  return Promise.resolve(new ArrayBuffer(4));
} } };
export const __setToken = (t) => { __token = t; };
export const __setBehavior = (b) => { __behavior = b; };
export const __releaseDigest = () => { const r = __release; __release = null; if (r) r(); };
export const __digests = () => __count;
export const __always = (s) => { __alwaysStep = s; };
export const __recBroken = () => recBroken;
${fnSrc}
${confirmSrc}
export { profileScope, confirmRecovery };
`;
const m = await import('data:text/javascript;base64,' + Buffer.from(mod, 'utf8').toString('base64'));

m.__setBehavior(['hold', 'fail']);
m.__setToken('A');
const pA = m.profileScope();
m.__setToken('B');
const pB = m.profileScope();
const rB = norm(await pB);
m.__releaseDigest();
const rA = norm(await pA);
say('failure-is-reported-for-that-call', rB.failed === true && rB.scope === null,
  'the call whose digest failed answers a failure of its own, while a second call is still in flight');
say('success-is-not-reported-as-a-failure', rA.failed === false && typeof rA.scope === 'string' && rA.scope.length > 0,
  'the overlapping call that succeeded still answers its own hash and is not turned into a failure');

m.__setToken('');
const rNoToken = norm(await m.profileScope());
say('no-token-is-not-a-failure', rNoToken.failed === false && rNoToken.scope === null,
  'no token still answers no scope, and is not reported as a digest failure');

m.__setToken('D'); m.__setBehavior(['fail']);
const rFail = norm(await m.profileScope());
m.__setToken('');
const rAfter = norm(await m.profileScope());
say('sequential-calls-have-their-own-result', rFail.failed === true && rAfter.failed === false,
  'a failure from an earlier call is not this call’s result: the next call with no token answers no failure');

m.__setToken('C'); m.__setBehavior(['ok']);
const before = m.__digests();
await m.profileScope();
const mid = m.__digests();
await m.profileScope();
const after = m.__digests();
say('success-answers-from-the-cache', mid === before + 1 && after === mid,
  'a second call for the same token answers from the cache and runs no second digest');

m.__setToken('A'); m.__always('fail');
const brokenBefore = m.__recBroken();
await m.confirmRecovery({ pieces: [] });
const brokenAfter = m.__recBroken();
m.__always(null);
say('other-callers-do-not-read-the-failure', brokenAfter === brokenBefore,
  'confirmRecovery runs with a digest that fails and does not touch the recovery-broken flag: it never reads the failure');

console.log(`CHECKS ${checks} fail=${fails}`);
process.exit(fails === 0 ? 0 : 1);
