#!/usr/bin/env node
// middots: what pushNow answers, and what the real leave button does with that answer.
// Rule 173/174: the fixture runs the real pushNow with `call` standing in for the network, then runs the real
// leaveButton - the function the button's onClick awaits - with its five dependencies stubbed, and counts what the
// button does: how many times it leaves, how many times the post-leave work runs, and the sentence that reaches setNote.
// Usage: node files/check.mjs <sync.js> <account.js> [baseline|patched]
import fs from 'node:fs';

const syncSrc = fs.readFileSync(process.argv[2], 'utf8');
const acctSrc = fs.readFileSync(process.argv[3], 'utf8');
const mode = process.argv[4] || 'baseline';
let fails = 0, checks = 0;
const say = (n, ok, d) => { checks++; if (!ok) fails++; console.log(`CHECK ${n} ${ok ? 'PASS' : 'FAIL'} ${d}`); };
const extract = (src, sig) => {
  const s = src.indexOf(sig);
  if (s < 0) return '';
  let depth = 0, started = false;
  for (let i = s; i < src.length; i++) {
    if (src[i] === '{') { depth++; started = true; }
    else if (src[i] === '}') { depth--; if (started && depth === 0) return src.slice(s, i + 1); }
  }
  return '';
};
const pushSrc = extract(syncSrc, 'async function pushNow(');
const stepSrc = extract(acctSrc, 'function leaveStep(');
const btnSrc = extract(acctSrc, 'async function leaveButton(');
const onClick = extract(acctSrc, 'onClick: async () =>');
if (!pushSrc) { console.log('CHECKS 0 fail=1'); console.log('pushNow must be present in the file this card names'); process.exit(1); }

if (mode === 'baseline') {
  say('the-push-answer-is-a-boolean', /return (pending === null|stateWritesInFlight === 0|false);/.test(pushSrc) && !pushSrc.includes('status:'),
    'pushNow answers true or false and carries no status, so a 500 and a dead network read the same');
  say('the-push-parse-is-unguarded', pushSrc.includes('const j = await r.json();') && !pushSrc.includes('Number.isInteger(j.rev)'),
    'the body is parsed with no guard and its rev is never checked');
  say('the-page-has-one-sentence-for-every-failure', !acctSrc.includes('function leaveButton(') && acctSrc.includes("setNote('unsent changes kept · try again once online')"),
    'account.js says "try again once online" for every push that did not settle, a 500 included');
  console.log(`CHECKS ${checks} fail=${fails}`);
  process.exit(fails === 0 ? 0 : 1);
}

say('the-push-answer-carries-a-status', pushSrc.includes('return { ok: false, status: r.status, unsent: true, error: msg }') && pushSrc.includes('status: 0'),
  'every answer carries the status the service sent, and a call that never answered carries 0');
say('the-push-parse-is-guarded', pushSrc.includes('try { j = await r.json(); } catch'),
  'the body is parsed inside a guard, so a non-JSON answer is a body failure and not a throw');
say('the-button-runs-the-real-body', onClick.includes('await leaveButton('),
  'the leave button awaits leaveButton, so the body the checker runs is the body a person touches');
say('the-button-does-not-call-leave-itself', !/leave\s*\(\s*\)/.test(onClick),
  'the button itself never calls leave(): leaveButton is the one owner of that decision');

