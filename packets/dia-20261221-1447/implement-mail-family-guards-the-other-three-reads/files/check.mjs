#!/usr/bin/env node
// middots: the three mail-family reads 1412 left alone - what each answers for the shapes the mail service can return.
// Rule 173/174: the fixture runs the real function with `call` standing in for the network and reads the object the page
// acts on (ok, error, status, unavailable, unknown). The claim is those answers and no more.
// Recut 1: the reviewer's six findings are in this file as checks - the message and the status are both read (so a
// parse failure that keeps the status but keeps the silence line is caught), a config error keeps the service's own
// message, join has a real success case, and the 404/429 answers are asserted as the two status-less typed exceptions.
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
const SILENCE = 'the sync service did not answer';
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
  say('the-config-refusal-carries-no-message', !authSrc.includes('error:'),
    'authMode answers a non-ok response with unavailable and the status, and drops the service own message');
  say('the-consume-read-parses-unguarded', consumeSrc.includes('const body=await r.json();'),
    'consumeMailLink parses with no guard, so a non-JSON answer falls into the silence line');
  say('the-join-read-trusts-any-shape', joinSrc.includes('j = await r.json();') && !joinSrc.includes('Array.isArray(j)'),
    'join parses inside a guard but never asks what shape it got');
  say('the-consume-and-join-failures-drop-the-status', !consumeSrc.includes('status:') && !joinSrc.includes('status: r.status'),
    'neither failure carries the status the service sent');
  say('the-join-answer-collapses-the-config-refusal', joinSrc.includes('if(capability.unavailable)return {ok:false,error:"the sync service did not answer"};') && !joinSrc.includes('capability.status'),
    'join turns every config refusal into a status-less did-not-answer, so a correctly classified config failure is lost one layer up');
  console.log(`CHECKS ${checks} fail=${fails}`);
  process.exit(fails === 0 ? 0 : 1);
}

say('the-config-read-checks-the-shape', authSrc.includes("typeof j!=='object' || Array.isArray(j)"),
  'authMode refuses a body that is not a plain object');
say('the-consume-read-checks-the-shape', consumeSrc.includes('Array.isArray(body)'),
  'consumeMailLink refuses a body that is not a plain object');
say('the-join-read-checks-the-shape', joinSrc.includes('Array.isArray(j)'),
  'join refuses a body that is not a plain object');
