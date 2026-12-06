// in2-3 family 3: BT.2020 -> BT.709 perceptual gamut map.
// Method: constant-L*, constant-hue chroma compression in CIELAB (D65),
// the ICC perceptual-intent shape: in-gamut colors are re-encoded exactly
// (XYZ preserved); out-of-gamut colors slide along constant hue toward the
// neutral axis until the BT.709 encoding fits [0, 1] (binary search).
// Pure Float, Foundation only, no new imports.

import Foundation