const stub = `
let pending = null, pendingGeneration = 0, stateWritesInFlight = 0, writeGeneration = 1, timer = 0, lastConfirmed = null, rev = 3;
let __throwOnSetBase = false, __remotes = [], __joined = true, __syncReady = true;
const REV_KEY = 'rev';
const window = { clearTimeout() {} };
const knownRev = () => rev;
const write = (k, v) => { rev = Number(v); };
const setBase = () => { if (__throwOnSetBase) throw new Error('storage'); };
const confirmRecovery = async () => {};
const syncReady = () => __syncReady;
const isJoined = () => __joined;
const beginWrite = () => ({ token: 't', scope: 's', generation: writeGeneration, pendingGeneration });
const currentOperation = (c) => !!c && c.generation === writeGeneration;
const remoteRead = (r, s) => ({ rev: r, state: s });
const onRemote = (x) => { __remotes.push(x); };
let __reply = null, __pendingDuringCall = false;
const call = async () => {
  if (__reply === 'throw') throw new Error('network');
  if (__pendingDuringCall) pending = { title: 'newer' }; /* a newer save arrives while the call is in flight */
  return {
    ok: __reply.ok,
    status: __reply.status,
    json: async () => { if (__reply.jsonFails) throw new Error('not json'); return __reply.body; },
  };
};
`;
const load = async (body) => import('data:text/javascript;base64,' + Buffer.from(body, 'utf8').toString('base64'));
const clickStub = `
let __push = null, __unsent = false, __notes = [], __leaves = 0, __dispatch = 0, __clear = 0, __onLeft = 0;
const pushFlushed = async () => __push;
const hasUnsent = () => __unsent;
const setNote = (n) => { __notes.push(n); };
const leave = () => { __leaves += 1; };
const clearPrivate = () => { __clear += 1; };
const onLeft = () => { __onLeft += 1; };
`;
const clickBody = onClick ? onClick.replace(/^onClick:\s*/, '') : '';
const mod = await load(`${stub}\n${pushSrc}\n${stepSrc}\n${btnSrc}\nexport { pushNow, leaveStep, leaveButton };\nexport const __set = (r) => { __reply = r; };\nexport const __pending = (v) => { pending = v; };\nexport const __setThrowOnSetBase = (v) => { __throwOnSetBase = v; };\nexport const __remoteList = () => __remotes;\nexport const __setJoined = (v) => { __joined = v; };\nexport const __setSyncReady = (v) => { __syncReady = v; };
export const __duringCall = (v) => { __pendingDuringCall = v; };`);
const clickMod = clickBody ? await load(`${stub.replace("const window = { clearTimeout() {} };", "const window = { clearTimeout() {}, dispatchEvent: () => { __dispatch += 1; } };")}\n${clickStub}\n${pushSrc}\n${stepSrc}\n${btnSrc}\nconst __click = ${clickBody};\nexport { pushNow, __click };\nexport const __set = (r) => { __reply = r; };\nexport const __pending = (v) => { pending = v; };\nexport const __setThrowOnSetBase = (v) => { __throwOnSetBase = v; };\nexport const __setJoined = (v) => { __joined = v; };\nexport const __setSyncReady = (v) => { __syncReady = v; };\nexport const __duringCall = (v) => { __pendingDuringCall = v; };\nexport const __arm = (push, unsent) => { __push = push; __unsent = unsent; };\nexport const __reset = () => { __notes.length = 0; __leaves = 0; __dispatch = 0; __clear = 0; __onLeft = 0; };\nexport const __counts = () => ({ notes: __notes.slice(), leaves: __leaves, dispatch: __dispatch, clear: __clear, onLeft: __onLeft });`) : null;

const run = async (reply, opts = {}) => {
  mod.__pending({ title: 'a' });
  mod.__set(reply);
  mod.__setThrowOnSetBase(!!opts.throwOnSetBase);
  mod.__setJoined(opts.joined !== false);
  mod.__setSyncReady(opts.syncReady !== false);
  mod.__duringCall(!!opts.pendingDuringCall);
  mod.__remoteList().length = 0;
  const r = await mod.pushNow();
  mod.__setThrowOnSetBase(false);
  return r;
};

