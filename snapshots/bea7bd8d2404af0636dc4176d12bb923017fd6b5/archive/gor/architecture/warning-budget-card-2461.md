# Warning budget, card 2461: the class rule and the accepted list

State: the rule is the record. The accepted list below is derived from it, not chosen by hand, so a
future reader can rebuild both the list and the numbers from any receipt's warning log.

## The rule

A warning **class** is the warning message with

- every quoted symbol replaced by `X` (`'tracks(withMediaType:)'` -> `'X'`),
- every number replaced by `N` (macOS versions, line numbers, counts),
- whitespace collapsed to one space and trimmed.

A moved line, a renamed local or a new SDK version therefore does not create a class; a new *kind* of
diagnostic does. `accepted` is the number of classes in this list, `counted_classes` is how many classes
the receipt carries that the list does not name, and `baseline_raw` is the raw `warning:` line budget.

Verdict line printed by `tools/gorav-warning-budget.sh`:

```
WARNINGS baseline_classes=19 baseline_raw=68 status=ok|exceeds compared=counted counted_classes=N accepted=19 card=2461
```

`status=exceeds` (exit 1) when the raw count passes `baseline_raw` **or** `counted_classes > 0`, so an
unlisted class is a red step even when the total count is unchanged.

## Measured 2026-12-17, receipt d6edb7cbf0ee (mac compile receipt 50015310825)

- raw `warning:` lines: **68**, distinct messages: 41, files: 16
- classes: **19** (all accepted), counted_classes: 0, status: ok
- per file (raw): LibmpvSource.swift 23, Source.swift 12, Depth.swift 5, UI.swift 4, Gorav.swift 4,
  Render.swift 4, Session.swift 3, Prepare.swift 2, VR.swift 2, Torrent.swift 1, MenuActions.swift 1,
  GorEffects.swift 1, Music.swift 1, and three test files with 5 between them.
- one synthetic unlisted class added to the same log: counted_classes=1, status=exceeds, exit 1.

## The 19 accepted classes, with their counts in that receipt

| n | class |
|---:|---|
| 23 | `'X' was deprecated in macOS N: OpenGL API deprecated. (Define GL_SILENCE_DEPRECATION to silence these warnings)` |
| 9 | `'X' was deprecated in macOS N: Use loadTracks(withMediaType:) instead` |
| 4 | `'X' was deprecated in macOS N: Use load(.duration) instead` |
| 4 | `'X' was deprecated in macOS N: Use load(.formatDescriptions) instead` |
| 3 | `'X' was deprecated in macOS N: Use load(.naturalSize) instead` |
| 2 | `'X' was deprecated in macOS N: Use load(.preferredTransform) instead` |
| 2 | `'X' was deprecated in macOS N: Use load(.timeRange) instead` |
| 1 | `'X' was deprecated in macOS N: Use load(.canProvideSampleCursors) instead` |
| 1 | `'X' was deprecated in macOS N: Use load(.minFrameDuration) instead` |
| 1 | `'X' was deprecated in macOS N: Use load(.nominalFrameRate) instead` |
| 4 | `no 'X' operations occur within 'X' expression` |
| 4 | `variable 'X' was never mutated; consider changing to 'X' constant` |
| 2 | `call to method 'X' in closure requires explicit use of 'X' to make capture semantics explicit; this is an error in the Swift N language mode` |
| 2 | `reference to property 'X' in closure requires explicit use of 'X' to make capture semantics explicit; this is an error in the Swift N language mode` |
| 2 | `immutable value 'X' was never used; consider replacing with 'X' or removing it` |
| 1 | `conditional cast from 'X' to 'X' always succeeds` |
| 1 | `conditional downcast from 'X' to 'X' is equivalent to an implicit conversion to an optional 'X'` |
| 1 | `implicit capture of 'X' requires that 'X' (aka 'X') conforms to 'X'; this is an error in the Swift N language mode` |
| 1 | `no calls to throwing functions occur within 'X' expression` |

## Why this replaced a hand list

An earlier card carried a hand-written list of 26 classes that never reached this tree. A hand list
answers "what did someone write down"; the rule answers "what does this tree produce", and the two
disagree the moment the SDK or the sources move. The number here is the rule's output and is rebuilt
from any receipt's log in one command:

