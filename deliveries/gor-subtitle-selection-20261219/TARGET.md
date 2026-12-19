# Delivery: subtitle selection test for gor's own gate

**Target path in the gor tree:** `Tests/SubtitleSelection/selection-rule-test.py`
**Runs with:** `python3 Tests/SubtitleSelection/selection-rule-test.py` (standard library only, no swiftc)
**Exit:** 0 on `ALL_CHECKS_PASS n=22`, 1 on `CHECKS_FAILED n=<count>`

What it pins, from the two functions that decide it - `SubtitleSchedule.activeCue(at:)` and
`SubtitlePlan.overlay(at:surfaceIsHDR:)`:

- the latest-starting cue covering the read point wins;
- the rest are named in `suppressedCueIndices`;
- equal starts resolve to the cue first in track order;
- nothing is stacked or merged;
- a zero-length cue neither covers nor suppresses;
- past the last cue the answer is empty.

The twelve cases come from the 1ns harness packet `1ns-harness-13`, with their names kept.

The red arm is part of the file, not a claim in prose: every run replays the corpus under the
flipped tie (last-in-track) and fails if that replay does not go fully red. A test of the test.

The header states the limit plainly, and the limit is the lab's own caveat: this reads the source
shape of the two functions and applies their decision rule to a corpus. It does not run the
renderer, does not compile Swift, and does not observe a presented frame.

Provenance: `1ns-harness-13` (packet `packets/dia-20261219-1050/1ns-harness-13`), the 1ns lab's
run at n=14, and the desk's cut. The corpus is the lab's; the shape checks are the desk's.