say('the-join-answer-carries-the-config-status', joinSrc.includes('capability.status') && !joinSrc.includes('if(capability.unavailable)return {ok:false,error:"the sync service did not answer"};'),
  'join carries the config refusal status and message into its own answer instead of collapsing it');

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
const stubJoin = `
let __reply = null;
let __config = { ok: true, status: 200, body: { mode: 'on' } };
const __calls = [];
const call = async (path) => {
  __calls.push(path);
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

const authMod = await load(`${stubOne}\n${diagSrc}\n${authSrc}\nexport { authMode };\nexport const __set = (r) => { __reply = r; };`);
const consumeMod = await load(`${stubOne}\nlet heldGrant = null;\nconst location = { pathname: '/' + 'A'.repeat(43), hash: '' };\nconst history = { replaceState() {} };\nconst adoptToken = () => {};\n${consumeSrc}\nexport { consumeMailLink };\nexport const __set = (r) => { __reply = r; };`);
const joinMod = await load(`${stubJoin}\nlet loginAttempt = null, attemptSeq = 0;\nconst adoptToken = () => {};\n${diagSrc}\n${authSrc}\n${joinSrc}\nexport { join };\nexport const __set = (r) => { __reply = r; };\nexport const __setConfig = (r) => { __config = r; };\nexport const __log = () => __calls;`);

authMod.__set({ ok: false, status: 502, jsonFails: true });
const cfgHtml = await authMod.authMode(null);
say('a-non-json-config-is-unavailable', cfgHtml && cfgHtml.unavailable === true && cfgHtml.status === 502 && /502/.test(cfgHtml.error || ''),
  'a config answered with a non-JSON body is unavailable, keeps 502 and names it');

authMod.__set({ ok: false, status: 400, body: { error: 'config locked' } });
const cfgErr = await authMod.authMode(null);
say('a-config-error-keeps-the-service-message', cfgErr && cfgErr.unavailable === true && cfgErr.status === 400 && cfgErr.error === 'config locked',
  'a 400 config answer keeps the service own message and its status');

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
say('a-thrown-config-call-is-silence', cfgThrow && cfgThrow.unavailable === true && cfgThrow.status === 0 && cfgThrow.error === undefined,
  'only a call that never answered is silence, it carries 0, and it has no service message to carry');

consumeMod.__set({ ok: false, status: 502, jsonFails: true });
const cHtml = await consumeMod.consumeMailLink();
say('a-non-json-consume-keeps-its-status', cHtml && cHtml.ok === false && cHtml.status === 502 && cHtml.error !== SILENCE,
  'a 502 answered with a non-JSON body is a failure that keeps 502 and does not say the service failed to answer');

consumeMod.__set({ ok: true, status: 200, jsonFails: true });
const c200 = await consumeMod.consumeMailLink();
say('a-200-non-json-consume-is-not-a-success', c200 && c200.ok === false && c200.status === 200 && c200.error !== SILENCE,
  'a 200 answered with a non-JSON body is a failure that keeps 200, never a success');

consumeMod.__set({ ok: true, status: 200, body: null });
const cNull = await consumeMod.consumeMailLink();
say('a-null-consume-body-is-not-a-success', cNull && cNull.ok === false && cNull.status === 200,
  'a 200 whose body is null is a failure that keeps 200');

consumeMod.__set({ ok: true, status: 200, body: [] });
const cArr = await consumeMod.consumeMailLink();
say('an-array-consume-body-is-not-a-success', cArr && cArr.ok === false && cArr.status === 200,
  'a 200 whose body is an array is a failure that keeps 200');

consumeMod.__set({ ok: false, status: 400, body: { error: 'link expired' } });
const cErr = await consumeMod.consumeMailLink();
say('a-consume-error-keeps-its-service-message', cErr && cErr.ok === false && cErr.error === 'link expired' && cErr.status === 400,
  'a JSON error keeps the service own message and its status');

consumeMod.__set({ ok: false, status: 400, body: {} });
const cErrBare = await consumeMod.consumeMailLink();
say('a-consume-error-without-a-message-names-the-status', cErrBare && cErrBare.ok === false && cErrBare.error === 'error 400' && cErrBare.status === 400,
  'a non-ok body with no message still yields a defined message, and it names the status');

consumeMod.__set({ ok: true, status: 200, body: { grant: 'g1', purpose: 'email-new' } });
const cOk = await consumeMod.consumeMailLink();
say('a-grant-consume-passes-through', cOk && cOk.ok === true && cOk.grant === true,
  'a plain object carrying a grant is the success it always was');

consumeMod.__set('throw');
const cThrow = await consumeMod.consumeMailLink();
say('a-thrown-consume-call-is-silence', cThrow && cThrow.ok === false && cThrow.status === 0 && cThrow.error === SILENCE,
  'only a call that never answered is silence, with 0 and the silence line');

joinMod.__set({ ok: false, status: 502, jsonFails: true });
const jHtml = await joinMod.join('code-1');
say('a-non-json-join-keeps-its-status-and-says-answered', jHtml && jHtml.ok === false && jHtml.status === 502 && jHtml.error !== SILENCE,
  'a 502 answered with a non-JSON body keeps 502 and does not claim the service never answered');

joinMod.__set({ ok: true, status: 200, body: null });
const jNull = await joinMod.join('code-1');
say('a-null-join-body-keeps-its-status', jNull && jNull.ok === false && jNull.status === 200 && jNull.error !== SILENCE,
  'a 200 whose body is null is a failure that keeps 200 and says the body could not be read');

joinMod.__set({ ok: true, status: 200, body: [] });
const jArr = await joinMod.join('code-1');
say('an-array-join-body-keeps-its-status', jArr && jArr.ok === false && jArr.status === 200 && jArr.error !== SILENCE,
  'a 200 whose body is an array is a failure that keeps 200 and says the body could not be read');

joinMod.__set({ ok: false, status: 400, body: { error: 'code expired' } });
const jErr = await joinMod.join('code-1');
say('a-json-join-error-keeps-its-message-and-status', jErr && jErr.ok === false && jErr.error === 'code expired' && jErr.status === 400,
  'a JSON error keeps the service own message and its status');

joinMod.__set({ ok: true, status: 200, body: { token: 't1', created: true } });
const jOk = await joinMod.join('code-1');
say('a-successful-join-passes-through', jOk && jOk.ok === true && jOk.created === true && jOk.admin === false,
  'a plain object on an ok answer is the successful join it always was');

joinMod.__set({ ok: false, status: 404, body: { exists: false } });
const jUnknown = await joinMod.join('code-1');
say('an-unknown-code-is-still-unknown', jUnknown && jUnknown.ok === false && jUnknown.unknown === true && jUnknown.error === 'new code' && jUnknown.status === undefined,
  'the 404 {exists:false} answer is still the status-less unknown-code answer, unchanged');

joinMod.__set({ ok: false, status: 429, body: { retryInSeconds: 600 } });
const jWait = await joinMod.join('code-1');
say('a-rate-limit-still-names-its-wait', jWait && jWait.ok === false && jWait.error === 'wait 10 min' && jWait.status === undefined,
  'the 429 answer is still the status-less wait answer, unchanged');

joinMod.__setConfig({ ok: false, status: 400, body: { error: 'config locked' } });
joinMod.__set({ ok: false, status: 500, body: { error: 'unused' } });
joinMod.__log().length = 0;
const jCfgErr = await joinMod.join('code-1');
say('a-config-refusal-reaches-the-join-answer', jCfgErr && jCfgErr.ok === false && jCfgErr.status === 400 && jCfgErr.error === 'config locked',
  'a 400 config refusal reaches join own answer with its status and the service own message');
say('no-join-request-is-sent-when-the-config-is-refused', joinMod.__log().length === 1 && joinMod.__log()[0] === '/auth/config',
  'join still sends no /join request when the config read refuses');

joinMod.__setConfig({ ok: true, status: 200, jsonFails: true });
joinMod.__log().length = 0;
const jCfgBroken = await joinMod.join('code-1');
say('a-broken-config-reaches-the-join-answer', jCfgBroken && jCfgBroken.ok === false && jCfgBroken.status === 200 && jCfgBroken.error !== SILENCE,
  'a config answered with a broken body reaches join own answer as a body failure, not as silence');

joinMod.__setConfig('throw');
const jCfgThrow = await joinMod.join('code-1');
say('a-join-whose-config-never-answered-is-silence', jCfgThrow && jCfgThrow.ok === false && jCfgThrow.status === 0 && jCfgThrow.error === SILENCE,
  'a config call that never answered is still the silence line with 0');
joinMod.__setConfig({ ok: true, status: 200, body: { mode: 'on' } });

joinMod.__set('throw');
const jThrow = await joinMod.join('code-1');
say('a-thrown-join-call-is-silence', jThrow && jThrow.ok === false && jThrow.status === 0 && jThrow.error === SILENCE,
  'only a call that never answered is silence, with 0 and the silence line');

console.log(`CHECKS ${checks} fail=${fails}`);
process.exit(fails === 0 ? 0 : 1);
