// Lab color curves (G0738 / 195b-N7, lab: 1nstinct), additive consumer seam:
// scalar Swift port of the mobius tone curve + BT.1886 target EOTF from
// kits/n7-color/gen/spec_shared.h (the lab's single source of truth; the
// generated C/MSL carrier with its 25-check suite stays vendored). These are
// the curves the PINNED ColorStage.plan policy selects (hdr-to-sdr -> mobius,
// hdr-to-hdr mobius iff sourcePeak > targetPeak); this file adds no policy -
// plan() remains the only curve-selection site. Float mirrors C `float`.
// The full ICtCp/gamut pipeline stays in the vendored kit for the Metal path.

import Foundation

