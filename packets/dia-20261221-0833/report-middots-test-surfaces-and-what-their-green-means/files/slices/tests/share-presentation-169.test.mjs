import assert from 'node:assert/strict';
const sh = await import('../20261210-mailing-middots-r1/share.js');

// 169 taxonomy: shared + tablet cross the sealed folder copy; every field bounded by cleanLane.
const full = sh.cleanPresentation({ v: 1, piece: { shared: { textFace: 'spectral', faceAxes: { spectral: { wght: 400 } } }, desktop: { fontSizePt: 21 }, mobile: { fontSizePt: 14 }, tablet: { fontSizePt: 16, layout: 'indent-after-first' } } });
assert.equal(full.piece.shared.textFace, 'spectral');
assert.equal(full.piece.tablet.fontSizePt, 16);
assert.equal(full.piece.desktop.fontSizePt, 21);
assert.equal(full.piece.mobile.fontSizePt, 14);
// pre-169 links (desktop/mobile only) still open
const oldLink = sh.cleanPresentation({ v: 1, piece: { desktop: { fontSizePt: 21 }, mobile: { fontSizePt: 14 } } });
assert.equal(oldLink.piece.desktop.fontSizePt, 21);
// unknown keys still rejected wholesale
assert.equal(sh.cleanPresentation({ v: 1, piece: { desktop: { fontSizePt: 21 }, evil: {} } }), undefined);
// out-of-bounds values still rejected
assert.equal(sh.cleanPresentation({ v: 1, piece: { tablet: { fontSizePt: 400 } } }), undefined);
assert.equal(sh.cleanPresentation({ v: 1, piece: { shared: { textFace: 'NOT A SLUG' } } }), undefined);
console.log('share-presentation-169: all assertions PASS');

