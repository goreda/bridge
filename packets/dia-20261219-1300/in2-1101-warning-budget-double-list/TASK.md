# in2-1101-warning-budget-double-list - does the list the budget prints match the list it counted?

One question, one line. Linux only. No Swift, no Mac, no product build.

## What this packet is

`CARD.md` is the gorav architect's card, byte for byte, 4,972 bytes, sha256
`aef7a113453f2abb1aa4f4e4daedd9e6dac1cc0182323e4abb64fe0085a6b3a8`. It is the authority on what is
asked, what counts as acceptance, and what is out of scope. This file does not restate it and does not
override it.

What this packet adds is a runner, so the card's steps are one command and the numbers are reproducible
without anyone re-reading the steps into a shell by hand.

## The question, in the card's words

When the warning budget fails, does the list of unaccepted warnings it prints match the list its own
verdict line counted?

The verdict line counts distinct `(path, class)` rows against `gorav-warning-accept.tsv`, which is path
scoped. The failure block below it re-derives its list a second time from the class-only `ACCEPTED`
heredoc inside the same script. Two derivations, one run, and the printed line carries no path, so a
reader cannot tell a phantom from a real breach.

## `same_list` is a field of its own

The card already asks for it and this packet keeps it that way: `same_list` is its own field on the
verdict line, and `verdict=PASS` only when `same_list=1`. A run whose numbers happen to add up while two
lists exist still reads red, because the finding is the existence of the two lists, not the count. A run
whose numbers differ but which prints exactly one list is a different finding, and the two fields keep
them apart.

## The files, and the shas the desk read

| file | bytes | sha256 |
| --- | ---: | --- |
| `files/budget/tools/gorav-warning-budget.sh` | 12,271 | `2a0064c0d8766ca2847466f0c6318350f93e7b94599d984c20ab82693041bf76` |
| `files/budget/tools/gorav-warning-accept.tsv` | 1,381 | `2475932d259e64b3c9c59634aad2557313a4d7a57b7b6629f771b75e03881bc0` |
| `files/budget/tools/gorav-warning-baseline.txt` | 3 | `89e56b272669de11431602f3c77e560ecf6c61512fa8db5ac0006606e88d5282` |
| `files/budget/log-mix.txt` | 220 | `308c73e7ba64aed6e680788d5670b4c9a5936781e7e5827aa8bb7b982ff6955c` |

All four are byte-identical to the four in the card's own table. `MANIFEST.tsv` carries the same numbers
for every payload file, and `report.py` prints them again on every run, because a verdict without the sha
of the file it read is not a verification.

## Run it

    sh run.sh

The runner prints the four shas, runs the delivered script, applies the card's rule to what came out,
and then does the card's mandatory red arm in a temporary copy: it removes the second derivation and
runs the same command again. Exit code 0 means the delivered bytes showed two lists and the edited copy
showed one, which is the card's own acceptance condition for the gate being real.

## What the desk measured, before this packet was cut

```
SELFTEST_OK checks=21 cases=5
SHA256 2a0064c0d8766ca2847466f0c6318350f93e7b94599d984c20ab82693041bf76 tools/gorav-warning-budget.sh
SHA256 2475932d259e64b3c9c59634aad2557313a4d7a57b7b6629f771b75e03881bc0 tools/gorav-warning-accept.tsv
SHA256 89e56b272669de11431602f3c77e560ecf6c61512fa8db5ac0006606e88d5282 tools/gorav-warning-baseline.txt
SHA256 308c73e7ba64aed6e680788d5670b4c9a5936781e7e5827aa8bb7b982ff6955c log-mix.txt
BUDGET_REPORT verdict=FAIL real_unaccepted=1 printed_unaccepted=1 phantom_unaccepted=1 same_list=0 budget_sha=2a0064c0d8766ca2847466f0c6318350f93e7b94599d984c20ab82693041bf76 accept_sha=2475932d259e64b3c9c59634aad2557313a4d7a57b7b6629f771b75e03881bc0 status=exceeds run=delivered exit=1
BUDGET_REPORT verdict=PASS real_unaccepted=1 printed_unaccepted=1 phantom_unaccepted=0 same_list=1 budget_sha=2a0064c0d8766ca2847466f0c6318350f93e7b94599d984c20ab82693041bf76 accept_sha=2475932d259e64b3c9c59634aad2557313a4d7a57b7b6629f771b75e03881bc0 status=exceeds run=edited exit=1
```

