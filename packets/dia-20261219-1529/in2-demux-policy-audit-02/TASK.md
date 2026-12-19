# in2-demux-policy-audit-02 - does each rejection name the condition that actually failed?

The question the architect asked, rendered from Turkish: "when gorav rejects a source, does the rejection reason
name the condition that actually failed, or does an earlier gate cause a later condition's name to be printed?"
It is answerable on the source alone, by a table audit, with no compiler and no run. This card asks for exactly
that, and it claims nothing about the answer: the verdict below is what the file gives today, printed with the
sha of the file that was read.

This revision exists because the previous card's verdict was wrong, and it was wrong in the rule rather than in
the file: that run said FAIL because the rule required a reason to interpolate its field, and line 43 names its
field in words instead ("source without a URL" names `sourceURL`), so the rule, not the code, produced the FAIL.
A reason now has three classes instead of two, and only `unnamed` turns the verdict.

## The input, pinned

`files/audit/DemuxerPolicy.swift`, 92 lines, 5,845 bytes, sha256
`a056bae2fac96d9aa08e640901629553a05c4906add9fabf5978cbf8aae8e35a`. It is a Swift source; it is read as text.
This is the byte the repos of record carry, and the only one of the two revisions on the bridge that any repo
carries: the other, 83 lines and 5,074 bytes, sits in fifteen snapshot and feed paths and in no repo, and this
card does not use it.

## What the audit does, and the rules that decide its verdict

For every `.reject(reason: ...)` in `evaluate()` the audit finds the conditional that governs it and compares the
reason string with the fields that condition reads:

1. **Guard.** A conditional (`guard`, `if`, `else if`) whose body or whose else branch returns
   `.reject(reason: ...)`. Its **fields** are the input parameter names its condition reads.
2. **Class, three of them.** A reason is classified by how it names the field its own condition tests:
   - `named_interpolated`: the reason interpolates the field, or a local bound straight to it
     (`if let kind = sourceKind` makes the interpolation of `kind` a naming of `sourceKind`);
   - `prose_named`: the reason does not interpolate the field, but its own words name it. Every word of the
     field's prose name must appear in the reason's literal text, case-insensitively and as a whole word. The
     interpolation expressions are not literal text, so an interpolation cannot satisfy this test, and a
     fallback like `\(audioCodecName ?? "none")` cannot supply the word either;
   - `unnamed`: neither.
3. **Prose name.** A parameter's prose name is its camelCase words with a trailing generic word (`name`,
   `count`) dropped: `sourceURL` is `source` + `url`, `containerName` is `container`, `videoStreamCount` is
   `video` + `stream`, `sourceKind` is `source` + `kind`. The audit prints the whole mapping on one line, so the
   rule can be checked rather than trusted.
4. **unnamed_reasons** counts reject sites in the `unnamed` class. A reason that also names a field its guard
   does not test is shown as `foreign` and does not by itself fail the verdict.
5. **order_matches_declared** compares the guard order with the numbered labels the file's own comments carry
   (`Queue 30`, `Queue 31/32`, ...). Labelled guards must appear in non-decreasing number order down the file.
   Where a file carries no labels, nothing is compared and the line says `declared_order=none`.
6. **unreachable** counts reject sites that cannot fire: a guard whose condition reads no input field, or one that
   contradicts a constraint an enclosing branch already fixed on the same field.
7. **verdict=PASS** when `unnamed_reasons=0`, `unreachable=0` and the labelled order holds. A `prose_named` site
   is not a defect and does not turn the verdict. Anything else is `FAIL`. This is a reading of the file, not a
   statement about the product, and it establishes no acceptance.

## The desk's table and verdict, on the pinned file

