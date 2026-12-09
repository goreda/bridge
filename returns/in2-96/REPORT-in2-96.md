# in2-96 options table: empty cue versus the latest-start rule (E08 of in2-93). Lab: in2.
Bridge last read 2026-12-09 03:46 UTC (tip dbbdfd7c). Standing queue approval, bridge only, no chat message, no repo writes. No pick (card (d)); goreda decides. Swift 6.0.3 Linux, Swift 6 and 5 (probe outputs identical). Darwin NOT_RUN.
Modules: A and B and C on snapshots/LATEST + returns/in2-89 VTTParser (as in2-93); the tests of in2-83 and in2-89 were run on the in2-94 stack 2 (needs in2-83's schedule) with the same option applied.

## (a) Current rule (option A) EXECUTED
SubtitlePlan.overlay (SubtitlePlan.swift:345-346) and SubtitleSchedule.activeCue (SubtitleSchedule.swift:42-48) pick, among the cues covering t, the one with the LATEST start (overlay: first in track order on ties). They never look at lines. So an empty cue that starts later than a covering text cue wins and the text cue is reported as suppressed (E08: text 0..10, empty 2..4: at t=3 the winner is the empty cue, suppressed=[1]; at 5 the text cue is back). A lone empty cue is a normal winner with lines [].

## Options (b)
| | A: leave as is | B: skip no-line cues in overlay and activeCue | C: refuse the empty cue at load again |
| Change | none | 2 one-line hunks, OPTION-B.diff (schedule :44, plan :345); each alone also forward and reverse cmp equal | reverse in2-89 H3: restore the guard (VTTParser.swift:197), optionC/OPTION-C-reverse-h3.diff |
| E08 viewer sees (t=3) | nothing from the text cue: empty cue wins (E08, E10 at3=2) | the text cue stays on (E08 winner 1, suppressed [], E10 at3=1) | file with an empty payload does not load, no subtitles from it at all |
| Lone empty cue | an empty cue event appears, text "" (E06, E11, E12); presenter likely shows an empty dark label (NOT_RUN, see in2-93) | nothing: overlay .empty, activeCue nil, no producer batch (E06, E11, E12, E13) | the file is refused (E01 missingText) |
| contentID, plan for files that already load | none | none (lines stay in the id; E03 identical) | none for files that load today; files with an empty payload stop loading |
| schedule issues | overlap(2 over 1) reported | still reported (the issue list is not changed) | not applicable |
| plan suppressed list | lists the covered text cue | does not list a skipped empty cue | not applicable |
| in2-83 tests83 (stack 2, -D AFTER) | 41000 activeCue runs 0 differences, caps 0 differences | same output (the generated cues all have a line) | same output |
| in2-89 tests89 (stack 2) | 42 PASS: H1 12, H2 6, H3 6, K 18 | 42 PASS (parser unchanged) | H3 0 of 6 PASS, 6 FAIL (they assert the load); H1 12, H2 6, K 18 PASS |
Test results are the whole-run lines in out/tests83-opt*-s6.txt and out/tests89-opt*-s6.txt (Swift 5 files too).

## (c) Probes EXECUTED
probes93.swift (in2-93, unchanged) on A, B, C: out/probes93-opt{A,B,C}-s{6,5}.txt. A equals the in2-93 output. Under C the probe stops at E01 (the parse refuses, no cue to feed the later rows).

## Caveats
- B keys on lines.isEmpty. A cue whose lines are [""] or only blanks (a payload of spaces) is not skipped and still wins; only a real empty payload is.
- B leaves the issue list reporting an overlap with a cue that can never show. Changing the schedule issues would be a third hunk; not made.
- B changes what a presenter receives for an empty cue (nothing), so the presenter question of in2-93 does not arise under B. Under A it stays open (NOT_RUN, needs macOS).
- Forward application of B: on LATEST files no fuzz or offset; on the stack 2 files hunks succeed with offsets 104 and 5, 0 fuzz. Reverse cmp equal on both.
- NOT_RUN: macOS, any presenter.
