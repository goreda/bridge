import assert from 'node:assert/strict';
const lp = await import('../20261210-mailing-middots-r1/layout-profile.js');
const sm = await import('../20261210-mailing-middots-r1/state-merge.js');

// taxonomy lists
assert.deepEqual(lp.sharedFields, ['background', 'palettePages', 'inverted', 'platen', 'focusDim', 'textFace', 'titleFace', 'faceAxes']);
assert.deepEqual(lp.envFields, ['fontSizePt', 'indexSizePt', 'textWidthEm', 'lineHeight', 'horizon']);
assert.deepEqual(lp.LANES, ['desktop', 'mobile', 'tablet']);

// 169d lift: field in exactly one lane -> shared
let p = lp.migrateLayouts({ owner: { desktop: { textFace: 'a' }, mobile: {} } }, {}, {});
assert.equal(p.owner.shared.textFace, 'a');
// equal in all lanes -> shared
p = lp.migrateLayouts({ owner: { desktop: { background: 'x' }, mobile: { background: 'x' } } }, {}, {});
assert.equal(p.owner.shared.background, 'x');
// disagree -> stays lane-level, no shared
p = lp.migrateLayouts({ owner: { desktop: { textFace: 'a' }, mobile: { textFace: 'b' } } }, {}, {});
assert.equal(p.owner.shared.textFace, undefined);
assert.equal(p.owner.desktop.textFace, 'a');
assert.equal(p.owner.mobile.textFace, 'b');
// tablet: not seeded by migrate; stored tablet read as-is
p = lp.migrateLayouts({ owner: { desktop: { fontSizePt: 20 } } }, {}, {});
assert.equal(p.owner.tablet, undefined);
p = lp.migrateLayouts({ owner: { desktop: {}, tablet: { fontSizePt: 17 } } }, {}, {});
assert.equal(p.owner.tablet.fontSizePt, 17);

// piece routing: shared fields -> piece.shared, env -> lane
let v = lp.withPieceLayoutField({}, 'p1', 'mobile', 'textFace', 'garamond');
assert.equal(v.p1.shared.textFace, 'garamond');
assert.equal(v.p1.mobile, undefined);
v = lp.withPieceLayoutField(v, 'p1', 'mobile', 'fontSizePt', 16);
assert.equal(v.p1.mobile.fontSizePt, 16);
v = lp.withoutPieceLayoutField(v, 'p1', 'mobile', 'textFace');
assert.equal(v.p1.shared, undefined);
assert.equal(v.p1.mobile.fontSizePt, 16);

// effective layering: shared account -> lane (legacy override wins) -> piece.shared -> piece lane
const prof = { owner: { shared: { textFace: 'base', background: 'bg' }, mobile: { fontSizePt: 15, textFace: 'lanelegacy' } } };
const eff = lp.effectivePieceLayout({ p1: { shared: { textFace: 'piece' }, mobile: { fontSizePt: 14 } } }, prof, 'p1', 'mobile', { fontSizePt: 19 });
assert.equal(eff.textFace, 'piece');
assert.equal(eff.fontSizePt, 14);
assert.equal(eff.background, 'bg');
const eff2 = lp.effectivePieceLayout({}, prof, 'nope', 'mobile', {});
assert.equal(eff2.textFace, 'lanelegacy'); // pre-169 lane override renders as today

// merge: absent lane never pruned, per-field pick, no-base remote wins
const m = sm.mergeStates(
  { layoutProfiles: { owner: { shared: { textFace: 'a' }, desktop: { fontSizePt: 20 } } }, pieceLayouts: { p1: { mobile: { fontSizePt: 14 } } }, pieces: [] },
  { layoutProfiles: { owner: { desktop: { fontSizePt: 21 } } }, pieceLayouts: {}, pieces: [] },
  { layoutProfiles: { owner: { shared: { textFace: 'a' }, desktop: { fontSizePt: 20 }, tablet: { fontSizePt: 17 } } }, pieceLayouts: { p1: { mobile: { fontSizePt: 14 }, shared: { textFace: 'g' } } }, pieces: [] });
assert.equal(m.state.layoutProfiles.owner.tablet.fontSizePt, 17); // remote-only lane kept
assert.equal(m.state.layoutProfiles.owner.desktop.fontSizePt, 21); // local change merged
assert.equal(m.state.layoutProfiles.owner.shared.textFace, 'a'); // absent local shared kept
assert.equal(m.state.pieceLayouts.p1.shared.textFace, 'g'); // piece shared kept
assert.equal(m.state.pieceLayouts.p1.mobile.fontSizePt, 14);

