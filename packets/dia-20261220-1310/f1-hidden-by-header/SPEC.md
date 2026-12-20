# f1-hidden-by-header

Project: gor. Kind: measure.

One claim: in the gate the LATEST tree ships, the namesake-type rule cannot run on a file whose 4-line header fails, because
the header check reports and then `continue`s. v6 removed that `continue` and evaluates every rule on every file. The cost
is measurable: of the 152 F1 findings v6 records, 116 sit on files whose header fails under either gate's pattern, so the
older gate can never report them.

## The code path

    v5, after the header match:
        if not hdr_ok:
            viol(f'header: missing/inexact 4-line header: {f}')
            continue

    v6, same place: the violation, then a comment (199cv item 2a) saying every rule evaluates on every file
    independently and a header failure never stops the other rules. No continue.

Everything after that line in v5 - F1, F2, S2, S4, placement - is reachable only for files whose header parses. In v6 it
is reachable for all of them.

## The fixture

One file, `Sources/gor/media/Widget.swift`, no 4-line header, declaring `struct Gadget`. That is an F1 finding by
definition: the file declares no type carrying its own name.

| gate | what it reports for that file |
| --- | --- |
| v5 | `header: missing/inexact 4-line header`, `S4: unwired file`, `nothing checked` - no F1 line at all |
| v6 `--counts` | `HEADER 1`, `F1 1`, `S4 1`, plus the no-valid-headers signal |

Same file, same rule, one `continue` between them.

## The population

`files/f1-files.tsv` lists all 152 files v6 files under F1 with whether each one's header parses under v5's pattern and
under v6's:

| header valid under v5 | header valid under v6 | files |
| --- | --- | --- |
| no | no | 116 |
| no | yes | 2 |
| yes | yes | 34 |

116 of 152, 76 percent, are on files the older gate stops at the header. The 4 F1 lines v5 did print are all on files whose
header it accepts - which is not a coincidence, it is the only way it can reach the rule at all.

## Why it matters

A rule that only reports when a different rule passes is not a rule that measures the tree; it measures the subset of the
tree that passes something else first. A reader comparing "4 F1 findings" with "152 F1 findings" would take the older
number as a smaller problem and the newer one as a regression, when the difference is that one gate can see the files.

## Scope, stated

This card does not say which of the 152 are real product problems, does not claim v5 should be fixed, and does not measure
the same question on the other rules that sit behind the same `continue` (F2, S2, S4, placement) - it names only F1, which
is the one the two gates' totals make comparable.

Executable acceptance: the desk runs run.sh and its output stands alone. Independent review by the lab, read-only; the lab does not run the package launchers.
