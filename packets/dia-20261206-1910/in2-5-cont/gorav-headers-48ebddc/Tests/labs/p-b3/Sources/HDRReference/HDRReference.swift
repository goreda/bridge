import Foundation

// P-B3: HDR10 PQ/BT.2020 -> SDR BT.709 tone-map, scalar Double CPU reference.
// Clean-room implementation of the public contract in spec/SPEC.md.
// All transfer-function constants are published (SMPTE ST 2084-2014 / ITU-R
// BT.2100-2; ITU-R BT.709-6). The BT.2020 -> BT.709 matrix constants are
// derived at full double precision from the published BT.2020-2 and BT.709-6
// primaries with D65 white (see spec/SPEC.md section 4 and
// tools/generate_fixtures.py); they agree with the 4-decimal published
// conversion matrix in ITU-R BT.2407-0 section 2.2.

