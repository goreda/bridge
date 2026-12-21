import assert from 'node:assert/strict';
import { listUnsent, readUnsent, dropUnsent } from '../20261101-repair-r1/unsent-restore.js';
import { keepUnsent } from '../20261101-repair-r1/unsent-keep.js';

const memStorage = () => { const m = new Map(); return { get length() { return m.size; }, key: (i) => [...m.keys()][i] ?? null, getItem: (k) => (m.has(k) ? m.get(k) : null), setItem: (k, v) => void m.set(k, String(v)), removeItem: (k) => void m.delete(k) }; };

const s = memStorage();
assert.deepEqual(listUnsent(s), [], 'empty storage lists nothing');
assert.equal(readUnsent(s, 'middots-unsent-401-0').ok, false, 'missing keep reads fail');
assert.equal(dropUnsent(s, 'middots-unsent-401-0').ok, true, 'dropping an absent keep is idempotent');
assert.equal(readUnsent(s, 'middots-state').ok, false, 'non-keep keys are refused');
assert.equal(dropUnsent(s, 'middots-state').ok, false, 'non-keep keys are never removed');

const snap = { v: 1, at: 1700000000000, adminProfiles: null, uiPresets: { version: 1 }, layoutProfiles: { owner: { desktop: { fontSizePt: 23 }, mobile: { fontSizePt: 23 } } } };
const kept = keepUnsent(s, snap);
assert.equal(kept.ok, true);
const listed = listUnsent(s);
assert.equal(listed.length, 1); assert.equal(listed[0].ok, true);
assert.deepEqual(listed[0].docs.sort(), ['layoutProfiles', 'uiPresets']);
const read = readUnsent(s, kept.key);
assert.equal(read.ok, true); assert.equal(read.snap.layoutProfiles.owner.desktop.fontSizePt, 23);

// ordering: older keeps list first
const older = keepUnsent(s, { ...snap, at: 1600000000000, uiPresets: { version: 1, owner: { indexHidden: true } } });
assert.equal(older.ok, true);
assert.equal(listUnsent(s)[0].at, 1600000000000);

// corrupt entries are listed, not lost
s.setItem('middots-unsent-401-9', '{not json');
assert.equal(listUnsent(s).some((x) => x.key === 'middots-unsent-401-9' && x.ok === false), true);
// empty-but-valid keeps read as empty
s.setItem('middots-unsent-401-8', JSON.stringify({ v: 1, at: 1, adminProfiles: null }));
assert.equal(readUnsent(s, 'middots-unsent-401-8').reason, 'empty');

// drop only after apply+push (caller discipline); drop removes exactly the one key
assert.equal(dropUnsent(s, kept.key).ok, true);
assert.equal(readUnsent(s, kept.key).ok, false);
assert.equal(readUnsent(s, older.key).ok, true, 'other keeps are untouched');
assert.equal(s.getItem('middots-unsent-401-9'), '{not json', 'corrupt keep preserved until owner decision');

console.log('unsent-restore: custody list/read/drop PASS (keep round-trip, ordering, corrupt-preserving, scoped drop)');