```
tools/gorav-warning-budget.sh . <path-to-warnings-*.txt>
```

## The +63 attribution (the hotfix window this card was opened for)

Two numbers are easy to confuse here, so both are written down with the receipt they came from.

**The +63 is against the ceiling, not against the previous receipt.** The delivery branch printed 2982
raw `warning:` rows against a 2919-row ceiling, +63 over. Per surface, in ROWS, measured by Ops on that
hotfix's build log (card 2461 description; not re-measured here, this tree carries no build log):

| surface | earlier receipt | that hotfix | delta |
| --- | ---: | ---: | ---: |
| `Sources/gor` (product) | 2244 | 2244 | **0** |
| `Packages/gorav` | 14 | 138 | +124 |
| linker / other | 7 | 136 | +129 |

The 'earlier receipt' column is a receipt that did not compile the gorav package targets at all, which is
exactly why the next two rows move. The product surface did not move. The growth is the widened scope: that hotfix compiled the
gorav package targets for the first time, so a surface that was almost empty (14 rows) now carries a
real package's warnings, and the linker/other rows appear with it. A regression in the product would
have shown up in the first row; it did not.

**Rows move with the build plan, so the budget counts DISTINCT warnings.** On receipt 49373290638 the
same log held 1,361 file:line rows and 1,368 rendered annotation echoes for 83 distinct warnings: the
product surface read 2244 rows because it was counted twice per warning (the row, then the compiler's
rendered ` | ` echo of the same warning) and once per compilation unit that compiles the file. Distinct, that receipt is
product 70, packages 2, linker 0, other 11 -> 83. Receipt 49352961418 (661 build units) gives the same
product 70 and other 11 and differs only on packages (59 there, 2 here), because a cold build recompiles
the gorav package targets and a warm one does not. That is why the packages ceiling is the cold number
and the other three are shared.

## The two budgets, and which one blocks

| budget | lives in | counts | prints |
| --- | --- | --- | --- |
| classes | `tools/gorav-warning-budget.sh` + `tools/gorav-warning-baseline.txt` | warning CLASSES by the rule above, against `baseline_raw=68` and an accepted list of 19 | `WARNINGS baseline_classes=19 baseline_raw=68 status=ok\|exceeds compared=counted counted_classes=N accepted=19 card=2461` |
| surfaces | the Warning budget step in `.github/workflows/mac-compile.yml` | DISTINCT warnings per surface against the ceilings below | `WARNINGS surface=... rows=.. distinct=.. ceiling=..`, then `WARNINGS cold_start=.. build_units=..`, then `WARN: +N, over=.., distinct=.., rows=.., cold_start=.., build_units=.., card todo-01M9TXWB3T02KH1GTR92XEEEAZ` |

Per-surface ceilings the surface budget enforces (distinct; `packages` is the cold-build number):

| product | packages | linker | other | total |
| ---: | ---: | ---: | ---: | ---: |
| 70 | 59 | 0 | 11 | 140 |

The ceiling blocks from this delivery onward: any surface one over its ceiling prints
`WARN: +N, over=<surface>+N, ...` and the step exits 1. The overshoot is summed per surface, never on
the total, so a surface that gains one cannot hide behind another that loses one.

## What was verified in this tree (2026-12-17, ad88e27a)

Run here, on synthetic logs, with the surface counter and the overshoot `awk` taken from the workflow
itself - no compiler involved:

- a log at exactly the ceilings (70/59/0/11 distinct) -> `add=0 over=-`: no `WARN: +N`, the step does not exit 1.
- one extra distinct product warning -> `add=1 over=product+1`: `WARN: +1, over=product+1, ...` and exit 1.
- one extra product and two extra other -> `add=3 over=product+1,other+2`: summed, both named, neither cancels.

And in the workflow, on the delivery tree: the `WARN:` line carries the real card id
(`card todo-01M9TXWB3T02KH1GTR92XEEEAZ`), and `WARNINGS cold_start=.. build_units=..` is printed and
written to the run summary on every receipt, so a reader never has to ask which build plan a number came
from. The receipt that settles item (4) end to end is the next delivery's own `WARN:` line.