const ok200 = await run({ ok: true, status: 200, body: { rev: 5 } });
say('a-confirmed-save-settles', ok200 && ok200.ok === true && ok200.status === 200, 'a 200 with a plain body carrying an integer rev is the settled save');
const revStr = await run({ ok: true, status: 200, body: { rev: '5' } });
say('a-rev-that-is-not-an-integer-is-not-a-record', revStr && revStr.ok === false && revStr.status === 200 && !!revStr.error, 'a 200 whose rev is a string is a body failure that keeps 200');
const broken200 = await run({ ok: true, status: 200, jsonFails: true });
say('a-200-with-a-broken-body-is-a-body-failure', broken200 && broken200.ok === false && broken200.status === 200 && !!broken200.error, 'a 200 answered with a non-JSON body keeps 200');
const html500 = await run({ ok: false, status: 500, jsonFails: true });
say('a-500-with-a-broken-body-keeps-its-status', html500 && html500.ok === false && html500.status === 500 && /500/.test(html500.error || ''), 'a 500 answered with HTML keeps 500 and names it');
const err500 = await run({ ok: false, status: 500, body: { error: 'disk full' } });
say('a-service-refusal-keeps-its-own-message', err500 && err500.ok === false && err500.status === 500 && err500.error === 'disk full', 'a JSON refusal keeps the service own message and its status');
const mergePayload = { rev: 7, state: { pieces: [{ id: 'p1', v: 2 }], scroll: { top: 40 } } };
const merged = await run({ ok: false, status: 409, body: mergePayload });
say('a-409-merges-and-says-so', merged && merged.ok === false && merged.status === 409 && merged.merged === true, 'the 409 answer is the merge path, named as a merge');
const got = mod.__remoteList();
say('a-409-merges-once-with-the-service-payload', got.length === 1 && got[0].rev === mergePayload.rev && JSON.stringify(got[0].state) === JSON.stringify(mergePayload.state),
  'the merge callback runs exactly once and receives exactly the payload the service sent - same rev, same state, field for field');
const nullState = await run({ ok: false, status: 409, body: { rev: 7, state: null } });
say('a-409-with-a-null-state-is-a-refusal', nullState && nullState.ok === false && nullState.status === 409 && nullState.merged === undefined && !!nullState.error && mod.__remoteList().length === 0,
  'a 409 whose state is null is a refusal, and nothing is merged');
const badState = await run({ ok: false, status: 409, body: { rev: 7, state: 'nope' } });
say('a-409-with-a-state-that-is-not-a-record-is-a-refusal', badState && badState.ok === false && badState.status === 409 && badState.merged === undefined && !!badState.error && mod.__remoteList().length === 0,
  'a 409 whose state is not an object is a refusal, and nothing is merged');
const broken409 = await run({ ok: false, status: 409, jsonFails: true });
say('a-409-with-a-broken-body-is-a-refusal', broken409 && broken409.ok === false && broken409.status === 409 && broken409.merged === undefined && !!broken409.error, 'a 409 whose body cannot be merged keeps 409 and is a refusal');
const thrown = await run('throw');
say('a-call-that-never-answered-is-silence', thrown && thrown.ok === false && thrown.status === 0 && thrown.silence === true, 'only a call that never answered is silence, and it carries 0');
const notReadyPush = await run(null, { syncReady: false, joined: true });
const signedOutPush = await run(null, { syncReady: false, joined: false });
mod.__pending(null);
const nothingPending = await mod.pushNow();
say('a-skipped-push-names-its-own-reason', notReadyPush.local === 'not-ready' && signedOutPush.local === 'signed-out' && nothingPending.local === 'nothing-pending' && !notReadyPush.silence && !signedOutPush.silence,
  'a push that was never attempted publishes which preparation was missing - signed-out, not-ready, nothing pending - and is not silence');
const afterResponse = await run({ ok: true, status: 200, body: { rev: 9 } }, { throwOnSetBase: true });
say('a-response-that-arrived-is-not-silence', afterResponse && afterResponse.ok === false && afterResponse.status === 200 && !afterResponse.silence, 'an error thrown after the response arrived keeps the status it came with');

