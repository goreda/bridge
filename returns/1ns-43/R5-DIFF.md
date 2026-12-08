# returns/1ns-43/R5-DIFF.md
Packet 1ns-43, lab 1ns. Read-only diff review of layer_check r5 (returns/in2-44) against r4 (returns/in2-36).
Bridge clone: https://github.com/goreda/bridge.git, head b817f130c3854c8fd4e440a3313fb14b09ac9c5b. No push. No held file opened.
Note: TASK.md names base 8a7b3c7a; the clone head is b817f130. Both in2-36 and in2-44 were read at b817f130.
Labels: EXECUTED = run by me on Linux, python3 stdlib. NOT_RUN = prerequisite named.

## 1. Hunks (all line numbers are in-file in2-44; command: diff -u returns/in2-36/X returns/in2-44/X)

### layer_check.py (420 -> 429 lines, 4 code hunks plus a comment line)
| # | r4 lines -> r5 lines | What it touches |
|---|---|---|
| H1 | 9-14 (+1 line at 12) | Header usage comment only: adds `--read-plugin-binary` line. No code. |
| H2 | 202-210 (+6 lines at 206-210) | Adds 3 comment lines, new regex `KIND_RE_EXT` (line 209, = KIND_RE plus `plugin\|binaryTarget`) and global `READ_PLUGIN_BINARY = False` (line 210). `KIND_RE` (line 205) unchanged. |
| H3 | 250-253 (1 line changed) | Element-kind match in the Package.swift targets parser: `KIND_RE.match(el)` becomes `(KIND_RE_EXT if READ_PLUGIN_BINARY else KIND_RE).match(el)`. The only behaviour change. |
| H4 | 280-286 (+4 lines at 283-286) | `main()`: `global READ_PLUGIN_BINARY` (283), flag set from `"--read-plugin-binary" in args` (285), and line 286 `args = [...] if False else args`, a no-op (the condition is the literal False, so args is never filtered). |

Side effect of H4/line 286: the flag stays in `args`. Later code reads `args[0]` as root (290), and `--package`, `--report-only`, `--layer-map` by `.index`. So `--read-plugin-binary` must not be the first argument; given as the first argument it would be taken as the root path. ci/layer-check.sh passes the root first, so that cannot happen there. Not run with the flag first; this is from reading lines 284-291 only.

### run_fixtures.py (88 -> 101 lines, 1 hunk)
| # | lines | What it touches |
|---|---|---|
| H5 | 84-96 (+13 lines, appended after the last r4 table row, before the final print) | New R5 block: loop over fixture-plugin (Gen) and fixture-binary (Blob), each run with option off and on (lines 85-93), then fixture-skipped with option on (95-96). Adds 5 table rows. Nothing before line 84 changed. |

### Other files
- ci/layer_check.py in in2-44 is byte-identical to in2-44/layer_check.py (`diff -q` empty).
- ci/layer-check.sh: `diff -u` of in2-36 and in2-44 is empty (identical).
- New in in2-44: fixture-plugin/, fixture-binary/ (Package.swift + LAYER-MAP.md each). Not in in2-44 (taken from in2-36): fixture, fixture-anchor, fixture-clean, fixture-r3, fixture-skipped, fixture-zero. So run_fixtures.py in in2-44 alone fails with FileNotFoundError on fixture-r3 (I saw this); it needs the in2-36 fixture dirs beside it. I ran it with in2-44 laid over a copy of in2-36.

## 2. Defaults unchanged with the option off
From the files:
- `READ_PLUGIN_BINARY = False` at line 210; only line 285 sets it, and only if the flag is in argv.
- With it False, line 253 uses `KIND_RE`, whose pattern (line 205) is identical to r4. So `.plugin` and `.binaryTarget` do not match and go to `skipped` at line 255 with the same message text as r4: "element not read (kind not one of target, executableTarget, testTarget, systemLibrary): ...". The message was not edited (no hunk touches line 255, 262, 349).
- Exit codes: lines 414-415 (PARSE-PROBLEM, exit 2), 417-420 (report-only with FAIL exit 0, else 1 if fails), 425-429 (crash exit 3, SystemExit passthrough) are outside every hunk, same as r4. Unmapped message at line 349 also unchanged.
- ci/layer-check.sh does not mention the option (grep for "read-plugin" returns nothing). Its call is line 31: `python3 "$PY" "$ROOT" --package "$PKG" --layer-map "$MAP" --report-only`. So **no, ci/layer-check.sh does not pass the option**; CI stays on the r4 path (a plugin or binaryTarget gives WARN, parse problem, exit 2 from layer_check.py, and exit 2 from the script).

EXECUTED:
- run_fixtures.py (r5 files over in2-36 fixtures): 30 PASS, 0 FAIL, "ALL PASS". Output is byte-identical to returns/in2-44/TEST-LOG-fixtures.txt.
- run_fixtures.py (r4, in2-36 as shipped): 25 PASS. The 25 r4 PASS lines and the r4 table rows are identical in the r5 run (diff of the r5 log without R5 lines against the r4 log: empty).
- run_ci_tests.py (in2-44 over in2-36): ALL PASS (tail of the log). Not diffed line by line against in2-36's log.
- Direct runs, r4 vs r5 layer_check.py, option off, same args (--package, --layer-map) on 8 fixtures, exit codes and stdout+stderr compared:
  fixture 3/3, fixture-zero 2/2, fixture-skipped 2/2, fixture-clean 0/0, fixture-r3 1/1, fixture-anchor 1/1, fixture-plugin 2/2, fixture-binary 2/2 (r4/r5). Output files byte-identical in all 8. (fixture exits 3 in both because my direct call did not match the harness args; same in r4 and r5, so it is a no-change check only.)
- Option on: fixture-skipped 0, fixture-plugin 0, fixture-binary 0; fixture-r3 1, fixture-anchor 1, fixture-zero 2, fixture-clean 0 (unchanged).

## 3. The five new checks (run_fixtures.py, check() calls, PASS text from the log)
1. line 90-91: "R5 plugin: option off (default) keeps the r4 behaviour: WARN element not read, exit 2" (rc 2, WARN line with "element not read" and ".plugin")
2. line 92-93: "R5 plugin: option on reads the element (no parse WARN, exit 0, FAIL=0)" (also needs "unmapped library target Gen (plugin)")
3. line 90-91, binaryTarget pass of the loop: "R5 binaryTarget: option off (default) keeps the r4 behaviour: WARN element not read, exit 2"
4. line 92-93, binaryTarget pass: "R5 binaryTarget: option on reads the element (no parse WARN, exit 0, FAIL=0)" (needs "unmapped library target Blob (binaryTarget)")
5. line 96: "R5 fixture-skipped (plugin and binary together) reads clean with the option on" (rc 0, no "element not read")
Checks 1-4 come from one loop (lines 85-93), run twice. The table gets 5 new R5 rows (plugin off/on, binaryTarget off/on, skipped fixture on).

## 4. Caveats
- NOT_RUN: the real gorav Package.swift with the option on (not an input of this row). Darwin. Swift.
- The no-op line 286 is dead code (harmless, but misleading).
- With the option on, unmapped plugin/binary targets give the "unmapped library target" WARN (exit unchanged); they are not exempt. The exit 2 treatment under the option is left to goreda (r5 README, judgment call).
- Review status only. No acceptance claimed.

secret scan: clean
