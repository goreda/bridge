#!/usr/bin/env node
// middots: what mailAction answers for every shape the mail service can return - eight of them.
// Rule 173/174: the fixture runs the real mailAction with `call` standing in for the network and reads the object the
// page acts on (ok, error, status). The claim is those answers and no more.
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
const mailSrc = extract('async function mailAction(');

if (mode === 'baseline') {
  say('the-answer-is-parsed-unconditionally', mailSrc.includes('const body=await r.json();'),
    'mailAction parses the body with no guard, so a non-JSON answer throws into the silence line');
  say('a-json-error-is-read-off-a-possibly-null-body', mailSrc.includes('body.error') && !mailSrc.includes('typeof body'),
    'the error is read off a body that may be null');
  say('a-2xx-body-is-trusted-whole', mailSrc.includes('return r.ok ? {ok:true,...body}'),
    'any ok answer is spread into a success, whatever the body is');
  say('no-status-is-published', !mailSrc.includes('status:'),
    'no failure carries the status the service sent');
  console.log(`CHECKS ${checks} fail=${fails}`);
  process.exit(fails === 0 ? 0 : 1);
}

say('status-is-published', mailSrc.includes('status:r.status') && mailSrc.includes('status:0'),
  'every failure carries the status the service sent, and silence carries 0');
say('an-array-is-not-a-record', mailSrc.includes('Array.isArray(body)'),
  'an array body is excluded from the shapes that count as a record');

const mod = `
let __reply = null;
const call = async () => {
  if (__reply === 'throw') throw new Error('network');
  return {
    ok: __reply.ok,
    status: __reply.status,
    json: async () => { if (__reply.jsonFails) throw new Error('not json'); return __reply.body; },
  };
};
${mailSrc}
export { mailAction };
export const __set = (r) => { __reply = r; };
`;
const m = await import('data:text/javascript;base64,' + Buffer.from(mod, 'utf8').toString('base64'));

m.__set({ ok: false, status: 502, jsonFails: true });
const html502 = await m.mailAction('wipe', '123', 'a@b');
say('a-non-json-error-keeps-its-status', html502.ok === false && html502.status === 502 && /502/.test(html502.error || ''),
  'a 502 answered with a non-JSON body is a failure that names 502');

m.__set({ ok: false, status: 400, body: { error: 'code expired' } });
const jsonErr = await m.mailAction('wipe', '123', 'a@b');
say('a-json-error-keeps-its-own-message', jsonErr.ok === false && jsonErr.error === 'code expired' && jsonErr.status === 400,
  'a JSON error keeps the service own message and its status');

m.__set({ ok: false, status: 500, body: null });
const nullErr = await m.mailAction('wipe', '123', 'a@b');
say('a-null-error-body-keeps-its-status', nullErr.ok === false && nullErr.status === 500 && /500/.test(nullErr.error || ''),
  'a 500 whose JSON body is null is a failure with 500, not silence');

m.__set({ ok: true, status: 200, jsonFails: true });
const html200 = await m.mailAction('wipe', '123', 'a@b');
say('a-non-json-success-is-not-a-success', html200.ok === false && html200.status === 200,
  'a 200 answered with a non-JSON body is a failure that keeps 200 - never a success');

m.__set({ ok: true, status: 200, body: null });
const null200 = await m.mailAction('wipe', '123', 'a@b');
say('a-null-success-body-is-not-a-success', null200.ok === false && null200.status === 200,
  'a 200 whose JSON body is null is a failure that keeps 200, not a success');

m.__set({ ok: true, status: 200, body: [] });
const array200 = await m.mailAction('wipe', '123', 'a@b');
say('a-array-success-is-not-a-success', array200.ok === false && array200.status === 200,
  'a 200 whose JSON body is an array is a failure that keeps 200, not a success');

m.__set({ ok: true, status: 200, body: { purpose: 'wipe', sent: true } });
const good = await m.mailAction('wipe', '123', 'a@b');
say('a-json-success-passes-through', good.ok === true && good.purpose === 'wipe' && good.sent === true,
  'a parsed object on an ok answer is a success with its fields');

m.__set('throw');
const silent = await m.mailAction('wipe', '123', 'a@b');
say('silence-is-still-silence', silent.ok === false && silent.status === 0 && silent.error === 'the sync service did not answer',
  'a call that never answered is still the only silence');

console.log(`CHECKS ${checks} fail=${fails}`);
process.exit(fails === 0 ? 0 : 1);
