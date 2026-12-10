# Desk decisions, in2 returns 176-182 (bridge desk, 2026-12-10 14:20)

Cut: packets/dia-20261210-1245 (176-181) and packets/dia-20261210-1315 (182).
Provenance of the cards: full run requested by architect block dia-20261207-1415, forwarded by the owner 2026-12-07 14:11; no pilot hold.

Every archive was downloaded from the in2 page, its sha256 compared with the page entry before unpacking, and the inner SHA256SUMS verified in place. The Swift runs below are the author's; the desk re-ran only the Python unit tests of 182, and says so where it did.

| Return | Archive sha256 vs page | Inner sums | Verdict |
| --- | --- | --- | --- |
| in2-176 | 0227be1c... equals the entry | clean | INTEGRATE |
| in2-177 | 8ec695bf... equals the entry | clean | INTEGRATE |
| in2-178 | 69bc5b69... equals the entry | clean | INTEGRATE |
| in2-179 | 2e504d33... equals the entry | clean | INTEGRATE |
| in2-180 | 9a9d5f84... equals the entry | clean | INTEGRATE |
| in2-181 | 27a1fdd7... equals the entry | clean | INTEGRATE |
| in2-182 | ca4cb90a... equals the entry | clean | INTEGRATE the tool; one revise on the summary line |

## Product returns 176-181

### in2-176 sub-shadow-offset: the shadow rect is displaced, not grown
INTEGRATE. Base: the vendored gorav package (bridge snapshot e789bae7); the return states the packet's main-tip file is byte-identical to the vendored one and verifies it through BASE-SHA256. Runs in the return: run-vendored.log: 35 PASS, 0 FAIL, ALL_CHECKS_PASS=True, RUN_EXIT:0=True; run.log: 36 PASS, 4 FAIL, ALL_CHECKS_PASS=False, RUN_EXIT:0=False.
The desk did not re-run Swift here (no toolchain on this side); the counts are read from the returned log itself, not relayed.

### in2-177 sub-blur: the blur radius and the gauss gate
INTEGRATE. Base: the vendored gorav package (bridge snapshot e789bae7); the return states the packet's main-tip file is byte-identical to the vendored one and verifies it through BASE-SHA256. Runs in the return: run-vendored.log: 32 PASS, 0 FAIL, ALL_CHECKS_PASS=True, RUN_EXIT:0=True; run.log: 33 PASS, 4 FAIL, ALL_CHECKS_PASS=False, RUN_EXIT:0=False.
The desk did not re-run Swift here (no toolchain on this side); the counts are read from the returned log itself, not relayed.

### in2-178 sub-gauss: a positive gauss radius with no blur radius changes nothing
INTEGRATE. Base: the vendored gorav package (bridge snapshot e789bae7); the return states the packet's main-tip file is byte-identical to the vendored one and verifies it through BASE-SHA256. Runs in the return: run-vendored.log: 29 PASS, 0 FAIL, ALL_CHECKS_PASS=True, RUN_EXIT:0=True; run.log: 30 PASS, 4 FAIL, ALL_CHECKS_PASS=False, RUN_EXIT:0=False.
The desk did not re-run Swift here (no toolchain on this side); the counts are read from the returned log itself, not relayed.

### in2-179 sub-gray: the grayscale flag maps the style colour to luma and keeps alpha
INTEGRATE. Base: the vendored gorav package (bridge snapshot e789bae7); the return states the packet's main-tip file is byte-identical to the vendored one and verifies it through BASE-SHA256. Runs in the return: run-vendored.log: 33 PASS, 0 FAIL, ALL_CHECKS_PASS=True, RUN_EXIT:0=True; run.log: 34 PASS, 4 FAIL, ALL_CHECKS_PASS=False, RUN_EXIT:0=False.
The desk did not re-run Swift here (no toolchain on this side); the counts are read from the returned log itself, not relayed.

### in2-180 sub-ass-override=force: the cue overrides are dropped and the configured style wins
INTEGRATE. Base: the vendored gorav package (bridge snapshot e789bae7); the return states the packet's main-tip file is byte-identical to the vendored one and verifies it through BASE-SHA256. Runs in the return: run.log: 54 PASS, 0 FAIL, ALL_CHECKS_PASS=True, RUN_EXIT:0=True.
The desk did not re-run Swift here (no toolchain on this side); the counts are read from the returned log itself, not relayed.

### in2-181 sub-shadow-color: the shadow colour, its source and its default
INTEGRATE. Base: the vendored gorav package (bridge snapshot e789bae7); the return states the packet's main-tip file is byte-identical to the vendored one and verifies it through BASE-SHA256. Runs in the return: run-vendored.log: 32 PASS, 0 FAIL, ALL_CHECKS_PASS=True, RUN_EXIT:0=True; run.log: 33 PASS, 4 FAIL, ALL_CHECKS_PASS=False, RUN_EXIT:0=False.
The four FAIL rows are the same four vtt sidecar rows as the earlier returns: a base gap on bridge-readable trees, **superseded upstream**. Evidence: the ops run recorded in `returns/in2-168` reports those four rows PASS on gorav main (HOST-RUN-VTT-ON-GORAV-MAIN.log, ALL_CHECKS_PASS, exit 0). The relation is written here so that nobody reads these four FAILs six months from now and concludes the card is broken: they fail on a tree that lacks the vtt path, and they pass on the tree that has it.
The desk did not re-run Swift here (no toolchain on this side); the counts are read from the returned log itself, not relayed.

## in2-182 check-decls.py, and C5

The tool is accepted: `scripts/check-decls.py` with 16 unit tests, seven fixture trees and four mutation logs. The desk re-ran the unit tests itself on the mirrored return: `Ran 16 tests ... OK`, exit 0. That count is measured here, not repeated from the report.

Each mutation log ends red with its violation line: a duplicate struct in one file, the same func in two files, a duplicated dependency entry in Package.swift (`UNRESOLVED: duplicate dependency entry "GorAVPlaybackCore" in target open-intent-dispatch-tests`), and a macOS-only target whose undefined type is NOT BUILT under the heuristic.

The summary line is the defect. `missing-clean.log` prints `PASS: 0 unresolved item(s)` while 57 of 120 targets are NOT BUILT with `no heuristic claim`, because CFFmpeg does not build on that host. A PASS printed over half a tree has the same shape as a red baseline whose number shrinks as blocking checks stop running. The asked-for line is one line:

`PASS: 0 unresolved | DUP 120 targets | MISSING 63 built, 57 not built, root CFFmpeg`

### C5, as it will be written

C5 closes on this return with its coverage written down: DUP clean over 120 targets; MISSING clean over the 63 targets that built, with 57 NOT_RUN and the root cause CFFmpeg; four mutations red (duplicate struct in one file, the same func in two files, a duplicate dependency in Package.swift, and a macOS-only target's undefined type reported NOT BUILT by the heuristic). A checker with its gap written down is worth more than a closed row with a hidden hole. The one change asked of the lab is the summary line, because that line is what stops the number being read as full coverage later.

### Two asks carried to the in2 side

1. The summary line prints the split: `PASS: 0 unresolved | DUP 120 targets | MISSING 63 built, 57 not built, root CFFmpeg`.
2. A unit-test count travels only with the test file in the return. It does now and the desk verified it by running the tests; a count whose test file is not in the return does not go on the row.