// 169b read-side field-level tablet inheritance (parent ruling 04:39): tablet renders the
// desktop piece lane per-field until its own pick; mobile never inherits; no stored writes.
const inh = { p1: { desktop: { fontSizePt: 21, textWidthEm: 30, textFace: 'laneface' }, tablet: { fontSizePt: 16 } } };
const effT = lp.effectivePieceLayout(inh, null, 'p1', 'tablet', {});
assert.equal(effT.fontSizePt, 16, 'tablet own field wins');
assert.equal(effT.textWidthEm, 30, 'unset tablet field inherits desktop');
assert.equal(effT.textFace, 'laneface', 'pre-169 face in the desktop lane renders on tablet');
const effM = lp.effectivePieceLayout(inh, null, 'p1', 'mobile', {});
assert.equal(effM.fontSizePt, undefined, 'mobile never inherits the desktop piece lane');
assert.equal(effM.textWidthEm, undefined, 'mobile never inherits any desktop piece field');
assert.deepEqual(lp.inheritedPieceLane(inh.p1, 'tablet'), { fontSizePt: 21, textWidthEm: 30, textFace: 'laneface' });
assert.equal(lp.inheritedPieceLane(inh.p1, 'mobile'), undefined);
assert.equal(lp.inheritedPieceLane(inh.p1, 'desktop'), undefined);
// first tablet pick writes one field only; the other inherited fields survive (no whole-lane reset)
const afterPick = lp.withPieceLayoutField(inh, 'p1', 'tablet', 'lineHeight', 1.6);
assert.deepEqual(afterPick.p1.tablet, { fontSizePt: 16, lineHeight: 1.6 });
assert.deepEqual(afterPick.p1.desktop, inh.p1.desktop, 'desktop lane bytes untouched');
const effAfter = lp.effectivePieceLayout(afterPick, null, 'p1', 'tablet', {});
assert.equal(effAfter.textWidthEm, 30, 'inheritance survives the first tablet pick');
assert.equal(effAfter.lineHeight, 1.6);
// clearing the tablet field re-reveals the desktop value, not the profile default
const cleared = lp.withoutPieceLayoutField(afterPick, 'p1', 'tablet', 'fontSizePt');
assert.equal(lp.effectivePieceLayout(cleared, null, 'p1', 'tablet', {}).fontSizePt, 21, 'clear re-inherits desktop');
// read-side only: no stored bytes moved - the tablet lane holds exactly what was picked
assert.equal(cleared.p1.tablet.fontSizePt, undefined);
assert.equal(cleared.p1.desktop.fontSizePt, 21);

// 169d reviewer defect: a shared pick must clear that field from every piece lane in the SAME
// update, or a legacy lane override keeps winning over the pick (shared < lane read order).
let leg = { p1: { desktop: { textFace: 'a', fontSizePt: 21 }, mobile: { textFace: 'a' } } };
let picked = lp.withPieceLayoutField(leg, 'p1', 'desktop', 'textFace', 'b');
assert.equal(picked.p1.shared.textFace, 'b');
assert.equal(picked.p1.desktop.textFace, undefined, 'lane leftover would override the pick');
assert.equal(picked.p1.mobile, undefined, 'a lane emptied by the clear drops');
assert.equal(picked.p1.desktop.fontSizePt, 21, 'other fields in the lane untouched');
for (const lane of ['desktop', 'mobile', 'tablet']) assert.equal(lp.effectivePieceLayout(picked, null, 'p1', lane, {}).textFace, 'b', 'picked B must win on ' + lane);
// clearing the shared pick reverts the piece fully
let reverted = lp.withoutPieceLayoutField(picked, 'p1', 'desktop', 'textFace');
assert.equal(reverted.p1.shared, undefined);
assert.equal(reverted.p1.desktop.textFace, undefined);
assert.equal(reverted.p1.desktop.fontSizePt, 21, 'env fields survive a shared clear');
// env picks still write only their own lane (no regression of 169c routing)
let envPick = lp.withPieceLayoutField(leg, 'p1', 'tablet', 'fontSizePt', 16);
assert.equal(envPick.p1.tablet.fontSizePt, 16);
assert.equal(envPick.p1.desktop.fontSizePt, 21);
assert.equal(envPick.p1.shared, undefined);

console.log('layout-profile-169: all assertions PASS');

