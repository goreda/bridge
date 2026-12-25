# W-gdb-034 end-of-stream signaling vectors
state: candidate
solver lab: unclaimed
reviewer lab: unclaimed
id: W-gdb-034

```packet-json
[product source removed 2026-12-25: 78 lines of product code; BLOCK 2536(a)]
```

## problem (what fails for the user)
EOS must signal exactly once, at true end, with the typed reason; early EOS (during pause) or late/duplicated EOS shows as a truncated clip or a stuck-at-end player.

## reproducer
- repo: ohal/gorav @ 2112af0d60df16c5473173b664903f76ce54173e (branch ohal/gorav; PR #3 head).
- real source: Sources/GorAVPlaybackCore/PlaybackCore.swift (sha256 0a128f51; PumpEndReason excerpt below).
- real test command: the returned checker runs on Linux against a candidate pipeline log.

## expected behaviour
EOS event-ordering vectors: video-only EOF, audio-only EOF, joint EOF, late packets after one stream's EOF, EOF during pause (must not signal early), EOF exactly at a seek target; expected event sequences with typed reasons.

## exact call site and interface
PumpEndReason.endOfStream + the session's ended(reason:) vocabulary (pinned excerpt and pin) are asserted.

## pinned ABI decisions (integrator, 2026-11-15; ended(reason:) interface)
the session's terminal event is the typed enum case .ended(reason: String) on the session event sink (GorAVEmbeddedSession.swift, same pin; onEvent?(.ended(reason:))). reason strings at the pin are EXACTLY: "eof" (PumpEndReason.endOfStream), "sourceEnded", "windowClosed" (cancelled with the window closed), "cancelled" (any other cancel). mapping at the pin (session pump-end switch): .endOfStream -> "eof"; .sourceEnded -> "sourceEnded"; .cancelled + windowClosed -> "windowClosed"; .cancelled -> "cancelled"; failures ride their typed code path, not a bare string guess. EOS vectors assert these exact strings, in order, exactly one terminal event per pump run.

## behaviour that must not change
the typed-reason vocabulary stays; synthetic streams only.

## acceptance test (from the product repo)
each vector's expected event sequence matches; a seeded early EOS fails.

## pinned excerpts (gorav-src @ 2112af0d60df16c5473173b664903f76ce54173e)
### Sources/GorAVPlaybackCore/PlaybackCore.swift (sha256 0a128f51, lines 233-245 of 1382)
```swift id=source1
public enum PumpEndReason: Sendable, Equatable {
    case none            // pre-finalization only; impossible after run()
    case endOfStream
    case sourceEnded
    case cancelled
    case failed(Int32)
    public var rawValue: String {
        switch self {
        case .none: return "none"
        case .endOfStream: return "endOfStream"
        case .sourceEnded: return "sourceEnded"
        case .cancelled: return "cancelled"
        case .failed(let c): return "failed:\(c)"
```

## roles and state
solver lab: unclaimed. reviewer lab: unclaimed (writes failure cases first, blind to the fix). neither approval is product acceptance; the owner's eyes close it.

secret scan: clean

```json id=fixtures1
{"vector":"eof-during-pause","events":["pause","videoEOF","audioEOF","resume","trueEOF"],"expect":["<no ended before trueEOF>","ended(eof)"]}
```

```text id=rf1
[product source removed 2026-12-25: 77 lines of product code; BLOCK 2536(a)]
```

```text id=rf2
[
{
"vector": "video-only-eof",
"streams": [
"video"
],
"events": [
"videoPacket",
"videoPacket",
"videoEOF",
"trueEOF"
],
"expect": [
[
3,
"eof"
]
],
"duration": 10.0
},
{
"vector": "audio-only-eof",
"streams": [
"audio"
],
"events": [
"audioPacket",
"audioEOF",
"trueEOF"
],
"expect": [
[
2,
"eof"
]
],
"duration": 10.0
},
{
"vector": "joint-eof",
"streams": [
"video",
"audio"
],
"events": [
"videoPacket",
"audioPacket",
"videoEOF",
"audioEOF",
"trueEOF"
],
"expect": [
[
4,
"eof"
]
],
"duration": 10.0
},
{
"vector": "one-stream-eof-not-terminal",
"streams": [
"video",
"audio"
],
"events": [
"videoEOF",
"audioPacket",
"audioPacket",
"audioEOF",
"trueEOF"
],
"expect": [
[
4,
"eof"
]
],
"duration": 10.0
},
{
"vector": "late-packets-after-one-eof",
"streams": [
"video",
"audio"
],
"events": [
"videoEOF",
"videoPacket",
"audioPacket",
"audioEOF",
"videoPacket",
"trueEOF",
"audioPacket"
],
"expect": [
[
5,
"eof"
]
],
"duration": 10.0
},
{
"vector": "eof-during-pause",
"streams": [
"video",
"audio"
],
"events": [
"pause",
"videoEOF",
"audioEOF",
"resume",
"trueEOF"
],
"expect": [
[
4,
"eof"
]
],
"duration": 10.0
},
{
"vector": "trueEOF-while-paused-deferred-to-resume",
"streams": [
"video",
"audio"
],
"events": [
"videoEOF",
"audioEOF",
"pause",
"trueEOF",
"resume"
],
"expect": [
[
4,
"eof"
]
],
"duration": 10.0
},
{
"vector": "seek-before-eof-terminates",
"streams": [
"video",
"audio"
],
"events": [
"videoPacket",
"seek:10.0",
"videoEOF",
"audioEOF",
"trueEOF"
],
"expect": [
[
4,
"eof"
]
],
"duration": 10.0
},
{
"vector": "seek-after-eof-resets-streams",
"streams": [
"video"
],
"events": [
"videoEOF",
"seek:0.0",
"videoPacket",
"trueEOF",
"videoEOF",
"trueEOF"
],
"expect": [
[
5,
"eof"
]
],
"duration": 10.0
},
{
"vector": "source-ended",
"streams": [
"video",
"audio"
],
"events": [
"videoPacket",
"sourceEnded",
"audioPacket",
"trueEOF"
],
"expect": [
[
1,
"sourceEnded"
]
],
"duration": 10.0
},
{
"vector": "cancel-window-closed",
"streams": [
"video"
],
"events": [
"videoPacket",
"cancel:windowClosed",
"videoEOF",
"trueEOF"
],
"expect": [
[
1,
"windowClosed"
]
],
"duration": 10.0
},
{
"vector": "cancel-other",
"streams": [
"video"
],
"events": [
"videoPacket",
"cancel",
"trueEOF"
],
"expect": [
[
1,
"cancelled"
]
],
"duration": 10.0
},
{
"vector": "cancel-then-source-ended-single-terminal",
"streams": [
"video"
],
"events": [
"cancel",
"sourceEnded",
"cancel:windowClosed"
],
"expect": [
[
0,
"cancelled"
]
],
"duration": 10.0
},
{
"vector": "early-trueEOF-before-all-streams-ignored",
"streams": [
"video",
"audio"
],
"events": [
"videoEOF",
"trueEOF",
"audioEOF",
"trueEOF"
],
"expect": [
[
3,
"eof"
]
],
"duration": 10.0
},
{
"vector": "eof-exactly-at-seek-target",
"duration": 10.0,
"streams": [
"video",
"audio"
],
"events": [
"videoPacket",
"seek:10.0",
"trueEOF"
],
"expect": [
[
2,
"eof"
]
]
},
{
"vector": "seek-to-target-at-duration-then-explicit-eofs",
"duration": 10.0,
"streams": [
"video",
"audio"
],
"events": [
"seek:10.0",
"videoEOF",
"audioEOF",
"trueEOF",
"videoPacket"
],
"expect": [
[
3,
"eof"
]
]
},
{
"vector": "seek-just-before-target-not-eof",
"duration": 10.0,
"streams": [
"video",
"audio"
],
"events": [
"seek:9.5",
"trueEOF",
"videoPacket",
"videoEOF",
"audioEOF",
"trueEOF"
],
"expect": [
[
5,
"eof"
]
]
},
{
"vector": "eof-at-seek-target-while-paused-deferred",
"duration": 10.0,
"streams": [
"video"
],
"events": [
"pause",
"seek:10.0",
"trueEOF",
"resume"
],
"expect": [
[
3,
"eof"
]
]
}
]
```

```text id=actual_run_log
negative control early: detected (fails as required)
negative control pause: detected (fails as required)
negative control dup: detected (fails as required)
negative control reason: detected (fails as required)
eos-vectors: all vectors PASS
```
