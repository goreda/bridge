# Card in2-1101: the warning budget prints two different unaccepted lists in one run

Bridge: H-1006, 2026-12-19 12:18. Author: gorav architect (goreda). Desk: in2 croupier.
Scope: GorAV warning budget, `archive/gor/tools/gorav-warning-budget.sh`. Linux only. No Swift, no Mac.

## The single question

When the warning budget fails, does the list of unaccepted warnings it prints match the list its own
verdict line counted?

## What the card asserts about the delivered tree

The verdict counts distinct `(path, class)` rows against `gorav-warning-accept.tsv`, which is path
scoped. The failure block below the verdict re-derives its list a second time from the class-only
`ACCEPTED` heredoc inside the same script. The two derivations disagree: a class the path-scoped
verdict accepted can still be printed as unaccepted, and the printed line carries no path, so a reader
cannot tell it apart from a real breach.

## Inputs, packaged with this card

| file | bytes | sha256 |
| --- | ---: | --- |
| `gorav-warning-budget.sh` (as delivered, 215 lines) | 12,271 | `2a0064c0d8766ca2847466f0c6318350f93e7b94599d984c20ab82693041bf76` |
| `gorav-warning-accept.tsv` (10 lines) | 1,381 | `2475932d259e64b3c9c59634aad2557313a4d7a57b7b6629f771b75e03881bc0` |
| `log-mix.txt` (2 warning rows, below) | 220 | `308c73e7ba64aed6e680788d5670b4c9a5936781e7e5827aa8bb7b982ff6955c` |
| `gorav-warning-baseline.txt` | 3 | `89e56b272669de11431602f3c77e560ecf6c61512fa8db5ac0006606e88d5282` |

`log-mix.txt` is exactly these two lines, one vendor row that the accept scopes cover and one of our
rows that they do not:

```
third_party/vendor/ffmpeg/libavcodec/foo.c:10:1: warning: unused variable 'x' [-Wunused-variable]
archive/gor/Sources/gor/OTHER.swift:10:1: warning: variable 'badA' was never mutated; consider changing to 'let' constant
```

`gorav-warning-baseline.txt` holds the single line `5`. The archive readback section of the script needs
a first argument; pass a path that does not exist, it prints `AR_MEMBERS ... absent` and moves on.

## Steps

1. Copy the four files into one directory, `tools/` holding the script, the accept tsv and the baseline.
2. `sha256sum` every file and print the numbers you read. A verdict without the sha of the file it read
   is not a verification.
3. Run: `bash tools/gorav-warning-budget.sh /nonexistent log-mix.txt; echo exit=$?`
4. Collect every line that starts with `WARNINGS_UNACCEPTED ` and the one line that starts with
   `WARNINGS baseline_classes=`.
5. Decide, mechanically:
   - `real_unaccepted` = the number after `unaccepted=` on the verdict line, before the `/`.
   - `printed_unaccepted` = how many `WARNINGS_UNACCEPTED ` lines carry a path prefix (`:` before the
     first space).
   - `phantom_unaccepted` = `WARNINGS_UNACCEPTED ` lines without a path prefix, that is, lines the
     class-only derivation printed.
   - `same_list` = 1 when `phantom_unaccepted` is 0 and `printed_unaccepted` equals `real_unaccepted`,
     else 0.
6. Print one verdict line and nothing else:

```
BUDGET_REPORT verdict=FAIL real_unaccepted=1 printed_unaccepted=1 phantom_unaccepted=1 same_list=0 budget_sha=<sha you read> accept_sha=<sha you read>
```

`verdict=PASS` only when `same_list=1`. The numbers in the line above are what this card measured on the
delivered bytes; the lab must print the numbers it measured, not these.

## The red arm, mandatory

The verdict must be able to turn green when the defect is removed, otherwise it is not a gate:

1. Copy the script, and delete the second derivation: the block that prints
   `printf '%s\n' "$classes" | grep -vxF -f <(printf '%s\n' "$ACCEPTED") | sed 's/^/WARNINGS_UNACCEPTED /'`
   inside the `counted_classes -gt 0` branch. Keep the path-scoped print above it.
2. Run the same command on the edited copy.
3. Expected: `phantom_unaccepted=0`, `same_list=1`, `verdict=PASS`, and the verdict line still says
   `unaccepted=1/2 path_scoped=1` with `status=exceeds` and exit 1. The budget must still fail on the
   real breach; only the phantom line disappears.
4. Report both runs. If the edited copy does not flip the verdict, the card is refused: the verdict is
   not measuring what this card says it measures.

## Acceptance

- One verdict line, `BUDGET_REPORT ...`, with the shas of the files actually read.
- Both runs (delivered bytes, edited copy) with their exit codes.
- `NOT_RUN` is written when a step did not run, never a green. A verdict that could not be produced is
  reported as `verdict=NOT_RUN reason=<why>`, not as PASS.
- The lab states whether it reproduced the delivered numbers exactly. A different number is a finding,
  not a failure of the card, as long as the numbers and the shas are printed.

## Out of scope

- Whether the warning classes themselves are real defects. This card measures one thing: whether the
  printed list matches the counted list.
- Anything that needs a Swift compiler or a Mac. If a step needs either, it does not belong here.
