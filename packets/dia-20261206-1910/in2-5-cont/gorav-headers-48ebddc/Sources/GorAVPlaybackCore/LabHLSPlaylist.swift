// Lab HLS playlist model (G0744 / 195b-B5, lab: 1nstinct), additive consumer
// seam: line-faithful Swift port of kits/b5-hlsplay/hlslive.py (master/media
// playlist parsing, variant choice with the pinned POLICY, live edge, session
// state: window/gap/discontinuity/reconnect/seek). The Python carrier with its
// 22-test unittest suite stays vendored in kits/b5-hlsplay as the executable
// witness. The avformat transport driver is NOT part of this seam: it stays in
// the lab lane (see RET-W0284-avformat-einval); this model consumes playlist
// TEXT only, exactly like the Python module.
// Python<->Swift parity harness in kit: scenario-driven digest diff.
// Mac/Metal NOT_TESTED (pure value-type model, no Metal involvement).

import Foundation

