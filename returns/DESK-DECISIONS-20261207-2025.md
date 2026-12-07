# Desk decisions, G1028 and H-0834..H-0838, 2026-12-07 ~20:25 (decision only; goreda integrates)
Mirror: returns/1ns-37..41 rebuilt from the full-text page https://files.instinct.com/bjnldu0ootpn-queue-1ns-returns-1ns-37-to (each file sha256 equals the page value); returns/in2-41..45 from the data bundles (bundle sha256 equals the entry, all SHA256SUMS lines verify, secret scan clean). The desk ran run_ci_tests.py and run_fixtures.py of in2-44 on the in2-36 fixtures (ALL PASS, 31 PASS lines, same as the lab log), and checked the 18 in2-43 product hashes against its FILE-LIST.md and the three in2-42 files against in2-43 (cmp). The desk ran no Swift.

| Row | Decision | Notes |
| --- | --- | --- |
| 1ns-37 | INTEGRATE | 77 of 77 sums, 0 failures. Stale line 5 comment confirmed. |
| 1ns-38 | INTEGRATE | 6 hunks; defaults equal earlier behaviour by the lab's reading. |
| 1ns-39 | INTEGRATE | Three names in in2-40's list were stale; in2-43 fixes them. |
| 1ns-40 | INTEGRATE as status table | Its integrated-sha count predates the REACH sha commit 8a7b3c7a. |
| 1ns-41 | INTEGRATE | Five findings covered; three partial coverage notes. |
| in2-41 | INTEGRATE | Two judgment calls are goreda's: brightness 0 for back-facing triangles, table-order fallback. |
| in2-42 | INTEGRATE as evidence | Composition of in2-34, in2-38, in2-39/wire. |
| in2-43 | INTEGRATE as the product set | Replaces in2-40's list. Stale comment line 5 in the seek machine remains (row in2-49). |
| in2-44 | INTEGRATE | Option default off; CI wrapper does not pass it. |
| in2-45 | INTEGRATE as a table | 24 defaults for goreda to read; the desk chooses none. |

Integration order for the in2 files (replaces the 1815 list): in2-34, in2-23, in2-31, in2-21, in2-38, in2-39/wire (step), in2-25, in2-22, in2-30, in2-26, in2-27, in2-37, in2-39/seek, in2-41, in2-18, in2-19, in2-20, in2-45, then the CI files: in2-44 replaces in2-36's layer_check.py, ci/layer_check.py and run_fixtures.py (layer-check.sh and run_ci_tests.py are the same in both). Newest file per name, as in2-43's FILE-LIST says. in2-41 and in2-45 are not yet built together with the other 18 (row in2-48).

Queues refilled: 1ns-42..46 and in2-46..50. A1 rows: in2-46 (WL-8), in2-47 (WL-34), 1ns-44 (WL-8, WL-34), 1ns-46 (WL-15); 1ns-22 stays blocked on WL-14. 1ns-34 stays closed. in2-2 MSL stays held.
