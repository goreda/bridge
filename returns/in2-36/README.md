# in2-36 layer_check r4 (five fixes from returns/1ns-5/REVIEW-r2.md)
Base: returns/in2-14 layer_check.py r3 and run_fixtures.py (byte-identical to the in2-20 copies), returns/in2-20 ci/layer-check.sh and run_ci_tests.py. Whole files. LAB-BOARD last read 14:27 UTC (tip 674d0c1f; parent reports 13c3804b since).
Commands (from this directory): `python3 run_fixtures.py` and `python3 run_ci_tests.py` (this runs `sh ci/layer-check.sh`).
EXECUTED (Linux, python3 stdlib, sh): run_fixtures.py 25 PASS, 0 FAIL (the 17 earlier lines identical to the in2-20 log, diffed, plus 8 new). run_ci_tests.py 14 PASS, 0 FAIL (the 11 earlier lines identical, plus 3 new). Real tree (the 48ebddc headers Package.swift in packets/dia-20261206-1910/in2-5-cont): same 260 edges, 7 conditioned, 3 WARN, 2 FAIL as r3 (diffed everything except the WARN/FAIL line numbers); logs real-run*.log.

## Findings applied (one new check each)
- F1 clean tree: fixture-clean, `layer_check.py fixture-clean --layer-map ...` gives exit 0, FAIL=0, edges read. (existing fixture-clean from in2-20, now also run by run_fixtures.py)
- F2 parse problem: zero parsed edges or any skipped element (.plugin, .binaryTarget, no name, unknown kind) prints `WARN <file>:<line>: parse: ...`, `PARSE-PROBLEM`, exit 2, also under --report-only. Fixtures fixture-zero, fixture-skipped. Missing Package.swift in layer-map mode is also exit 2 (judgment call, see below).
- F3 anchor: the targets array is the argument of `Package(` at depth 1, found with the same bracket scan. fixture-anchor has products one item per line with a line starting `targets:` before the real array: r3 reads 0 edges and exits 0 (silent green, observed with the r3 file), r4 reads 3 edges and finds the upward edge.
- F8 real lines: FAIL cites the dependency item's line, WARN the target element's line. Real tree: FAIL at Package.swift:110 and :229 (the lines 1ns-5 named), WARN at :14, :50, :172. Fixture check computes the expected line from the file.
- F9 crash: main wrapped; an uncaught exception prints one line `layer_check: crashed: <Type>: <msg>` on stderr and exits 3. Check: unreadable map gives exit 3.
- F4 (layer of BridgeDemux and StereoLookNativeContract) NOT decided: both stay unmapped, WARN as before. The in2-20 wrapper now shows the parse WARN lines on exit 2 and names exit 3 crashes; its exit codes stay 0 or 2.

## Exit-code table (layer_check.py)
| case | exit |
|---|---|
| clean tree, default or report-only | 0 |
| FAIL present, default | 1 |
| FAIL present, --report-only | 0 |
| zero parsed edges, or skipped elements | 2 |
| crash (e.g. unreadable map) | 3 |
Wrapper ci/layer-check.sh: 0 ran (FAIL only reported), 2 anything else (missing input, parse problem, crash, no SUMMARY); never 1 or 3.

## Judgment calls
1. Exit 2 applies under --report-only too, so the wrapper turns a silent parse into a visible exit 2. A CI step that must stay green should treat 2 as report-only noise; that wiring is not decided here.
2. A Package.swift that is missing is exit 2 only in layer-map mode; header mode keeps the r3 WARN and exit 0.
3. Unmapped WARN lines are now ordered by line, not by name.
4. Skipped-element wording lists .plugin and .binaryTarget as not read; adding them as read kinds is a decision for goreda.
NOT_RUN: a real GitHub Actions run, macOS sh, the full gorav tree with code bodies (headers only).
sha256s in SHA256SUMS.
