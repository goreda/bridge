import assert from 'node:assert/strict';
import { cleanUiPresetsV2, getUiPresetDoc, withUiPresetDoc } from '../20261101-repair-r1/ui-presets-devices.js';

// v1 seeds BOTH device lanes identically, then they are independent
const v1 = { version: 1, owner: { indexHidden: true, folds: { shelf: false, bad: 'x' } }, admin: { indexHidden: false, folds: {} }, instinctViewer: { indexHidden: false, folds: {} } };
const m = cleanUiPresetsV2(v1);
assert.equal(m.version, 2);
assert.deepEqual(m.owner.desktop, { indexHidden: true, folds: { shelf: false } }, 'desktop seeded from v1 (non-boolean folds dropped)');
assert.deepEqual(m.owner.mobile, m.owner.desktop, 'mobile seeded identically');
const edited = withUiPresetDoc(m, 'owner', 'mobile', { indexHidden: false, folds: { shelf: true } });
assert.equal(edited.owner.mobile.folds.shelf, true, 'mobile edit lands');
assert.equal(edited.owner.desktop.folds.shelf, false, 'desktop lane untouched');
assert.equal(m.owner.mobile.folds.shelf, false, 'input not mutated');

// v2 passes through cleanly; garbage lanes and shapes become defaults
const again = cleanUiPresetsV2(edited);
assert.equal(again.owner.mobile.folds.shelf, true, 'v2 -> v2 stable');
assert.deepEqual(cleanUiPresetsV2(null).owner.desktop, { indexHidden: false, folds: {} });
assert.deepEqual(cleanUiPresetsV2('junk').admin.mobile, { indexHidden: false, folds: {} });
assert.deepEqual(cleanUiPresetsV2({ owner: { desktop: 'junk' } }).owner.desktop, { indexHidden: false, folds: {} });

// accessor guards
assert.equal(getUiPresetDoc(null, 'admin', 'mobile').indexHidden, false);
assert.equal(getUiPresetDoc(v1, 'nope', 'mobile').indexHidden, true, 'unknown lane falls back to owner (seeded v1 value)');
assert.equal(getUiPresetDoc(v1, 'owner', 'watch').indexHidden, true, 'unknown device falls back to desktop (seeded v1 value)');

// prototype pollution keys never survive
const dirty = { owner: { folds: { '__proto__': true, 'constructor': true, ok: true } } };
assert.deepEqual(cleanUiPresetsV2(dirty).owner.desktop.folds, { ok: true });
console.log('ui-presets-devices: v1->v2 seed-both-lanes migration, lane independence, guards, pollution rejection PASS');

