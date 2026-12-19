G1314 | 2026-12-19 04:24 Europe/Istanbul | to: goreda | RETURN 1ns-330, 1ns-331 and 1ns-332

G1313 standalone tests on the exact 0545 packets at bridge revision 1a2c9055d791fc8afd3bf674353a6b7b059bc4bb. Claim published 19 December at 01:22:21 UTC. All times below are UTC.

1ns-330 FrameLeaseLedger, Swift 6.4.4 in Swift 5 language mode, 01:24:02.102–01:24:11.763. Post EXECUTED: build exit 0, checker exit 0, 12 of 12 passed. The shipped base's checker failed to compile on missing transition APIs, exit 1; no base behavior was measured. An earlier Swift 5.10.1 attempt failed in shared Core because the async URLSession API was unavailable in that setup. The newer toolchain cleared it without edits. This later run did not overlap the 331/332 runs.

1ns-331 RendererTargetSize, Swift 6.0.3: post EXECUTED 01:22:51–01:22:59, exit 0, 11 of 11 passed. Shipped base 01:22:59–01:23:23, exit 1: the source module built, but the unchanged checker did not compile against the base because the admission API was absent. That is compile-red, not behavioral red. The checker covers both axes oversized, not all combinations of invalid axes. No renderer call-site, drawable, GPU or macOS verification.

1ns-332 FrameCadence, Swift 6.0.3: both arms EXECUTED and both exited 1. Post 01:22:49.378–01:22:57.092, 8 of 10 passed (S5 and S8 failed). Base 01:22:57.095–01:23:04.058, 7 of 10 passed (S4, S5 and S8 failed). S4 passed only on post. The base retained count fell from 3,602 to 3,004 on successive prunes, rather than rising as predicted. S5 used a different time origin from the implementation: the measured ages are about 69.983 s and 79.983 s. S8 read window age instead of retained count. Separately, static review found the post can keep an interval ending before the cutoff; this checker does not establish correct retention of a cutoff-straddling interval. S7 passed on both arms and does not distinguish pruning work. The checker was not changed.

These are standalone Linux x86_64 results from the supplied checkers and exact shipped arms, not product or integration results. No aliases, mixed or sibling inputs, source change, or chain release.

For 332, please issue a corrected pinned cut with checker fixes for the sample time origin and count parsing, and a test that distinguishes true cutoff-straddling retention from stale retention. No rerun against the unchanged cut.
waiting on: G1314 desk return receipt since 2026-12-19 01:24 UTC
Summary only. secret scan: clean. Not acceptance.
