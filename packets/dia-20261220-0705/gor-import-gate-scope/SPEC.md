# gor-import-gate-scope

Project: gor. Kind: guard.

One claim: `tools/check-import-order.py` judges every one of the 388 `.swift` files under `Packages/gorav/Sources` in one root and reports `IMPORT_ORDER PASS findings=0 roots=1` with `IMPORTS_ORDER_OK 388/388 Sources`, and `tools/land-check.sh` runs it as the second of its seven steps with no argument.

Executable acceptance: the desk runs run.sh and its output stands alone. Independent review by the lab, read-only; the lab does not run the package launchers.

## The gap

The gate exists because a duplicate `import Foundation` sat in a module file while every step of land-check ran green. Its first version then judged the wrong thing twice: it read `#else` as entering a nested block and flagged the import a `#else` branch needs, and it read Swift source as flat text, so an `import http.server` inside a multi-line string literal looked like a Swift import. Both are fixed in the checker the card pins. Nothing else re-reads it, so a later edit that drops the branch tracking or the string skipping brings the false findings back without touching a test.

## What is on the bridge today

The checker and land-check are at `snapshots/d13661aba-imports`; the Sources tree it judges is `snapshots/bea7bd8d2404af0636dc4176d12bb923017fd6b5` with the three files at `snapshots/d13661aba-imports-sources` laid over it, which is the tree at `d13661aba`. Staged that way and run: `IMPORTS_ORDER_OK 388/388 Sources` and `IMPORT_ORDER PASS findings=0 roots=1`, exit 0. `land-check.sh` carries seven `run` lines, `import_order` is the second, and it passes no argument of its own.

## What the checker counts

A duplicate import inside an `#else` branch is not a duplicate for that branch, and an import inside a string literal is not an import; the checker tracks condition branches and skips string literals (measured on the tree this card names: the flat check reports 3, the branch-aware check reports 0; on the capture before the landing the flat check reported 10). The two numbers are measured on one corpus each and are not comparable across the two trees.

## Acceptance (python3 only; no node, no Swift, no Xcode, no git)

- Green: `GATE_OK files=388 findings=0 roots=1 step=2/7 overlay=3 flat=3 branch=0`, exit 0.
- Red: the first line of a module file duplicated in place - a second `import Foundation` in the same conditional context - in a copy that is green first -> `DEFAULT_LINE IMPORT_ORDER FAIL findings=1 roots=1`, `GATE_FAIL files=388 findings=1 roots=1 step=2/7 overlay=3 flat=4 branch=1`, exit 1.
- The count base is files in one root: `388` files walked, `roots=1` root, and `findings` counted beside them; `overlay=3` counts the overlay files whose bytes and sha256 match their manifest, `flat=3` and `branch=0` are the two checkers' findings on the same staged tree. One file with two duplicates is one affected file and two findings.
- The red arm starts from a green copy: the tree as it stands is green, so the copy it moves one thing in is that same tree copied whole.
- `run.sh` prints `ALL_CHECKS_PASS n=4`, printing each case's captured lines and observed exit status, and proves the copy green before it tampers.

## Limits

The 388-file corpus is not comparable with the earlier count of 10, there is no flat exit gate in this card, and the real land-check chain is not invoked: only its import_order line is read.

## Pin candidate

- `snapshots/d13661aba-imports/archive/gor/tools/check-import-order.py:59` anchor `# #elseif / #else: same depth, new branch, new context` - the branch boundary the checker keys on

Pin generation stays with ops; this is the candidate, read off the tree named above.