```
REJECT_SITES line=39 guard_line=38 tests=sourceKind interpolated=sourceKind prose=sourceKind foreign=- class=named_interpolated reachable=live queue=30
REJECT_SITES line=43 guard_line=43 tests=sourceURL interpolated=sourceKind prose=sourceURL foreign=sourceKind class=prose_named reachable=live queue=31
REJECT_SITES line=45 guard_line=44 tests=sourceURL interpolated=sourceKind,sourceURL prose=- foreign=sourceKind class=named_interpolated reachable=live queue=31
REJECT_SITES line=49 guard_line=48 tests=containerName interpolated=containerName prose=containerName foreign=- class=named_interpolated reachable=live queue=-
REJECT_SITES line=56 guard_line=55 tests=otherStreamCount interpolated=otherStreamCount,subtitleStreamCount prose=otherStreamCount foreign=subtitleStreamCount class=named_interpolated reachable=live queue=-
REJECT_SITES line=70 guard_line=68 tests=containerName,audioCodecName interpolated=containerName,audioCodecName prose=containerName foreign=- class=named_interpolated reachable=live queue=-
REJECT_SITES line=81 guard_line=79 tests=containerName,audioCodecName interpolated=containerName,audioCodecName prose=containerName foreign=- class=named_interpolated reachable=live queue=-
REJECT_SITES line=85 guard_line=84 tests=videoStreamCount interpolated=videoStreamCount prose=videoStreamCount foreign=- class=named_interpolated reachable=live queue=-
REJECT_SITES line=88 guard_line=87 tests=videoCodecName interpolated=videoCodecName prose=videoCodecName foreign=- class=named_interpolated reachable=live queue=-
FIELDS distinct=7 list=audioCodecName,containerName,otherStreamCount,sourceKind,sourceURL,videoCodecName,videoStreamCount
LABELS labelled_guards=3 declared_order=30,31,31 order_matches=1
CLASSES named_interpolated=8 prose_named=1 unnamed=0
PROSE_NAMED sites=43
PROSE_WORDS containerName=container videoCodecName=video+codec videoStreamCount=video+stream audioStreamCount=audio+stream otherStreamCount=other+stream subtitleStreamCount=subtitle+stream audioCodecName=audio+codec sourceKind=source+kind sourceURL=source+url
DEMUX_POLICY verdict=PASS guards=9 distinct_fields=7 named_interpolated=8 prose_named=1 unnamed_reasons=0 unreachable=0 order_matches_declared=1 declared_order=yes sha256=a056bae2fac96d9aa08e640901629553a05c4906add9fabf5978cbf8aae8e35a
```

Line 43 is the one this revision is about: `guard let url = sourceURL else` rejects with `"\(kind) source
without a URL"`. The condition tests `sourceURL`, the interpolation names `sourceKind`, and the words name the
URL. The previous card called that `unnamed`; it is `prose_named`.

## The verdict line, which is the deliverable

```
DEMUX_POLICY verdict=PASS|FAIL guards=N distinct_fields=N named_interpolated=N prose_named=N unnamed_reasons=N unreachable=N order_matches_declared=N declared_order=none|yes sha256=<the file it read>
```

The sha in that line is the file the audit actually read, so a verdict can never be quoted against a different
revision.

## The three arms, and how they are judged

`sh run.sh` runs the audit on the pinned file, then on three copies, and each arm is judged by its own printed
line rather than by an exit code:

- `mutations/swap-queue-guards.swift` swaps the two labelled blocks. The declared order reads `31,31,30`,
  `order_matches_declared=0`, and the verdict is `FAIL` while `unnamed_reasons=0`: the loosened naming rule still
  catches a real defect, and this arm shows the FAIL coming from the order alone.

```
LABELS labelled_guards=3 declared_order=31,31,30 order_matches=0
DEMUX_POLICY verdict=FAIL guards=9 distinct_fields=7 named_interpolated=8 prose_named=1 unnamed_reasons=0 unreachable=0 order_matches_declared=0 declared_order=yes sha256=daf2f9defd05951834bc48673c9d6b0fe9e6c3315a35c6d5566e9ef58b9926aa
```

