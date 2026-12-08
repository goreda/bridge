# REPORT 1ns-101: sidecar SRT with a repeated index. Read only; every claim is a text-level read (EXECUTED greps/reads; behaviour NOT_RUN, prerequisite a Swift run). Base: bridge main 33d46744, card sha256 6b05a0deae70690e (matches). File refs: a8153e1a copies; SubtitleCueDelivery.swift c0def67c is identical at LATEST/gorav, and SRTTests.swift 1ee9b6b6 is identical in both trees.

Fixture (invented): two blocks, both indexed 7: "7 / 00:00:01,000 --> 00:00:02,000 / A" then "7 / 00:00:05,000 --> 00:00:06,000 / B", blank line between.

## (a) Trace (text-level)
- SRTParser.swift: :44 isPositiveInt accepts "7" both times; :45 index = Int(lines[i]) takes the file's own number; :59 appends each cue in file order. No uniqueness check anywhere in :36-62, and the docstring :11-15 documents this: "monotonic sequence is NOT required (accepted deviation: file order is preserved...)". Both cues parse, indices 7 and 7.
- SubtitleTrack.swift:48-49: .srt loads the cues as parsed, order and indices untouched. SubtitleSidecarSession.swift:90-94: the guards pass (format srt, no styles), controller.selectPrimary(track) at :94; SubtitleController.swift:39-42 builds the schedule and the track contentID. The schedule reports no issue: the intervals neither overlap nor run out of order, so nothing surfaces the duplicate index.
- Sample at t = 1.5: activeCueIdentity (SubtitleController.swift:95-98) = (tid, 7) for cue A; SubtitleCueOutput.swift:71-79: was nil, so one appeared(primary, (tid,7), A). SubtitleCueDelivery.swift:78-80: consumer shows A.
- Sample at t = 5.5: active cue is now B, but its identity is also (tid, 7). SubtitleCueOutput.swift:72 (guard now != was) sees no change and emits NOTHING (:83 steady). No disappeared, no appeared. The consumer is never told; it keeps showing A through B's whole window.
- Sample at t = 7.0 (both over): now nil != was (tid,7), so one disappeared(primary, (tid,7)) at :73-75; SubtitleCueDelivery.swift:82 clears (identity equality holds).
- Viewer sees: "A" from 1.0 to 7.0, stale through B's window; "B" never appears; blank after 7.0. Emitted: appeared A, one disappeared at the end. Cleared: the slot, once, at 7.0. If the two cues overlapped instead, activeCue (:128-134) would pick the later-starting one but the same (tid,7) == (tid,7) guard at :72 would still suppress every transition: whichever cue appeared first stays to the end.

## (b) Public tests pinning a repeated index: NONE (EXECUTED greps)
- SRTTests.swift (1ee9b6b6): p-series parses normal indices (p1 checks index 1 and 2); n-series refuses malformed input (n1 single-dash arrow, n2 zero-length cue, n3 dot millisecond separator, n4 non-numeric index, n5 cue without text, n6 empty document, n7 text where the timing line must be, n8 whitespace-only text). No repeated-index and no out-of-order-index case.
- SubtitleTrackTests.swift: synthetic cues carry index 1 and 2 (:75 region); no repeat.
- SubtitleControllerTests.swift:81 "C1 same index, different content id across tracks" pins the same cueIndex across DIFFERENT tracks (separated by trackContentID); it does not cover two cues with one index in ONE track.
- The in2-65 decoder tests feed one-cue packets (index always 1); nothing repeats an index within a track.

## (c) Smallest pinning test shape (no code)
Input: the two-block fixture above, driven through SRTParser.parse (or SubtitleTrack.load) into SubtitleController.selectPrimary and one SubtitleCueOutput, sampled at t = 1.5, 5.5, 7.0. Expected events are the decision: pin the CURRENT behaviour (appeared A; nothing at 5.5; one disappeared at 7.0, B never shown), or pin a refusal (duplicate index rejected at SRTParser.swift:44, changing the documented deviation at :11-15), or pin renumbering on load (:45/:59). The expected result is goreda's call; the card says so and the :11-15 deviation was adopted by design.
