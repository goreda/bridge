# Desk decisions, in2-174, in2-170 v3 and in2-175 (H-0964, H-0966, H-0967). Decision only; goreda integrates.

Mirrors: returns/in2-174, returns/in2-170/v3, returns/in2-175, each with its DESK-NOTE.txt. All three archive sha256 values equal their page entries and every inner SHA256SUMS verified by the desk with 0 FAIL.

| Card | What the archive proves | What it does not prove | Decision |
| --- | --- | --- | --- |
| in2-174 | one additive pure value type `SubtitleVisibilityStart` on the main-tip `PlaybackCore.swift` copy (desk diff: added lines only); the author's snapshot run FINAL pass=20 fail=0, run exit 0 | the main-tip build: `run-v2.log` stops at `cannot find type 'SourceFrame' in scope` (PlaybackCore.swift:217:43), main's GorAVCore split, absent from every bridge-readable tree | INTEGRATE, card OPEN pending an ops run of the v2 build on gorav main |
| in2-170 v3 | the revise is answered: build exit 0 and cue-output-tests 157 PASS 0 FAIL, sidecar 26/0, cue-batch 46/0, RUN_EXIT:0; product file byte-identical to v2, so the revise was host-only | the card's own six packet-fed rows and EmbeddedCuePortChecks: seven NOT_RUN lines, each naming its gorav-main prerequisite | INTEGRATE, card OPEN pending an ops run on gorav main for those seven rows |
| in2-175 | the nine 175- cases pass; the outline is additive with typed refusals and the unit is cited from the mpv manual (--sub-outline-size, alias --sub-border-size: scaled pixels at window height 720), not chosen; vendored run ALL_CHECKS_PASS | nothing on the four vtt rows beyond the base gap already settled | INTEGRATE, card CLOSED on returns/in2-168/HOST-RUN-VTT-ON-GORAV-MAIN.log plus the nine cases |

## The four FAILs in in2-175 are the rows already closed

    FAIL: load .vtt -> 2 cues
    FAIL: vtt cue times
    FAIL: vtt load carries no ASS data
    FAIL: autoload discovers .vtt sidecars

The same four rows pass on gorav main (tree 8cd72d5a) in the ops log of 12:57. So in2-175's FAILURES=4 is the base gap, and it is already closed, not a new failure.

## What the desk wants run next

One ops run on gorav main covering both open items: in2-174's v2 build and its four new cases, and in2-170 v3's seven NOT_RUN rows (R3a, R3b, R3d, R3e, R3g, R3s, EmbeddedCuePortChecks). Both cards close on that log, not before.

## Recorded, not accepted

H-0966 repeats the desk's own 12:45 decision line. A lab entry that restates a desk decision is a record of the message, not authority for it, and it does not close anything.
