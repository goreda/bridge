#!/usr/bin/env node
/* A second, concurrent email-bind must not be told to check a mailbox nothing was sent to.
 *
 * startBinding stages the new address through the authority's /bind-pending and only then reserves a link and
 * queues the mail. When two requests arrive with the same grant, one wins the stage and the other loses it - and
 * the loser used to get the same 200 {checkMail:true} as the winner, with no reservation and no mail. The user
 * then waits for a message that was never queued.
 *
 * The uniform 200 belongs to the unauthenticated start() routes, where it hides the difference between an unknown,
 * an occupied and an exhausted address (anti-enumeration). Here the caller already holds a valid email-bind grant,
 * so there is nothing to enumerate and the loser must be told the link is spent.
 *
 * T1 a legitimate first bind: 200 {checkMail:true} and exactly one queued mail
 * T2 two concurrent binds on one grant: one 200, one 403 'link expired or used', and still exactly one mail
 * T3 the staged path reserves and queues exactly once (no double mail on a single stage)
 * T4 start() keeps its uniform answer: occupied and delivery-failed both look like 200 {checkMail:true}
 *
 * Run: node service/test/rebind-double-submit.test.mjs
 */
import assert from 'node:assert/strict';
import { magicRoute } from '../src/magic-link-routes.mjs';

const AAD = new TextEncoder().encode('middots-identity-v1');
const ADDRESS_KEY = Buffer.alloc(32, 7).toString('base64');
const key = await crypto.subtle.importKey('raw', Uint8Array.from(Buffer.from(ADDRESS_KEY, 'base64')), 'AES-GCM', false, ['encrypt', 'decrypt']);
/* the same sealed descriptor the worker writes: iv(12) || AES-GCM(JSON, aad 'middots-identity-v1') */
async function seal(descriptor) {
  const iv = crypto.getRandomValues(new Uint8Array(12));
  const ct = new Uint8Array(await crypto.subtle.encrypt({ name: 'AES-GCM', iv, additionalData: AAD }, key, new TextEncoder().encode(JSON.stringify(descriptor))));
  const bytes = new Uint8Array(iv.length + ct.length); bytes.set(iv); bytes.set(ct, 12);
  return Buffer.from(bytes).toString('base64');
}

const GRANT_TOKEN = `wg1.${'A'.repeat(43)}`;
const EMAIL = 'alice@example.com';
const sealed = await seal({ email: EMAIL, dataKey: Buffer.alloc(32, 3).toString('base64') });

let pass = 0, total = 0;
const check = (name, cond, detail) => { total += 1; if (cond) { pass += 1; console.log(`ok - ${name}`); } else { console.log(`FAIL - ${name}: ${JSON.stringify(detail)}`); process.exitCode = 1; } };

/* the authority and the mail service, scripted per test: bindPending decides who wins the stage */
function harness({ bindPending = () => ({ ok: true }), prepared = () => ({ ok: true }), mailFails = false } = {}) {
  const calls = { bindPending: 0, reserve: 0, queued: 0, enqueue: 0 };
  const env = {
    MAGIC_LINK_ENABLED: 'true',
    AUTH_INDEX_SECRET: 'local-only-secret',
    AUTH_ADDRESS_KEY: ADDRESS_KEY,
    AUTH_MAIL_DAY_CAP: '20',
    ALLOWED_ORIGIN: 'http://localhost',
    MAIL_ENQUEUE_KEY: 'local-only-service',
    AUTH_REGISTRY: {
      idFromName: (x) => x,
      get: () => ({ fetch: async (req) => {
        const path = new URL(req.url).pathname;
        const body = await req.json().catch(() => ({}));
        if (path === '/grant') return Response.json({ purpose: 'email-bind', sealed, profileId: 'p_fixture', payload: EMAIL });
        if (path === '/bind-pending') { calls.bindPending += 1; return Response.json(bindPending(calls.bindPending, body)); }
        if (path === '/reserve') { calls.reserve += 1; return Response.json({ reserved: true }); }
        if (path === '/queued') { calls.queued += 1; return Response.json({ ok: true }); }
        if (path === '/prepare') return Response.json(prepared(calls.bindPending));
        return Response.json({ error: 'unexpected' }, { status: 400 });
      } }),
    },
    MAIL_SERVICE: { fetch: async (req) => {
      calls.enqueue += 1;
      if (mailFails) return new Response('nope', { status: 500 });
      const v = await req.json();
      return Response.json({ id: v.id, status: 'ready' });
    } },
  };
  return { env, calls };
}