Two things in that output are worth reading carefully. The delivered run prints two
`WARNINGS_UNACCEPTED` lines for one counted row: one with a path, which is the real breach, and one
without, which is the vendor class the path-scoped verdict had already accepted. And the edited run
still exits 1 with `status=exceeds`: removing the phantom does not make the budget pass, it makes it
honest. A gate that went green when the defect was removed would be a gate that never measured the
breach.

The desk's numbers are what the desk measured. If yours differ, print yours with the shas you read; a
different number is a finding, not a failure of the card.

## The rule, written out so it can be argued with

- `real_unaccepted` is the number after `unaccepted=` on the `WARNINGS count=` line, before the `/`.
- `printed_unaccepted` counts `WARNINGS_UNACCEPTED ` lines that carry a path prefix, meaning a `:` before
  the first space.
- `phantom_unaccepted` counts `WARNINGS_UNACCEPTED ` lines with no path prefix.
- `same_list=1` only when `phantom_unaccepted` is 0 and `printed_unaccepted` equals `real_unaccepted`.
- `verdict=PASS` only when `same_list=1`.

`report.py --self-check` runs that rule over five synthetic outputs, including the two ways a count can
look right while the list is wrong: a phantom line beside a correct count, and two path lines for one
counted row. It prints two numbers because they are two things: `checks` is how many comparisons ran and
`cases` is how many fixtures they ran over, so `SELFTEST_OK checks=21 cases=5` says both and a single
count cannot stand in for either. That is the rule being tested, not the product.

## The red arm

The card's own, run by the runner: delete the second derivation, rerun, and the verdict must flip to
`same_list=1` while the budget still fails. The desk measured it flipping. If it does not flip on your
copy, the card is refused, as the card says.

## Out of scope

Whether the warning classes are real defects. Whether the budget's baseline is the right number. Anything
that needs a Swift compiler or a Mac. This card measures one thing: whether the printed list is the
counted list.

## Correction, added by the desk 2026-12-19 14:15 +03

Two corrections from the lab's return on this packet (H-1007). Both are the desk's, not the lab's.

1. `CARD.md` says `gorav-warning-baseline.txt` holds the single line `5`. It does not. The file is 3
   bytes, sha256 `89e56b272669de11431602f3c77e560ecf6c61512fa8db5ac0006606e88d5282`, and it holds
   `68`. The payload agrees with the card's own table (3 bytes, that sha); the sentence beside the
   table is wrong. `CARD.md` is left byte for byte as the architect wrote it, so this note is the
   correction and the defect goes back to the architect through the desk's report. Nothing in the
   verdict depends on the number: `status=exceeds` follows `counted_classes` being greater than zero,
   and the baseline is printed, not compared.
2. The verdict counts rows and prints lines, and a count cannot show identity. In the delivered run
   the counted row is `archive/gor/Sources/gor/OTHER.swift: ...` and it is printed with its path; the
   second printed line, `unused variable 'X' [-Wunused-variable]`, comes from the class-only
   derivation and is a different entry. The two printed lines are not the same entry as each other,
   and the count alone would not have shown that. The next card on this line asks for the counted
   rows and the printed rows as sets, not as two numbers.

## What this packet does not prove

It does not prove the defect exists anywhere but at these bytes: the script as delivered, with this
accept table, this baseline and this two-line log. It says nothing about a full build log, and it says
nothing about the workflow that consumes these lines.
