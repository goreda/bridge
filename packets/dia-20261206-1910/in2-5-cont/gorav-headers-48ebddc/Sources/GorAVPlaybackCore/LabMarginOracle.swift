// Lab margin oracle (G0733 / 195a-N02, lab: 1nstinct), additive consumer
// seam: line-faithful Swift port of kits/n2-margin/oracle.py v1.1.0 - CPU
// BT.2124-0 PQ dE-ITP + BT.2020 code-luma PSNR margin oracle over .rgbf
// frames. Corrected v1.1.0 semantics only: Ct half-weight (T = 0.5*CT) and
// LMS S row (99R + 309G + 3688B)/4096; the preserved v1.0.0 wrong-spec copy
// stays vendored in the kit as evidence, not ported. BT.709 rejected,
// fixed BT.2020 transform. Python<->Swift parity harness in kit: 9
// conformance compare cases + 20 analytic selftest vectors byte-identical.
// Thresholds (mean <= 1.0, p99 <= 3.0, PSNR >= 40 dB) are packet criteria,
// not product acceptance. Mac/Metal NOT_TESTED.

import Foundation

