#!/usr/bin/env node
/* SKELETON, written by the desk. The implementation fills the assertions and runs it; the desk ran nothing.
 * Runs on Linux with node only: no Mac, no Xcode, no network.
 *
 * The change this drives: the optional transcription counters read at app.js:1322 is a non-urgent ('other') request
 * reservation in the page's own budget (app.js:1319-1320), and the budget module already takes an AbortSignal at
 * reserve(kind, job, {signal}) (admin-transcribe-budget.js:10-11) and bounds everything it tracks to its own window,
 * windowMs = 60000 (admin-transcribe-budget.js:3). Today the counters fetch passes no signal, so a stalled server
 * holds the mount until the browser gives up.
 *
 * The read gets a local deadline from that window: arm one AbortSignal with windowMs and hand it to both the
 * reservation and the fetch. Nothing else changes - success still gates the lazy import at :1325, the catch at
 * :1330 still means "no mount", and the cleanup at :1331 still runs.
 *
 * T1 fast success -> ok, and the caller's import decision is unchanged
 * T2 non-OK answer -> not ok, and no import
 * T3 deadline fires at windowMs -> not ok with a timeout reason, and the promise settles without waiting for the
 *    fake server
 * T4 the signal/timer is cleared on all three outcomes
 * T5 a budget refusal (localDeferred carrying retryAfterMs, admin-transcribe-budget.js:22) -> no mount and no
 *    network call at all
 * T6 negative control: leaving the timer armed after success must fail T4
 *
 * Run: node test/transcribe-counters-deadline.test.mjs  (from the middots tree)
 */
import assert from 'node:assert/strict';
import { readCountersWithinBudget } from '../src/transcribe-counters.js'; /* the module the change adds */

const WINDOW_MS = 60000; /* admin-transcribe-budget.js:3, windowMs - not a number this test invents */
function fakeClock() {
  let armed = 0, fired = null;
  return {
    arm(ms) { assert.equal(ms, WINDOW_MS); armed++; return { clear() { armed--; } }; },
    get armed() { return armed; },
    fire() { if (fired) fired(); },
    setHandler(fn) { fired = fn; },
  };
}
const cases = {
  'T1 fast success, import decision unchanged': async () => { assert.fail('not implemented'); },
  'T2 non-OK answer, no import': async () => { assert.fail('not implemented'); },
  'T3 deadline fires at windowMs, read settles as timeout': async () => { assert.fail('not implemented'); },
  'T4 signal and timer cleared on success, non-OK and timeout': async () => { assert.fail('not implemented'); },
  'T5 budget refusal falls back with no network call': async () => { assert.fail('not implemented'); },
  'T6 negative control: an armed timer after success fails T4': async () => { assert.fail('not implemented'); },
};
for (const [name, fn] of Object.entries(cases)) {
  try { await fn(); console.log('PASS ' + name); }
  catch (e) { console.log('FAIL ' + name + ' :: ' + e.message); process.exitCode = 1; }
}