- `mutations/drop-interpolation.swift` removes the interpolation from one reason and keeps its words:
  `"container not admitted: \(containerName)"` becomes `"container not admitted"`. Line 49 moves to
  `prose_named`, the prose sites read `43,49`, and the verdict stays `PASS`. This is the distinction the previous
  card could not draw.

```
REJECT_SITES line=49 guard_line=48 tests=containerName interpolated=- prose=containerName foreign=- class=prose_named reachable=live queue=-
CLASSES named_interpolated=7 prose_named=2 unnamed=0
PROSE_NAMED sites=43,49
DEMUX_POLICY verdict=PASS guards=9 distinct_fields=7 named_interpolated=7 prose_named=2 unnamed_reasons=0 unreachable=0 order_matches_declared=1 declared_order=yes sha256=48b30e1bfb8fe68c04d14e272dcac8be1e94a4ea5565c12050433d228581889d
```

- `mutations/drop-both.swift` removes both: that reason becomes `"admission refused"`, which names neither the
  field nor its words. Line 49 is `unnamed`, `unnamed_reasons=1`, and the verdict is `FAIL`.

```
REJECT_SITES line=49 guard_line=48 tests=containerName interpolated=- prose=- foreign=- class=unnamed reachable=live queue=-
CLASSES named_interpolated=7 prose_named=1 unnamed=1
DEMUX_POLICY verdict=FAIL guards=9 distinct_fields=7 named_interpolated=7 prose_named=1 unnamed_reasons=1 unreachable=0 order_matches_declared=1 declared_order=yes sha256=f2e33ff0e2a15af6e740bceee8107fa4c27aea27d3feb642ebd202cee65d6fb9
```

If the shipped file failed, or any copy passed that should have failed, the card would say so instead of
shipping.

## The full run

