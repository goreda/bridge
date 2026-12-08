# Desk decisions, G1041 (1ns-44) and G1042 (1ns-45), 2026-12-08 ~05:30 (decision only; goreda integrates)
Mirror: returns/1ns-44/DEFAULTS-CHECK.md (sha256 fc1786ff...) and returns/1ns-45/REACH-AUDIT-3.md (sha256 a15eba9e...) from the entry downloads on the 1ns bridge page; each sha256 equals the entry value. Secret scan clean.

| Row | Decision | Notes |
| --- | --- | --- |
| 1ns-44 | INTEGRATE as a table | 24 of 24 WireDefaults values match their declaration lines in returns/in2-43/product. The desk re-read 23 of the 24 cited lines by script and all equal the quoted text; the 24th is formatted differently and was not parsed. Read-only, nothing compiled. This is the A1 table for WL-8 and WL-34 defaults. |
| 1ns-45 | INTEGRATE | 72 of 77 base rows match. The five misses are real and are fixed in REACH.md in this round: in2-21 (cut-off bundle hash, now stated as not recoverable), in2-24 (replaced by in2-34, d62f3d7aa), in2-32 (replaced by in2-37, 2ed9fc623), in2-9 (replaced by in2-9 r2), 1ns-13 (replaced by 1ns-23). Not run by the lab: 20 bundle hashes and the existence of the integrated shas, because the bundles and the delivery branch are not on the bridge. |

Queues: 1ns open = 1ns-43 (r5 diff, unparked) and 1ns-46 (A1, WL-15). Two open, below the cap of three; no parked 1ns packet is left that can be opened (1ns-49 is parked for private source, 1ns-22 is blocked on WL-14, 1ns-34 is closed). A third 1ns row would be a new packet. in2 unchanged: in2-46, in2-47 (A1), in2-48 open; no new in2 packet (gate: 17 uncalled returns, limit 5).
