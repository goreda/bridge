#!/usr/bin/env node
/* SKELETON, written by the desk. The implementation fills the assertions and runs it; the desk ran nothing.
 * Runs on Linux with node only: no Mac, no Xcode, no network.
 *
 * The change this drives: each of the two transport sites outside the reservation outcome path writes one bounded
 * local outcome label - magic-link-routes.mjs:126 (the deliver closure inside start(), whose result reserveLink
 * reports at magic-link-core.mjs:51-52) and :226 (gone(), the notice enqueue). The existing records at :127, :137
 * and :138 belong to the reservation path and must not gain a second, duplicate event.
 *
 * NOTE ON THE PACKET COPY: files/src/magic-link-routes.mjs:91 is redacted (the E2E recipient literal). Restore that
 * line from the base before patching; the tests below take the recipient from their own fixture, never from :91.
 *
 * T1 fake success at :126 -> one outcome event with a bounded label, no extra mail call, returned answer unchanged
 * T2 fake transport failure at :126 -> one outcome event, no extra mail call, no thrown change
 * T3 fake success and fake failure at :226 -> one outcome event each, no extra mail call
 * T4 a reservation-path case keeps exactly its existing record and gains no duplicate event
 * T5 negative control: with one of the two new emissions removed, T1 or T3 must fail
 *
 * Run: node service/test/mail-outcomes.test.mjs  (from the middots tree)
 */
import assert from 'node:assert/strict';
import { magicRoute } from '../src/magic-link-routes.mjs';

const events = [];
const mails = [];
const FIXTURE_RECIPIENT = 'fixture@example.invalid'; /* the test's own value; never the redacted source literal */
function fakeEnv({ failEnqueue = false } = {}) {
  return {
    MAGIC_LINK_ENABLED: 'true',
    AUTH_REGISTRY: { idFromName: n => n, get: () => ({ fetch: async () => new Response(JSON.stringify({ ok: true }), { status: 200 }) }) },
    AUTH_ADDRESS_KEY: Buffer.alloc(32, 7).toString('base64'),
    AUTH_INDEX_SECRET: 'test-secret',
    MAIL_SERVICE: 'fake',
    MAIL_ENQUEUE_KEY: 'k',
    AUTH_MAIL_DAY_CAP: '100',
    E2E_FIXTURE: 'false',
    E2E_RECIPIENT: FIXTURE_RECIPIENT,
    __events: events,
    __mails: mails,
  };
}
/* TODO(implementation): wire the module's injected transport and its outcome sink to mails/events above.
   The skeleton names the cases; it does not yet construct the requests. */
const cases = {
  'T1 :126 success, one event, one mail': async () => { assert.fail('not implemented'); },
  'T2 :126 transport failure, one event, one mail attempt': async () => { assert.fail('not implemented'); },
  'T3 :226 notice enqueue, one event per outcome': async () => { assert.fail('not implemented'); },
  'T4 reservation path unchanged, no duplicate event': async () => { assert.fail('not implemented'); },
  'T5 negative control: a removed emission fails T1 or T3': async () => { assert.fail('not implemented'); },
};
for (const [name, fn] of Object.entries(cases)) {
  try { await fn(); console.log('PASS ' + name); }
  catch (e) { console.log('FAIL ' + name + ' :: ' + e.message); process.exitCode = 1; }
}
