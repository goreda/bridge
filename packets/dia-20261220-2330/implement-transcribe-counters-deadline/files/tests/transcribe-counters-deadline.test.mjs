#!/usr/bin/env node
/* SKELETON, written by the desk. The implementation fills the assertions and runs it; the desk ran nothing.
 * Runs on Linux with node only: no Mac, no Xcode, no network.
 *
 * The change this drives: the optional transcription counters read at app.js:1322 passes no signal, so a stalled
 * server holds the mount until the browser gives up. The read gets a local deadline and nothing else changes -
 * success still gates the lazy import at :1325, the catch at :1330 still means "no mount", the cleanup at :1331
 * still runs.
 *
 * THE NUMBER IS A CHOSEN POLICY, NOT A DERIVED ONE. COUNTERS_DEADLINE_MS = 5000 is chosen by the owner, not read off
 * the budget module. The module's windowMs = 60000 is its rolling rate-limit window and must not be reused as a
 * request timeout.
 *
 * SCOPE: this bounds the fetch only. The module's signal checks do not cancel a pending locks.request, so lock
 * acquisition is out of scope; a non-urgent budget overrun already returns without waiting (localDeferred with
 * retryAfterMs).
 *
 * T1 fast success -> ok, and the caller's import decision is unchanged
 * T2 non-OK answer -> not ok, and no import
 * T3 the deadline fires at COUNTERS_DEADLINE_MS -> not ok with a timeout reason, and the promise settles without
 *    waiting for the fake server
 * T4 the signal and timer are cleared on all three outcomes
 * T5 a budget refusal (localDeferred carrying retryAfterMs) -> no mount and no network call at all
 * T6 negative control: leaving the timer armed after success must fail T4
 *
 * Run: node test/transcribe-counters-deadline.test.mjs  (from the middots tree)
 */
import assert from 'node:assert/strict';
import { readCountersWithinBudget, COUNTERS_DEADLINE_MS } from '../src/transcribe-counters.js';

const CHOSEN_MS = 5000; /* CHOSEN POLICY, not derived from admin-transcribe-budget.js */
assert.equal(COUNTERS_DEADLINE_MS, CHOSEN_MS);
function fakeClock() {
  let armed = 0, fired = null;
  return {
    arm(ms) { assert.equal(ms, CHOSEN_MS); armed++; return { clear() { armed--; } }; },
    get armed() { return armed; },
    fire() { if (fired) fired(); },
    setHandler(fn) { fired = fn; },
  };
}
const cases = {
  'T1 fast success, import decision unchanged': async () => { assert.fail('not implemented'); },
  'T2 non-OK answer, no import': async () => { assert.fail('not implemented'); },
  'T3 deadline fires at COUNTERS_DEADLINE_MS, read settles as timeout': async () => { assert.fail('not implemented'); },
  'T4 signal and timer cleared on success, non-OK and timeout': async () => { assert.fail('not implemented'); },
  'T5 budget refusal falls back with no network call': async () => { assert.fail('not implemented'); },
  'T6 negative control: an armed timer after success fails T4': async () => { assert.fail('not implemented'); },
};
for (const [name, fn] of Object.entries(cases)) {
  try { await fn(); console.log('PASS ' + name); }
  catch (e) { console.log('FAIL ' + name + ' :: ' + e.message); process.exitCode = 1; }
}
