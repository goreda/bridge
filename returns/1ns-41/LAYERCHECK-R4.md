# 1ns-41 LAYERCHECK-R4: line-by-line check of returns/in2-36/layer_check.py r4 against F1, F2, F3, F8, F9
Lab 1ns. Bridge HEAD e708a5201769d3daa799e50817fbeae772d4b471. Public repo only. No code quoted. Line numbers are of returns/in2-36/layer_check.py (420 lines) unless stated; "RF" is returns/in2-36/run_fixtures.py (88 lines), "RC" is returns/in2-36/run_ci_tests.py.
Findings text read from returns/1ns-5/REVIEW-r2.md (lines 15, 16, 17, 22, 23). Claims read from returns/in2-36/README.md.

## Table (READ-ONLY = read with cat -n; EXECUTED-LINUX = ran on Linux, python3 stdlib)
| Finding | Script lines that implement it (READ-ONLY) | Covering fixture in returns/in2-36 | Check that uses it | Exists? |
|---|---|---|---|---|
| F1 clean tree gives exit 0 | 407-410 (final return: 0 when no FAIL and no parse problem); the parse-problem gate 348-351 stays false when edges were read | fixture-clean (Package.swift, LAYER-MAP.md, Sources/) | RF 43-47 (rc 0, FAIL=0, packageEdges not 0), report-only variant RF 46-47 | YES |
| F2 silent parse (zero edges, skipped elements) | 230-231 (no targets array returns found=False), 248-250 and 255-257 (skipped elements recorded with line), 332-335 (WARN lines), 348-351 (parse_problem and zero-edge WARN), 352-355 (missing Package.swift, layer-map mode only), 404-406 (PARSE-PROBLEM, return 2, placed before the report-only branch at 407 so exit 2 holds under --report-only) | fixture-zero (zero edges), fixture-skipped (2 skipped elements, 1 real edge) | RF 49-55 (exit 2 default and report-only), RF 56-60 (2 WARN at lines 9 and 10, exit 2, packageEdges=1); wrapper side RC (wrapper cases for zero edges and skipped elements) | YES. Gap: the missing-Package.swift exit 2 (352-355) is covered by RC only through the wrapper ("missing Package.swift: exit 2"), not by a direct layer_check.py check in RF |
| F3 anchor of targets array | 208-223 (_targets_array: finds Package( at 212, matches its parens 216, splits depth-1 arguments 217, takes the one that starts with targets: [ at 219-222); used at 229 | fixture-anchor (products one item per line, a line starting with targets: before the real array) | RF 62-65 (exit 1, packageEdges=3, upward Low -> High found) | YES |
| F8 real lines in FAIL and WARN | 201-202 (_line_of), 246 (element line), 266 (dependency item line), 272 and 268 (carried in deps), 347 (FAIL cites dline), 340 and 395-396 (WARN cites element line eline) | fixture-r3 (checked from its Package.swift: dependency list at line 12, Stray element at line 18) | RF 67-75 (expected lines computed from the file, no FAIL or WARN cites line 1) | YES. Weak spot: in fixture-r3 both FAILs sit on one physical line (12), so RF cannot tell an item line from a list line. The real tree shows it: real-run.log lines 296-297 cite 110 and 229, and sed on the real Package.swift (packets/dia-20261206-1910/in2-5-cont/gorav-headers-48ebddc) shows 110 is the target element line holding the dependency list, 229 is the dependency list line. That is a log, not a fixture check |
| F9 crash exits 3 | 412-420 (try around main, SystemExit passed through, one stderr line, sys.exit(3)); crash source named in finding (rindex on a malformed element) is at 253 and is now inside the wrap | fixture-clean with a map path that does not exist | RF 77-79 (rc 3, stderr starts "layer_check: crashed: FileNotFoundError", one line, no Traceback); wrapper side RC (script exit 3 gives wrapper exit 2) | YES. Gap: only the unreadable-map crash is exercised; the malformed-element rindex crash (253) has no fixture |

Names asked in the task: fixture-clean (F1), fixture-zero and fixture-skipped (F2), fixture-anchor (F3), fixture-r3 (F8, and the earlier r3 rules), fixture-clean plus a missing map (F9). The task listed four fixture names; fixture-skipped is a fifth folder, used for F2, and was not in the task list.

## Count line
5 of 5 findings (F1, F2, F3, F8, F9) have a covering fixture in returns/in2-36. 0 findings without a fixture. 3 partial coverage notes (F2 missing Package.swift direct check, F8 same-line FAILs, F9 only one crash path).

## Claims in in2-36/README.md checked
- "run_fixtures.py 25 PASS, 0 FAIL": EXECUTED-LINUX, ALL PASS; the case table printed matches README exit-code table rows (0, 0, 2, 2, 2, 1, 1, 3, 1, 0). I read the final tail; TEST-LOG-fixtures.txt in the folder lists 25 PASS lines (counted by reading, 17 earlier plus 8 new).
- "run_ci_tests.py 14 PASS": EXECUTED-LINUX, ALL PASS (tail read; TEST-LOG.txt lists 14 PASS lines).
- SHA256SUMS: EXECUTED-LINUX, sha256sum -c, 0 lines not OK.
- ci/layer_check.py is byte-identical to layer_check.py (cmp, EXECUTED-LINUX).
- F3 "r3 reads 0 edges and exits 0 on fixture-anchor": EXECUTED-LINUX with returns/in2-14/layer_check.py: SUMMARY packageEdges=0 FAIL=0, exit 0. r4 gives exit 1 with 3 edges (RF run, PASS).
- F8 real-tree lines 110 and 229, WARN 14, 50, 172: read in real-run.log 293-297 and the real Package.swift for 110 and 229. Not re-run on the real tree.
- F2 exit 2 under --report-only: read at 404-407 and executed via RF 53-55 (PASS).
- Exit-code table (0/1/0/2/3): matches the return statements at 406, 408, 410 and 420.
- F4 not decided: read, no line implements a mapping for BridgeDemux or StereoLookNativeContract; they stay WARN (real-run.log 294-295).

## Not done or not measured
- No Swift, no Darwin, no macOS sh, no GitHub Actions run (NOT_RUN).
- The full real-tree run was not repeated; the real Package.swift is the headers copy only.
- No new fixtures written; no change to any bridge file; nothing pushed.
- The file-level "// Uses:" check (lines 360-373) is outside F1..F9 and was not reviewed.
- The wrapper ci/layer-check.sh was read only for its exit lines (10-13, 19, 36-44, 56); its logic was not reviewed beyond RC results.
