#!/usr/bin/env node
// middots: the three mail-family reads 1412 left alone - what each answers for the shapes the mail service can return.
// Rule 173/174: the fixture runs the real function with `call` standing in for the network and reads the object the page
// acts on (ok, error, status, unavailable, unknown). The claim is those answers and no more.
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
const authSrc = extract('async function authMode(attempt)');
const consumeSrc = extract('async function consumeMailLink()');
const joinSrc = extract('async function join(code, claim = false)');
const diagSrc = extract('function diagNote(attempt, leg, value)');
if (!authSrc || !consumeSrc || !joinSrc || !diagSrc) {
  console.log(`CHECKS 0 fail=1`); console.log('the three functions and diagNote must all be present in the file this card names');
  process.exit(1);
}

if (mode === 'baseline') {
  say('the-config-read-trusts-any-shape', authSrc.includes('return j;') && !authSrc.includes('Array.isArray(j)'),
    'authMode returns whatever r.json() gave it, null and arrays included');
  say('the-consume-read-parses-unguarded', consumeSrc.includes('const body=await r.json();'),
    'consumeMailLink parses with no guard, so a non-JSON answer falls into the silence line');
  say('the-join-read-trusts-any-shape', joinSrc.includes('j = await r.json();') && !joinSrc.includes('Array.isArray(j)'),
    'join parses inside a guard but never asks what shape it got');
  say('the-consume-and-join-failures-drop-the-status', !consumeSrc.includes('status:') && !joinSrc.includes('status: r.status'),
    'neither failure carries the status the service sent');
  console.log(`CHECKS ${checks} fail=${fails}`);
  process.exit(fails === 0 ? 0 : 1);
}

say('the-config-read-checks-the-shape', authSrc.includes('Array.isArray(j)'),
  'authMode refuses a body that is not a plain object');
say('the-consume-read-checks-the-shape', consumeSrc.includes('Array.isArray(body)'),
  'consumeMailLink refuses a body that is not a plain object');
say('the-join-read-checks-the-shape', joinSrc.includes('Array.isArray(j)'),
  'join refuses a body that is not a plain object');

const stub = `
let __reply = null;
const __config = { ok: true, status: 200, body: { mode: 'on' } };
const call = async (path) => {
  const r = (path === '/auth/config') ? __config : __reply;
  if (r === 'throw') throw new Error('network');
  return {
    ok: r.ok,
    status: r.status,
    json: async () => { if (r.jsonFails) throw new Error('not json'); return r.body; },
  };
};
`;
const load = async (body) => import('data:text/javascript;base64,' + Buffer.from(body, 'utf8').toString('base64'));

const stubOne = `
let __reply = null;
const call = async () => {
  if (__reply === 'throw') throw new Error('network');
  return {
    ok: __reply.ok,
    status: __reply.status,
    json: async () => { if (__reply.jsonFails) throw new Error('not json'); return __reply.body; },
  };
};
`;
const authMod = await load(`${stubOne}\n${diagSrc}\n${authSrc}\nexport { authMode };\nexport const __set = (r) => { __reply = r; };`);
const consumeMod = await load(`${stub}\nlet heldGrant = null;\nconst location = { pathname: '/' + 'A'.repeat(43), hash: '' };\nconst history = { replaceState() {} };\nconst adoptToken = () => {};\n${consumeSrc}\nexport { consumeMailLink };\nexport const __set = (r) => { __reply = r; };`);
const joinMod = await load(`${stub}\nlet loginAttempt = null, attemptSeq = 0;\n${diagSrc}\n${authSrc}\n${joinSrc}\nexport { join };\nexport const __set = (r) => { __reply = r; };`);

authMod.__set({ ok: false, status: 502, jsonFails: true });
const cfgHtml = await authMod.authMode(null);
say('a-non-json-config-is-unavailable', cfgHtml && cfgHtml.unavailable === true && cfgHtml.status === 502,
  'a config answered with a non-JSON body is unavailable and keeps 502');

authMod.__set({ ok: true, status: 200, body: null });
const cfgNull = await authMod.authMode(null);
say('a-null-config-is-unavailable', cfgNull && cfgNull.unavailable === true && cfgNull.status === 200,
  'a 200 whose config body is null is unavailable, not a config');

authMod.__set({ ok: true, status: 200, body: [] });
const cfgArr = await authMod.authMode(null);
say('an-array-config-is-unavailable', cfgArr && cfgArr.unavailable === true && cfgArr.status === 200,
  'a 200 whose config body is an array is unavailable, not a config');

