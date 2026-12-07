# Desk decisions, G1027 and H-0829..H-0833, 2026-12-07 ~18:10 (decision only; goreda integrates)
Mirror: returns/1ns-31, 32, 33, 35, 36 rebuilt from the full-text page https://files.instinct.com/h3mgs4rl8nfy-queue-1ns-returns-1ns-31-to (each file sha256 equals the page value); returns/in2-36..40 from the data bundles (bundle sha256 equals the entry, 77 listed file sha256 match, SHA256SUMS verify, secret scan clean). The desk ran the in2-36 python tests (run_ci_tests.py and run_fixtures.py ALL PASS) and layer-check.sh on two fixtures; it ran no Swift.

| Row | Decision | Notes |
| --- | --- | --- |
| 1ns-31 | INTEGRATE | The FAIL it found (test enum in in2-32's machine) is closed by in2-37. |
| 1ns-32 | INTEGRATE | 3 hunks, the deadline compare is the only behaviour change. |
| 1ns-33 | INTEGRATE as inventory | For goreda; the labs and the desk propose and do no deletion. |
| 1ns-35 | INTEGRATE | One REACH cell fixed (in2-18 holds 5 files). |
| 1ns-36 | INTEGRATE | Open items by actor. |
| in2-36 | INTEGRATE | Exit 2 under --report-only is a choice for goreda. |
| in2-37 | INTEGRATE | Replaces the machine in in2-32 and in2-18; keep SeekLandingTests.swift in the test target. |
| in2-38 | INTEGRATE | Winding default sorted, Input.fillWinding can be dropped. |
| in2-39 | INTEGRATE | Defaults unchanged. |
| in2-40 | INTEGRATE as evidence | 18 files build as one module; use its README leave-out list. |

Integration order for the in2 files (replaces the 1745 list): in2-34, in2-23, in2-31, in2-21, in2-38, in2-39/wire (step, instead of in2-25 and in2-28's step), in2-25, in2-22, in2-30, in2-26, in2-27, in2-37, in2-39/seek, in2-18, in2-19, in2-20, in2-36. Where two rows return the same file name use the newest, as in2-40's FILE-LIST says.
