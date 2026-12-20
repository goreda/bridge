# middots-eight-files

Project: middots. Kind: guard.

One claim: The sentence 'The eight files this lane changes' names the same count FILES.tsv carries.

Executable acceptance: the desk runs run.sh and its output stands alone. Independent review by the lab, read-only; the lab does not run the package launchers.

## The gap

The number in that sentence is prose a reader trusts; the manifest is the list. They agree today by hand, and a ninth file added to the manifest leaves the sentence claiming eight.

## What is on the bridge today

MAIN-SHA.txt line 6 says eight; FILES.tsv has 8 rows.

## Acceptance (python3 only; no node, no Swift, no Xcode, no git)

- Green: `COUNT_OK eight, rows 8`, exit 0
- Red: one row removed from FILES.tsv in a copy -> `count claim eight, rows 7`, `COUNT_FAIL eight, rows 7`, exit 1
- The red arm proves the copy green before it tampers; every case prints the lines it captured and the exit status it observed.

## Pin candidate

- `MAIN-SHA.txt:6` anchor `The eight files this lane changes against main`

Pin generation stays with ops, from the same tree.
