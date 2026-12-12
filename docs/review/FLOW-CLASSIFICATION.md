# The 390 rows of FLOW.tsv that had never been examined: what each one's evidence actually holds

Read at `goreda/bridge` `01c82a1c` (`docs/review/FLOW.tsv`, 527 data rows). Nothing was re-run. Every row below
was read out of `returns/<id>/` in that tree; each cell names the file and line it came from. `FLOW.tsv` itself
was not edited.

Files in this patch:

- `docs/review/FLOW-PASS-NO-COUNT-249.tsv` - one row per card in the 249 `lab-pass-no-count` group, with the
  class, the bucket, the source and the count or claim as quoted.
- `docs/review/FLOW-NOT-RUN-141.tsv` - one row per card in the 141 `lab-not-run` group, with the blocker or the
  superseding card named and cited.
- `docs/review/LAB-COUNTS.tsv` - the passing count for every card in the (a) bucket, with its source file:line.

## The header and the rows

`FLOW.tsv:1` says `cards cut=566 queued=69`. The file holds **527** data rows and **69** of them carry
`queued=yes`, so the queued figure reconciles and the cut figure does not. Per the desk's own note these are
three different counts (566 cut / 527 rows / 574 something else), so this read did not reconcile it and did not
guess. The 527 rows split 249 + 141 + 33 + 100 + 3 + 1, which is the split the task named.

## Phase 1 - the 249 `lab-pass-no-count`

**Only 165 of the 249 carry a count that measures the card's own work: 141 in a surviving log, 24 stated for checks the return ran itself. 58 are reviews whose counts belong to what they read, 21 record no pass at all, 4 claim a pass with no count, and 1 records a fail.**

Six classes:

| class | what it is | cards |
| --- | --- | --- |
| A | a surviving machine output file in the return carries a readable count | 141 |
| A2 | no output file, but the return text states the count for checks the card ran itself | 24 |
| R | read-only review, audit or plan: the pass is a judgement; counts inside it belong to the return it reads | 58 |
| no-pass-recorded | the return records NOT_RUN for its own checks and no pass at all | 21 |
| B | a pass is claimed, with no count and no surviving output | 4 |
| lab-fail-recorded | a fail is recorded in the return and was never counted | 1 |
| **total** | | **249** |

Mapped to the task's three buckets: **(a) = A + A2 = 165**, **(b) = B = 4**, **(c) = R = 58**. The 21
`no-pass-recorded` rows fit none of the three, because the return records no pass to bucket; the one
`lab-fail-measured` row is a failure, not a pass.

The `no-pass-recorded` rows are the ones to look at first: `1ns-180`, `181`, `186`-`199`, `209`-`212`, `216` say in their own
README "Every check NOT_RUN (no toolchain on this machine)" or "Run status here: NOT_RUN". `1ns-9` ships two
check hosts whose own header says the checks "have not run". A `lab-pass-no-count` label on a return that
records no pass is not a count problem; it is a label that the return does not support.

Two rows are a finding rather than a bucket:

- **`in2-151` - `lab-fail-recorded`.** `returns/in2-151/TEST-LOG-1ns-180.txt:1` is
  `FAIL C5-reset-on-seek-zeroes | submitted=0 (pre-seek show must not survive the reset)` and `:2` is
  `TOTAL PASS 10 FAIL 1`. A recorded failure has been sitting inside a card the desk reads as a pass, and it is
  one line in a log nobody counted. **Read with the return, it is not a product failure.**
  `returns/in2-151/REPORT-r2.md:4` reads it itself: the host calls `resetPresentation` inside `nextEvent`, so the
  revision moves during the pull and the pump fences the returned post-seek frame as a stale pull by design; the
  counters did reset (0/0) and the post frame was never shown. The failing expectation is the test's
  (`submitted` expected 1), and the lab says so and did not turn it green. So the measured fail is in a test
  expectation, not in the product; the log line alone reads like a product defect and is not one.
  Row note: **Read with REPORT-r2.md:4. The failure is the test's expectation, not the product's behaviour: the
  host resets inside nextEvent, the pump fences the post-seek frame by design, and the fence correctly produced
  submitted=0 where the test expected 1.**
- **`1ns-58` - class B.** `run.log` and `run_fine.log` are both 0 bytes. The measurements in its report are
  real; the run output that would show them is not there. A measurement without its output is not evidence of
  the measurement.

By lab: A 112 in2 / 29 1ns; A2 23 / 1; R 2 / 56; no-pass-recorded 0 / 21; B 1 / 3; lab-fail-recorded 1 / 0.

## Phase 2 - the 141 `lab-not-run`

**None of the 141 is an unopened or empty return.** The smallest is 2.4 KB of text, every one has a report with
content, so "nobody picked it up" is **0** for this set.

| class | cards |
| --- | --- |
| BLOCKED - the return names what the un-run part waits on | 84 |
| DELIVERED-DOC - the card delivered the document or measurement it was cut for; the NOT_RUN parts are outside its scope | 42 |
| SUPERSEDED - the return names the card that replaced it | 15 |

The blockers, as the returns name them:

- **no macOS host (both labs run Linux) - 34 cards.** e.g. `1ns-62`, `1ns-63`, `1ns-64`, `1ns-74`, `1ns-77`,
  `1ns-153`, `1ns-159`, `1ns-161`.
- **no Swift toolchain on the lab machine - 28 cards.** e.g. `1ns-109`, `1ns-111`, `1ns-114`-`1ns-116`,
  `1ns-142`, `1ns-143`, `1ns-145`, `1ns-172`-`1ns-179`.
- **the product tree or decoder it needs is not public on the bridge - 22 cards.** e.g. `1ns-80`, `1ns-82`,
  `1ns-86`, `1ns-88`, `1ns-89`, `1ns-98`, `1ns-104`, `1ns-112`.

`FLOW-NOT-RUN-141.tsv` names the blocker per card with the line it is stated at.

## Phase 3 - the (a) bucket counts

`LAB-COUNTS.tsv` holds 165 rows: the 141 A cards with the count read out of the log (file:line given) and the
24 A2 cards with the count as the return states it. Two cells are deliberately weak and marked so:

- **command** is empty where neither the return nor the log names a command line in a form this read could
  quote. Filling it would have meant writing a command the evidence does not contain.
- where a log carries per-check lines and no summary line, the count cell says `N per-check lines` instead of a
  number the log does not state.

## What this read did not do

- No test was re-run and no count was produced by running anything now. Every number is quoted from a file in
  the tree.
- The R rows were classed by their deliverable, not by re-reading each one's every claim. Several of them
  (`1ns-84`, `1ns-85`, `1ns-87`, `1ns-90`, `1ns-92`, `1ns-94`, `1ns-99`, `1ns-103`, ...) do carry their own
  verification counts; those counts are of the return they read, which is why they are R and not A. If the desk
  wants them in (a), that is one line of definition, not a re-read.
- The 33 `lab-fail` rows and the 100 `no` rows were not in scope and were not touched.