const pressButton = async (reply, unsent, opts = {}) => {
  if (!clickMod) return { shown: [], leaves: -1, dispatch: -1, clear: -1, onLeft: -1, push: null };
  clickMod.__pending({ title: 'a' });
  clickMod.__set(reply);
  clickMod.__setThrowOnSetBase(!!opts.throwOnSetBase);
  clickMod.__setJoined(opts.joined !== false);
  clickMod.__setSyncReady(opts.syncReady !== false);
  clickMod.__duringCall(!!opts.pendingDuringCall);
  clickMod.__reset();
  const push = await clickMod.pushNow();
  clickMod.__arm(push, unsent);
  await clickMod.__click();
  const c = clickMod.__counts();
  return { push, shown: c.notes, leaves: c.leaves, dispatch: c.dispatch, clear: c.clear, onLeft: c.onLeft };
};

const b1 = await pressButton({ ok: true, status: 200, body: { rev: 5 } }, false);
say('a-settled-push-leaves-once', b1.leaves === 1 && b1.dispatch === 1 && b1.clear === 1 && b1.onLeft === 1 && b1.shown.length === 0,
  'the real button leaves exactly once and runs each post-leave callback exactly once, with no sentence');
const b2 = await pressButton({ ok: false, status: 500, body: { error: 'error 500' } }, true);
say('a-500-refusal-names-its-status-and-does-not-leave', b2.leaves === 0 && b2.dispatch === 0 && b2.clear === 0 && b2.onLeft === 0 && b2.shown.length === 1 && /500/.test(b2.shown[0]) && !/once online/.test(b2.shown[0]),
  'a 500 refusal shows a sentence naming 500, does not say "once online", and neither leaves nor runs the post-leave work');
const b3 = await pressButton('throw', true);
say('silence-is-the-only-once-online-sentence', b3.leaves === 0 && b3.shown.length === 1 && /once online/.test(b3.shown[0]),
  'a push that never answered is the one case that may say "try again once online"');
const b4 = await pressButton({ ok: false, status: 409, body: { rev: 7, state: {} } }, true);
say('a-merge-shows-another-device', b4.leaves === 0 && b4.shown.length === 1 && /another device/.test(b4.shown[0]), 'a merge shows the another-device sentence and does not leave');
const settled = await run({ ok: true, status: 200, body: { rev: 5 } });
say('a-settled-save-carries-its-status-and-is-fully-settled', settled.ok === true && settled.ack === true && settled.status === 200 && settled.unsent === false && !settled.error && !settled.silence && !settled.merged,
  'a save that settled with nothing behind it answers ok, keeps 200, and is unsent:false - the ACK is carried separately from any pending');
const ackHtml = await run({ ok: true, status: 200, jsonFails: true });
say('a-200-with-a-broken-body-is-not-an-ack', ackHtml.ack !== true && ackHtml.status === 200 && !!ackHtml.error,
  'a 200 whose body cannot be read keeps 200 and is not an ACK - the status alone never stands for one');
const ackRev = await run({ ok: true, status: 200, body: { rev: '5' } });
say('a-200-whose-rev-is-not-an-integer-is-not-an-ack', ackRev.ack !== true && ackRev.status === 200 && !!ackRev.error,
  'a 200 whose rev is not an integer keeps 200 and is not an ACK');
const ackLate = await run({ ok: true, status: 200, body: { rev: 5 } }, { throwOnSetBase: true });
say('an-error-after-the-response-is-not-an-ack', ackLate.ack !== true && ackLate.status === 200 && !!ackLate.error,
  'when the local confirm path throws after the response, the status is kept and the ACK is not set');
const ack201 = await run({ ok: true, status: 201, body: { rev: 6 } }, { pendingDuringCall: true });
say('a-201-ack-with-a-newer-change-is-acked-and-unsent', ack201.ack === true && ack201.status === 201 && ack201.unsent === true && ack201.ok === false,
  'a 201 that is a valid ACK with a newer change pending is an ACK and unsent, not a refusal');
const during = await run({ ok: true, status: 200, body: { rev: 5 } }, { pendingDuringCall: true });
say('a-newer-change-arriving-during-the-call-is-unsent', during.ok === false && during.status === 200 && during.unsent === true && !during.error && !during.silence && !during.merged,
  'when a newer change appears while the call is in flight, the real pushNow answers ok:false, unsent:true, status:200 - the save landed and a newer change is pending');
