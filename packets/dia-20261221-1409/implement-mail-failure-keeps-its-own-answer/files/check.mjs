#!/usr/bin/env node
// middots: what mailAction answers when the mail service replies with something this page cannot parse.
// Rule 173/174: the fixture runs the real mailAction with `call` standing in for the network and reads the object the
// page acts on (ok, error, status). Nothing about the page's rendering is claimed here.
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
const bindSrc = extract('async function bindEmail(');

if (mode === 'baseline') {
  say('the-answer-is-parsed-unconditionally', mailSrc.includes('const body=await r.json();'),
    'mailAction parses the body with no guard, so a non-JSON answer throws');
  say('a-non-json-answer-reads-as-silence', !mailSrc.includes('status:') && mailSrc.includes("error:'the sync service did not answer'"),
    'every failure answers the same silence line, with no status to tell them apart');
  say('the-sibling-already-guards-its-parse', bindSrc.includes('r.json().catch(()=>({}))'),
    'bindEmail in the same file reads its answer defensively, so the pattern exists');
  say('the-caller-keys-on-the-words', src.includes("the sync service did not answer"),
    'the page maps that sentence to its own "down" state');
  console.log(`CHECKS ${checks} fail=${fails}`);
  process.exit(fails === 0 ? 0 : 1);
}

say('a-good-answer-is-passed-through-whole', mailSrc.includes('return r.ok ? {ok:true,...body}'),
  'a successful answer is still spread into the result unchanged');
say('status-is-published', mailSrc.includes('status:r.status'),
  'the answer carries the status the service actually sent');

const mod = `
let __reply = null;
const call = async () => {
  if (__reply === 'throw') throw new Error('network');
  return {
    ok: __reply.ok,
    status: __reply.status,
    json: async () => { if (__reply.jsonFails) throw new Error('not json'); return __reply.body || {}; },
  };
};
${mailSrc}
export { mailAction };
export const __set = (r) => { __reply = r; };
`;
const m = await import('data:text/javascript;base64,' + Buffer.from(mod, 'utf8').toString('base64'));

m.__set({ ok: false, status: 502, jsonFails: true });
const bad = await m.mailAction('wipe', '123', 'a@b');
say('a-non-json-error-keeps-its-status', bad.ok === false && bad.status === 502 && /502/.test(bad.error || ''),
  'a 502 answered with a body this page cannot parse is reported as 502, not as silence');

m.__set({ ok: false, status: 400, body: { error: 'code expired' } });
const jsonErr = await m.mailAction('wipe', '123', 'a@b');
say('a-json-error-keeps-its-own-message', jsonErr.ok === false && jsonErr.error === 'code expired' && jsonErr.status === 400,
  'a JSON error keeps the service own message and its status');

m.__set('throw');
const silent = await m.mailAction('wipe', '123', 'a@b');
say('silence-is-still-silence', silent.ok === false && silent.status === 0 && silent.error === 'the sync service did not answer',
  'a call that never answered is still reported as silence, with status 0');

m.__set({ ok: true, status: 200, body: { purpose: 'wipe', sent: true } });
const good = await m.mailAction('wipe', '123', 'a@b');
say('a-good-answer-passes-through', good.ok === true && good.purpose === 'wipe' && good.sent === true,
  'a good answer passes its fields through unchanged');

console.log(`CHECKS ${checks} fail=${fails}`);
process.exit(fails === 0 ? 0 : 1);
