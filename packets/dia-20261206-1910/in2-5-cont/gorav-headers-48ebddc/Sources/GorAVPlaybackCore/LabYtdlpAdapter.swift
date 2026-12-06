// Lab yt-dlp adapter logic (G0745 / 195b-B6, lab: 1nstinct), additive consumer
// seam: line-faithful Swift port of kits/b6-ytdlp/ytdlp_adapter.py pure logic:
// secret redaction, cap invariant, argv construction, format resolution with
// per-URL header scoping, stderr classification. The Python carrier with its
// 16-test suite (incl. process timeout/cancel/kill behavior via fake_ytdlp)
// stays vendored in kits/b6-ytdlp as the executable witness. Process spawning
// itself is NOT ported: the seam ends at argv + Resolved; execution is the
// platform integrator's boundary (the lab marked the ABI PROPOSED).
// Python<->Swift parity harness in kit: scenario-driven digest diff.
// Mac/Metal NOT_TESTED.

import Foundation