authMod.__set({ ok: true, status: 200, body: { mode: 'on' } });
const cfgOk = await authMod.authMode(null);
say('a-plain-config-is-the-config', cfgOk && cfgOk.mode === 'on' && cfgOk.unavailable === undefined,
  'a plain object is the config the caller asked for');

authMod.__set('throw');
const cfgThrow = await authMod.authMode(null);
say('a-thrown-config-call-is-silence', cfgThrow && cfgThrow.unavailable === true && cfgThrow.status === 0,
  'only a call that never answered is silence, and it carries 0');

consumeMod.__set({ ok: false, status: 502, jsonFails: true });
const cHtml = await consumeMod.consumeMailLink();
say('a-non-json-consume-keeps-its-status', cHtml && cHtml.ok === false && cHtml.status === 502,
  'a 502 answered with a non-JSON body is a failure that keeps 502');

consumeMod.__set({ ok: true, status: 200, jsonFails: true });
const c200 = await consumeMod.consumeMailLink();
say('a-200-non-json-consume-is-not-a-success', c200 && c200.ok === false && c200.status === 200,
  'a 200 answered with a non-JSON body is a failure that keeps 200, never a success');

consumeMod.__set({ ok: true, status: 200, body: null });
const cNull = await consumeMod.consumeMailLink();
say('a-null-consume-body-is-not-a-success', cNull && cNull.ok === false && cNull.status === 200,
  'a 200 whose body is null is a failure that keeps 200');

consumeMod.__set({ ok: true, status: 200, body: [] });
const cArr = await consumeMod.consumeMailLink();
say('an-array-consume-body-is-not-a-success', cArr && cArr.ok === false && cArr.status === 200,
  'a 200 whose body is an array is a failure that keeps 200');

consumeMod.__set({ ok: true, status: 200, body: { grant: 'g1', purpose: 'email-new' } });
const cOk = await consumeMod.consumeMailLink();
say('a-grant-consume-passes-through', cOk && cOk.ok === true && cOk.grant === true,
  'a plain object carrying a grant is the success it always was');

consumeMod.__set('throw');
const cThrow = await consumeMod.consumeMailLink();
say('a-thrown-consume-call-is-silence', cThrow && cThrow.ok === false && cThrow.status === 0 && cThrow.error === 'the sync service did not answer',
  'only a call that never answered is silence, with 0 and the silence line');

joinMod.__set({ ok: false, status: 502, jsonFails: true });
const jHtml = await joinMod.join('code-1');
say('a-non-json-join-keeps-its-status', jHtml && jHtml.ok === false && jHtml.status === 502,
  'a 502 answered with a non-JSON body is a failure that keeps 502');

joinMod.__set({ ok: true, status: 200, body: null });
const jNull = await joinMod.join('code-1');
say('a-null-join-body-keeps-its-status', jNull && jNull.ok === false && jNull.status === 200,
  'a 200 whose body is null is a failure that keeps 200');

joinMod.__set({ ok: true, status: 200, body: [] });
const jArr = await joinMod.join('code-1');
say('an-array-join-body-keeps-its-status', jArr && jArr.ok === false && jArr.status === 200,
  'a 200 whose body is an array is a failure that keeps 200');

joinMod.__set({ ok: false, status: 400, body: { error: 'code expired' } });
const jErr = await joinMod.join('code-1');
say('a-json-join-error-keeps-its-message-and-status', jErr && jErr.ok === false && jErr.error === 'code expired' && jErr.status === 400,
  'a JSON error keeps the service own message and its status');

joinMod.__set({ ok: false, status: 404, body: { exists: false } });
const jUnknown = await joinMod.join('code-1');
say('an-unknown-code-is-still-unknown', jUnknown && jUnknown.ok === false && jUnknown.unknown === true && jUnknown.error === 'new code',
  'the 404 {exists:false} answer is still the unknown-code answer');

joinMod.__set({ ok: false, status: 429, body: { retryInSeconds: 600 } });
const jWait = await joinMod.join('code-1');
say('a-rate-limit-still-names-its-wait', jWait && jWait.ok === false && jWait.error === 'wait 10 min',
  'the 429 answer still names the wait in minutes');

joinMod.__set('throw');
const jThrow = await joinMod.join('code-1');
say('a-thrown-join-call-is-silence', jThrow && jThrow.ok === false && jThrow.status === 0 && jThrow.error === 'the sync service did not answer',
  'only a call that never answered is silence, with 0 and the silence line');

console.log(`CHECKS ${checks} fail=${fails}`);
process.exit(fails === 0 ? 0 : 1);
