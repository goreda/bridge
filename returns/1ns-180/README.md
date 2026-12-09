# 1ns-180 return: test-first host for pump submitted/refusal counters (lab 1ns)

Tree used: snapshots/gorav-d323efd57a8056eadac9c5e96ed59cda2453168a (d323efd5).
Target: pump-counter-tests (Package.diff adds it next to seek-pacing-tests, GorAVPlaybackCore only, Linux).
Every check NOT_RUN: no toolchain on this machine; in2 compiles and runs. Written from the public sources and returns/in2-139, in2-145.

Names in2-151 must add (README flag per the card): `liveSubmittedCount` and `liveRefusalCount`,
`public private(set)` on FramePump beside livePresentedCount (Sources/GorAVPlaybackCore/PlaybackCore.swift:609).
Semantics the checks pin: submitted counts a sink show the sink accepted; refusal counts a refused show;
a refused frame is never in submitted; both reset in resetPresentation and start at 0.

Check -> product file:line each check reads:
- C1 open-zero: actor FramePump, PlaybackCore.swift:604; counter family :609-640.
- C2 accepted: sink.show call :1290, accepted bump :1292 (stats.shown, livePresentedCount).
- C3 refused: refusal branch :1300-1306 (stats.fencedShows :1301).
- C4 mixed: both paths, same lines.
- C5 reset on seek: resetPresentation :899; the reset insertion point is before its `return true`.
  Note: the existing live counters do NOT reset there today (in2-139 reads them cumulatively with a
  baseline); the zeroing of the two new counters is in2-151's add.
- C6/C6b landing: fenced instrumentation :1304-1305 (liveSeekLandingFencedShows/SinkFalse),
  accepted landing bump :1292; landing anchor path :1293-1298.
- C7 readable without blocking: actor var read, same pattern as livePresentedCount doc :605-609
  ("Read any time"); the host reads while the pump is parked inside nextEvent.
Existing PumpStats fields unchanged: PumpStats :571-602 (shown/dropped/fencedShows docs).

Done shape per the card: main.swift (check(name, ok) lines, TOTAL line), Package.diff, this README.
A failing check names either a product defect or a test defect; in2 says which.
Public web only, no push, no held files touched, no audio, no credentials.