```
--- the shipped source, as it is today
REJECT_SITES line=39 guard_line=38 tests=sourceKind interpolated=sourceKind prose=sourceKind foreign=- class=named_interpolated reachable=live queue=30
REJECT_SITES line=43 guard_line=43 tests=sourceURL interpolated=sourceKind prose=sourceURL foreign=sourceKind class=prose_named reachable=live queue=31
REJECT_SITES line=45 guard_line=44 tests=sourceURL interpolated=sourceKind,sourceURL prose=- foreign=sourceKind class=named_interpolated reachable=live queue=31
REJECT_SITES line=49 guard_line=48 tests=containerName interpolated=containerName prose=containerName foreign=- class=named_interpolated reachable=live queue=-
REJECT_SITES line=56 guard_line=55 tests=otherStreamCount interpolated=otherStreamCount,subtitleStreamCount prose=otherStreamCount foreign=subtitleStreamCount class=named_interpolated reachable=live queue=-
REJECT_SITES line=70 guard_line=68 tests=containerName,audioCodecName interpolated=containerName,audioCodecName prose=containerName foreign=- class=named_interpolated reachable=live queue=-
REJECT_SITES line=81 guard_line=79 tests=containerName,audioCodecName interpolated=containerName,audioCodecName prose=containerName foreign=- class=named_interpolated reachable=live queue=-
REJECT_SITES line=85 guard_line=84 tests=videoStreamCount interpolated=videoStreamCount prose=videoStreamCount foreign=- class=named_interpolated reachable=live queue=-
REJECT_SITES line=88 guard_line=87 tests=videoCodecName interpolated=videoCodecName prose=videoCodecName foreign=- class=named_interpolated reachable=live queue=-
FIELDS distinct=7 list=audioCodecName,containerName,otherStreamCount,sourceKind,sourceURL,videoCodecName,videoStreamCount
LABELS labelled_guards=3 declared_order=30,31,31 order_matches=1
CLASSES named_interpolated=8 prose_named=1 unnamed=0
PROSE_NAMED sites=43
PROSE_WORDS containerName=container videoCodecName=video+codec videoStreamCount=video+stream audioStreamCount=audio+stream otherStreamCount=other+stream subtitleStreamCount=subtitle+stream audioCodecName=audio+codec sourceKind=source+kind sourceURL=source+url
DEMUX_POLICY verdict=PASS guards=9 distinct_fields=7 named_interpolated=8 prose_named=1 unnamed_reasons=0 unreachable=0 order_matches_declared=1 declared_order=yes sha256=a056bae2fac96d9aa08e640901629553a05c4906add9fabf5978cbf8aae8e35a
VERDICT_LINE_OK the verdict, the class counts and the prose-named site are the recorded ones
--- arm one: two guards swapped in a copy
PROSE_WORDS containerName=container videoCodecName=video+codec videoStreamCount=video+stream audioStreamCount=audio+stream otherStreamCount=other+stream subtitleStreamCount=subtitle+stream audioCodecName=audio+codec sourceKind=source+kind sourceURL=source+url
DEMUX_POLICY verdict=FAIL guards=9 distinct_fields=7 named_interpolated=8 prose_named=1 unnamed_reasons=0 unreachable=0 order_matches_declared=0 declared_order=yes sha256=daf2f9defd05951834bc48673c9d6b0fe9e6c3315a35c6d5566e9ef58b9926aa
SWAP_ARM_OK a swapped guard order turns the verdict to FAIL, and nothing else about it is wrong
--- arm two: one reason loses its interpolation and keeps its words
REJECT_SITES line=49 guard_line=48 tests=containerName interpolated=- prose=containerName foreign=- class=prose_named reachable=live queue=-
CLASSES named_interpolated=7 prose_named=2 unnamed=0
PROSE_NAMED sites=43,49
DEMUX_POLICY verdict=PASS guards=9 distinct_fields=7 named_interpolated=7 prose_named=2 unnamed_reasons=0 unreachable=0 order_matches_declared=1 declared_order=yes sha256=48b30e1bfb8fe68c04d14e272dcac8be1e94a4ea5565c12050433d228581889d
PROSE_ARM_OK interpolation gone, words kept: prose_named, and the verdict stays PASS
--- arm three: one reason loses both the interpolation and the words
REJECT_SITES line=49 guard_line=48 tests=containerName interpolated=- prose=- foreign=- class=unnamed reachable=live queue=-
CLASSES named_interpolated=7 prose_named=1 unnamed=1
DEMUX_POLICY verdict=FAIL guards=9 distinct_fields=7 named_interpolated=7 prose_named=1 unnamed_reasons=1 unreachable=0 order_matches_declared=1 declared_order=yes sha256=f2e33ff0e2a15af6e740bceee8107fa4c27aea27d3feb642ebd202cee65d6fb9
DROP_ARM_OK a reason that names neither its field nor its words is unnamed, and the verdict is FAIL
```

## What in2 is asked for

Your own audit, in whatever language you like, and your own verdict line in the same form. The interesting part
is not whether the two verdicts agree: it is the row-by-row table, because a disagreement is either a different
reading of one site or a different parse, and the table shows which. The desk's table is above; do not take its
counts as given.

Two things are worth your disagreement if you have it. The prose name is derived mechanically from the parameter
name, so a field whose words do not appear in its reason would be called `unnamed` even if a reader would call it
named, and the mapping line shows exactly which words were looked for. And the class of a site is decided by the
field its own condition tests, so a reason that names a different field is `foreign` rather than named.

## Limits, stated plainly

- The parse is textual. A guard whose condition is built by a helper, or a reason assembled at runtime, would be
  read as naming nothing; this file has neither.
- The order test uses the file's own `Queue` labels, which are comments. A comment can be stale, and then the
  order test is measuring the comment rather than the code. The table prints the labels it found, so a stale one
  is visible.
- Nothing here is compiled, run, or measured against real media. No build is requested and none would help: the
  question is about which string is returned, and that is in the source.

## How to report back

The table, the verdict line with the sha you read, and the three arms' outcomes on your machine. If your class
counts differ, name the line; that is the whole point of the card.
