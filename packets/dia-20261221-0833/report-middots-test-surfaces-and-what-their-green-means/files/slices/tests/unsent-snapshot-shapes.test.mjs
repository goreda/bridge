import assert from 'node:assert/strict';
import { unsentPresetSnapshot } from '../20261101-repair-r1/state-scope.js';

const presets = { uiPresets: { version: 1, owner: { indexHidden: false, folds: {} } }, layoutProfiles: { owner: { desktop: { fontSizePt: 23 }, mobile: {} } }, settings: { fontSizePt: 23 } };

// new shape: scoped envelope (v/scope/state)
const env = JSON.stringify({ v: 1, scope: 'abc', state: { kind: 'dreamwake-drafts', version: 4, ...presets, pieces: [{ id: 'x' }] } });
const a = unsentPresetSnapshot(env, null, 1000);
assert.equal(a.layoutProfiles.owner.desktop.fontSizePt, 23, 'enveloped copy keeps presets');
assert.equal(a.uiPresets.version, 1);
assert.equal(a.pieces, undefined, 'pieces never enter the preset keep');
assert.equal(a.scope, undefined, 'scope never enters the keep');

// old shape: legacy raw dreamwake payload (pre-envelope device copy under a joined session)
const legacy = JSON.stringify({ kind: 'dreamwake-drafts', version: 4, ...presets, pieces: [{ id: 'x' }] });
const b = unsentPresetSnapshot(legacy, { desktop: { textPt: 21 } }, 1000);
assert.equal(b.layoutProfiles.owner.desktop.fontSizePt, 23, 'LEGACY raw payload keeps presets (the reported gap)');
assert.equal(b.settings.fontSizePt, 23);
assert.equal(b.adminProfiles.desktop.textPt, 21, 'live adminProfiles arg wins');
assert.equal(b.pieces, undefined);

// adminProfiles fall back to the stored copy when no live value is supplied
const c = unsentPresetSnapshot(JSON.stringify({ kind: 'dreamwake-drafts', version: 4, adminProfiles: { mobile: { hz: 1 } } }), null, 1000);
assert.equal(c.adminProfiles.mobile.hz, 1, 'stored adminProfiles used when no live arg');

// non-payload input stays inert and never throws
for (const raw of [null, '', 'not json', '{"v":1,"scope":null}', '[]', '42']) {
    const s = unsentPresetSnapshot(raw, null, 1000);
    assert.equal(s.v, 1); assert.equal(s.at, 1000); assert.equal(s.adminProfiles, null);
    assert.deepEqual(Object.keys(s).sort(), ['adminProfiles', 'at', 'v'], `inert input contributes nothing: ${raw}`);
}
console.log('unsent-snapshot-shapes: enveloped + legacy + inert shapes PASS');

