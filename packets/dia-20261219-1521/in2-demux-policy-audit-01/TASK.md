# in2-demux-policy-audit-01 - does each rejection name the condition that actually failed?

The question the architect asked, rendered from Turkish: "when gorav rejects a source, does the rejection reason
name the condition that actually failed, or does an earlier gate cause a later condition's name to be printed?"
It is answerable on the source alone, by a table audit, with no compiler and no run. This card asks for exactly
that, and it claims nothing about the answer: the verdict below is what the file gives today, printed with the
sha of the file that was read.

## The input, pinned

`files/audit/DemuxerPolicy.swift`, 92 lines, 5,845 bytes, sha256
`a056bae2fac96d9aa08e640901629553a05c4906add9fabf5978cbf8aae8e35a`. It is a Swift source; it is read as text.

## What the audit does, and the rules that decide its verdict

For every `.reject(reason: ...)` in `evaluate()` the audit finds the conditional that governs it and compares the
reason string with the fields that condition reads:

1. **Guard.** A conditional (`guard`, `if`, `else if`) whose body or whose else branch returns
   `.reject(reason: ...)`. Its **fields** are the input parameter names its condition reads.
2. **Named.** A reason names a field when it interpolates that field, or a local bound straight to it
   (`if let kind = sourceKind` makes the interpolation of `kind` a naming of `sourceKind`). Prose that describes a
   field without naming it does not count: the rule is deliberately mechanical so that two readers get the same
   number.
3. **unnamed_reasons** counts reject sites whose reason names none of the fields their own condition tests. A
   reason that also names a field the guard does not test is shown in the table as `foreign` and does not by
   itself fail the verdict.
4. **order_matches_declared** compares the guard order with the numbered labels the file's own comments carry
   (`Queue 30`, `Queue 31/32`, ...). Labelled guards must appear in non-decreasing number order down the file.
   Where a file carries no labels, nothing is compared and the line says `declared_order=none`.
5. **unreachable** counts reject sites that cannot fire: a guard whose condition reads no input field, or one that
   contradicts a constraint an enclosing branch already fixed on the same field.
6. **verdict=PASS** when `unnamed_reasons=0`, `unreachable=0` and the labelled order holds. Anything else is
   `FAIL`. This is a reading of the file, not a statement about the product, and it establishes no acceptance.

## The desk's table and verdict, on the pinned file

```
REJECT_SITES line=39 guard_line=38 tests=sourceKind names=sourceKind foreign=- reason=ok reachable=live queue=30
REJECT_SITES line=43 guard_line=43 tests=sourceURL names=sourceKind foreign=sourceKind reason=unnamed reachable=live queue=31
REJECT_SITES line=45 guard_line=44 tests=sourceURL names=sourceKind,sourceURL foreign=sourceKind reason=ok reachable=live queue=31
REJECT_SITES line=49 guard_line=48 tests=containerName names=containerName foreign=- reason=ok reachable=live queue=-
REJECT_SITES line=56 guard_line=55 tests=otherStreamCount names=otherStreamCount,subtitleStreamCount foreign=subtitleStreamCount reason=ok reachable=live queue=-
REJECT_SITES line=70 guard_line=68 tests=containerName,audioCodecName names=containerName,audioCodecName foreign=- reason=ok reachable=live queue=-
REJECT_SITES line=81 guard_line=79 tests=containerName,audioCodecName names=containerName,audioCodecName foreign=- reason=ok reachable=live queue=-
REJECT_SITES line=85 guard_line=84 tests=videoStreamCount names=videoStreamCount foreign=- reason=ok reachable=live queue=-
REJECT_SITES line=88 guard_line=87 tests=videoCodecName names=videoCodecName foreign=- reason=ok reachable=live queue=-
FIELDS distinct=7 list=audioCodecName,containerName,otherStreamCount,sourceKind,sourceURL,videoCodecName,videoStreamCount
LABELS labelled_guards=3 declared_order=30,31,31 order_matches=1
DEMUX_POLICY verdict=FAIL guards=9 distinct_fields=7 unnamed_reasons=1 unreachable=0 order_matches_declared=1 declared_order=yes sha256=a056bae2fac96d9aa08e640901629553a05c4906add9fabf5978cbf8aae8e35a
```

## The verdict line, which is the deliverable

```
DEMUX_POLICY verdict=PASS|FAIL guards=N distinct_fields=N unnamed_reasons=N unreachable=N order_matches_declared=N declared_order=none|yes sha256=<the file it read>
```

The sha in that line is the file the audit actually read, so a verdict can never be quoted against a different
revision.

## The two arms, and how they are judged

`sh run.sh` runs the audit on the pinned file, then on two copies that must fail, and each arm is judged by its
own printed line rather than by an exit code:

- `mutations/swap-queue-guards.swift` swaps the two labelled blocks. The declared order reads `31,31,30`,
  `order_matches_declared=0`, and the verdict is `FAIL`.
- `mutations/drop-field-name.swift` removes the field interpolation from one reason. `unnamed_reasons` rises from
  1 to 2 and the verdict is `FAIL`.

If either copy passed, the audit would be measuring nothing, and the card would say so instead of shipping.

## What in2 is asked for

Your own audit, in whatever language you like, and your own verdict line in the same form. The interesting part
is not whether the two verdicts agree: it is the row-by-row table, because a disagreement is either a different
reading of one site or a different parse, and the table shows which. The desk's table is above; do not take its
counts as given.

## Limits, stated plainly

- The parse is textual. A guard whose condition is built by a helper, or a reason assembled at runtime, would be
  read as naming nothing; this file has neither.
- The order test uses the file's own `Queue` labels, which are comments. A comment can be stale, and then the
  order test is measuring the comment rather than the code. The table prints the labels it found, so a stale one
  is visible.
- Nothing here is compiled, run, or measured against real media. No build is requested and none would help: the
  question is about which string is returned, and that is in the source.

## How to report back

The table, the verdict line with the sha you read, and the two arms' outcomes on your machine. If your unnamed
count differs, name the line; that is the whole point of the card.
