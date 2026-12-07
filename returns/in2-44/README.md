# in2-44 layer_check r5 (LAB-BOARD last read 14:59 UTC, tip e708a520). Input: in2-36.
Change: one option `--read-plugin-binary`. Off (default): .plugin and .binaryTarget are skipped as in r4 (WARN "element not read", exit 2). On: both are read as elements (name, dependencies, edges). ci/layer_check.py is byte-identical to layer_check.py. ci/layer-check.sh and the rest of in2-36 are unchanged (not re-listed; only changed and new files are returned, plus fixture-plugin and fixture-binary).
EXECUTED (Linux, python3 stdlib): run_fixtures.py 30 PASS ALL PASS (the 25 earlier PASS lines are identical to in2-36's log; 5 new: per kind one off-check and one on-check, plus fixture-skipped read clean with the option on). run_ci_tests.py 14 PASS, log identical to in2-36's.
Exit-code table, option off vs on (from TEST-LOG-fixtures.txt):
| fixture | off | on |
|---|---|---|
| fixture-plugin (plugin Gen depends on Core, plus Low->Core) | 2 | 0 |
| fixture-binary (binaryTarget Blob, plus Low->Core) | 2 | 0 |
| fixture-skipped (plugin and binaryTarget together) | 2 | 0 |
Judgment calls, not decided: the option is not passed by ci/layer-check.sh, so CI behaviour is unchanged and exit 2 treatment is left to goreda. With the option on, a plugin or binary target not in the layer map gives the usual "unmapped library target" WARN (exit stays 0); they are not exempt like test and executable targets. Two new checks were asked; five were added (the extra three are the off/on pairs for each kind and the combined fixture).
NOT_RUN: the real gorav Package.swift with the option on (not in this row's inputs), Darwin.
