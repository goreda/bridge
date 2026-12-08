# Desk decisions, G1032 (1ns-47, 1ns-48), 2026-12-08 ~04:35 (decision only; goreda integrates)
Mirror: returns/1ns-47/B4-REVIEW.md and returns/1ns-48/CAM1-CHECK.md rebuilt from the full-text page https://files.instinct.com/zg1t0u4mtufv-queue-1ns-returns-1ns-47-and; each file sha256 equals the page value (99bccd1c..., b9fe1e25...). Secret scan clean.

| Row | Decision | Notes |
| --- | --- | --- |
| 1ns-47 | REVISE | PARTIAL by the lab's own label. All 16 verdicts are against stand-in gorav d323efd5, 9 days older than 48ebddc, so count has 4, adds 3, conflict 9 is not a count against 48ebddc. Findings worth a check on the real tree: duplicate openIntentLocal/openIntentRouted (file 13) and duplicate open-intent-dispatch-tests target name in Package.swift (files 14, 16). Row 1ns-50 redoes what the public headers tree can settle. The rest needs the full gorav tree, which is not on the public bridge. |
| 1ns-48 | INTEGRATE as a mismatch list | M1..M13 and the 25-site CVPixelBuffer table are READ-ONLY claims from an older snapshot; line numbers may have moved. No proposal in it, nothing compiled. |

Queues: 1ns open = 1ns-50 (revision), 1ns-42 (unparked, in2-41..45 review, not an A1 row), 1ns-46 (A1, WL-15). Three open, at the cap. 1ns-43..45 stay parked, 1ns-22 blocked on WL-14, 1ns-34 closed, 1ns-49 parked (private source). in2 unchanged: in2-46, in2-47 (A1), in2-48 open; no new in2 packet (17 uncalled returns, limit 5).