const bindRequest = () => new Request('http://localhost/auth/email/start', {
  method: 'POST',
  headers: { 'CF-Connecting-IP': 'local', Origin: 'http://localhost', 'Content-Type': 'application/json', Authorization: `Bearer ${GRANT_TOKEN}` },
  body: JSON.stringify({ email: EMAIL }),
});

/* T1: the legitimate first bind */
{
  const { env, calls } = harness();
  const res = await magicRoute(bindRequest(), env, '/auth/email/start');
  const body = await res.json();
  check('T1 a first bind answers 200 checkMail', res.status === 200 && body.checkMail === true, { status: res.status, body });
  check('T1 and queues exactly one mail', calls.enqueue === 1 && calls.reserve === 1, calls);
}

/* T2: two concurrent binds on one grant - the stage admits one */
{
  const { env, calls } = harness({ bindPending: (n) => ({ ok: n === 1 }) });
  const [a, b] = await Promise.all([
    magicRoute(bindRequest(), env, '/auth/email/start'),
    magicRoute(bindRequest(), env, '/auth/email/start'),
  ]);
  const out = await Promise.all([a.json(), b.json()]);
  const statuses = [a.status, b.status].sort((x, y) => x - y);
  const loser = [a, b][a.status === 403 ? 0 : 1];
  const loserBody = out[a.status === 403 ? 0 : 1];
  check('T2 the losing bind is refused, the winning one answers 200', statuses[0] === 200 && statuses[1] === 403, { statuses, out });
  check('T2 the refusal is the spent-link answer', loser.status === 403 && loserBody.error === 'link expired or used', loserBody);
  check('T2 only the winner queues a mail', calls.enqueue === 1, calls);
}

/* T3: one stage, one mail - the staged path cannot queue twice */
{
  const { env, calls } = harness();
  const res = await magicRoute(bindRequest(), env, '/auth/email/start');
  check('T3 a single stage reserves once and queues once', res.status === 200 && calls.reserve === 1 && calls.queued === 1 && calls.enqueue === 1, calls);
}

/* T4: start() keeps its uniform answer (anti-enumeration), whatever the authority says */
{
  const occupied = harness({ prepared: () => ({ ok: false, reason: 'occupied' }) });
  const failed = harness({ mailFails: true });
  const a = await magicRoute(new Request('http://localhost/auth/register', {
    method: 'POST', headers: { 'CF-Connecting-IP': 'local', Origin: 'http://localhost', 'Content-Type': 'application/json' },
    body: JSON.stringify({ code: 'Aa1!', email: EMAIL }),
  }), occupied.env, '/auth/register');
  const b = await magicRoute(new Request('http://localhost/auth/register', {
    method: 'POST', headers: { 'CF-Connecting-IP': 'local', Origin: 'http://localhost', 'Content-Type': 'application/json' },
    body: JSON.stringify({ code: 'Aa1!', email: EMAIL }),
  }), failed.env, '/auth/register');
  const [ba, bb] = [await a.json(), await b.json()];
  check('T4 an occupied address and a failed delivery look the same', a.status === 200 && b.status === 200 && JSON.stringify(ba) === JSON.stringify(bb) && ba.checkMail === true, { a: [a.status, ba], b: [b.status, bb] });
}

console.log(`rebind double submit: ${pass}/${total} passed`);
if (pass !== total) process.exitCode = 1;
