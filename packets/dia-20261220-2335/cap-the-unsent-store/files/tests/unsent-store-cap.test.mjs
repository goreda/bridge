#!/usr/bin/env node
/* SKELETON, written by the desk. The implementation fills the assertions and runs it; the desk ran nothing.
 * Runs on Linux with node only: no Mac, no Xcode, no network.
 *
 * SCOPE: one file, unsent-keep.js. The reset path's guarantee is existing behaviour and stays: an automatic reset
 * (preserveLegacy true) keeps every middots-unsent-401- key, and only the explicit whole-device wipe removes them.
 *
 * The change this drives: keepUnsent has no bound - :13 collects the module's own keys, :18-20 picks the next free
 * index, :22 writes and reads back - so the store grows forever. The change bounds it by count and age with NAMED
 * constants and evicts oldest-first, only keys this module owns, returning what it evicted in the result.
 *
 * BOUNDARY BEHAVIOUR, stated for any chosen number N:
 *   - exactly at the limit: nothing is evicted, the write succeeds
 *   - one past the limit: exactly the oldest entries go, the new one stays
 * The values themselves are the implementation's stated decision; the desk does not choose them.
 *
 * T1 exactly at the limit -> no eviction, kept:'new', the count equals the limit
 * T2 one past the limit -> exactly the oldest entry goes, the new one is present, evicted is reported
 * T3 a foreign key (a middots- key that is not middots-unsent-401-) is never evicted, whatever the pressure
 * T4 an entry older than the age bound is evicted even when the count is under the limit
 * T5 resetRemoves keeps every unsent key under an automatic reset and removes everything when preserveLegacy is false
 * T6 negative control: a build that evicts the newest entry, or a foreign key, or leaves the store over the limit
 *    after a write, must fail T2, T3 or T1
 *
 * Run: node test/unsent-store-cap.test.mjs  (from the middots tree)
 */
import assert from 'node:assert/strict';
import { keepUnsent, resetRemoves, UNSENT_PREFIX } from '../src/unsent-keep.js';

const LIMIT = 0; /* TODO(implementation): the count constant it chose, named in the module */
const AGE_MS = 0; /* TODO(implementation): the age constant it chose, named in the module */
function memoryStorage(initial = {}) {
  const m = new Map(Object.entries(initial));
  return {
    get length() { return m.size; },
    key(i) { return Array.from(m.keys())[i] ?? null; },
    getItem(k) { return m.has(k) ? m.get(k) : null; },
    setItem(k, v) { m.set(k, v); },
    removeItem(k) { m.delete(k); },
    _map: m,
  };
}
const cases = {
  'T1 exactly at the limit, no eviction': async () => { assert.fail('not implemented'); },
  'T2 one past the limit, oldest goes, new stays': async () => { assert.fail('not implemented'); },
  'T3 a foreign key is never evicted': async () => { assert.fail('not implemented'); },
  'T4 an entry past the age bound goes even under the limit': async () => { assert.fail('not implemented'); },
  'T5 resetRemoves keeps unsent keys under an automatic reset': async () => { assert.fail('not implemented'); },
  'T6 negative control: newest, foreign or over-limit eviction fails': async () => { assert.fail('not implemented'); },
};
for (const [name, fn] of Object.entries(cases)) {
  try { await fn(); console.log('PASS ' + name); }
  catch (e) { console.log('FAIL ' + name + ' :: ' + e.message); process.exitCode = 1; }
}