const b5 = await pressButton({ ok: true, status: 200, body: { rev: 5 } }, false, { pendingDuringCall: true });
say('a-save-that-landed-with-a-newer-change-says-so', b5.leaves === 0 && b5.shown.length === 1 && /newer change is still pending/.test(b5.shown[0]) && !/refused/.test(b5.shown[0]),
  'the real button, driven through that same in-flight newer change, says the save landed with a newer change still pending, and does not claim the service refused');
const nb1 = await pressButton({ ok: true, status: 200, jsonFails: true }, true);
say('a-200-with-a-broken-body-does-not-say-landed', nb1.leaves === 0 && nb1.shown.length === 1 && !/landed/.test(nb1.shown[0]) && !/newer change is still pending/.test(nb1.shown[0]),
  'the real button, driven by a 200 whose body cannot be read, does not say the save landed and does not leave');
const nb2 = await pressButton({ ok: true, status: 200, body: { rev: '5' } }, true);
say('a-200-whose-rev-is-not-an-integer-does-not-say-landed', nb2.leaves === 0 && nb2.shown.length === 1 && !/landed/.test(nb2.shown[0]),
  'the real button, driven by a 200 whose rev is not an integer, does not say the save landed and does not leave');
const nb3 = await pressButton({ ok: true, status: 200, body: { rev: 5 } }, true, { throwOnSetBase: true });
say('an-error-after-the-response-does-not-say-landed', nb3.leaves === 0 && nb3.shown.length === 1 && !/landed/.test(nb3.shown[0]),
  'the real button, driven by a response that arrived and then failed to be recorded, does not say the save landed and does not leave');
const nb4 = await pressButton({ ok: true, status: 201, body: { rev: 6 } }, false, { pendingDuringCall: true });
say('a-201-ack-with-a-newer-change-says-landed', nb4.leaves === 0 && nb4.shown.length === 1 && /newer change is still pending/.test(nb4.shown[0]) && !/refused/.test(nb4.shown[0]),
  'the real button, driven by a valid 201 ACK with a newer change pending, says the save landed and does not leave');
const nb5 = await pressButton({ ok: true, status: 201, body: { rev: 6 } }, false);
say('a-settled-201-leaves-once', nb5.leaves === 1 && nb5.shown.length === 0 && nb5.dispatch === 1 && nb5.clear === 1 && nb5.onLeft === 1,
  'a settled 201 ACK leaves exactly once and runs each post-leave callback exactly once');
const b5b = await pressButton({ ok: true, status: 200, body: { rev: 5 } }, true);
say('a-settled-push-with-a-later-change-does-not-leave', b5b.leaves === 0 && b5b.shown.length === 1 && /newer change is still pending/.test(b5b.shown[0]),
  'a settled push followed by a local change before the click keeps the page, and says why');
const b6 = await pressButton(null, true, { syncReady: false, joined: false });
say('a-signed-out-push-says-sign-in', b6.leaves === 0 && /sign in/.test(b6.shown[0] || '') && !/once online/.test(b6.shown[0] || ''), 'a push skipped because the profile is signed out says to sign in');
const b7 = await (async () => { const push = await run(null, { syncReady: false, joined: true }); return mod.leaveStep(push, true); })();
say('a-not-ready-push-says-not-ready', typeof b7.note === 'string' && /not ready/.test(b7.note) && !/sign in/.test(b7.note), 'a push skipped because sync is not ready says so, and does not claim the profile is signed out');
const b8 = await mod.leaveStep(null, true);
say('a-missing-answer-says-its-own-words', typeof b8.note === 'string' && !/once online/.test(b8.note), 'a push that reported nothing back says so');

console.log(`CHECKS ${checks} fail=${fails}`);
process.exit(fails === 0 ? 0 : 1);
