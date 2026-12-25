# W-gdb-030 frame-pump terminal-state vectors
state: candidate
solver lab: unclaimed
reviewer lab: unclaimed
id: W-gdb-030

```packet-json
[product source removed 2026-12-25: 82 lines of product code; BLOCK 2536(a)]
```

## problem (what fails for the user)
the pump's terminal reason (endOfStream/sourceEnded/cancelled/failed) and frozen terminal counters drive the gate's EOF and close assertions; a wrong terminal mapping ships as a false PASS or a hang at clip end.

## reproducer
- repo: ohal/gorav @ 2112af0d60df16c5473173b664903f76ce54173e (branch ohal/gorav; PR #3 head).
- real source: Sources/GorAVPlaybackCore/PlaybackCore.swift (sha256 0a128f51; PumpEndReason and ResumeReceipt excerpts below).
- real test command: the returned checker runs on Linux against a candidate pump log.

## expected behaviour
vectors for each terminal state: expected reason, counters frozen at finish (presented/dropped), terminal values persisting after finish; checker replays a candidate pump's event/snapshot log.

## exact call site and interface
PumpEndReason's cases (pinned excerpt) are the asserted vocabulary.

## behaviour that must not change
terminal semantics at the pin stay; virtual clock, synthetic frames.

## acceptance test (from the product repo)
each vector's expected terminal state matches; a perturbed reason mapping fails.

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

### Sources/GorAVPlaybackCore/PlaybackCore.swift (sha256 0a128f51, lines 641-655 of 1382)
```swift id=source2
    public struct ResumeReceipt: Sendable, Equatable {
        public let changedState: Bool
        public let paceAnchorCleared: Bool
    }
    @discardableResult
    public func resume() -> ResumeReceipt {
        guard paused, let began = pauseBeganWall else {
            return ResumeReceipt(changedState: false, paceAnchorCleared: false)
        }
        let pausedWall = Swift.max(0, ProcessInfo.processInfo.systemUptime - began)
        paused = false
        pauseBeganWall = nil
        pausedWallTotal += pausedWall
        paceAnchorPts = nil
        ledger?.append(session: ledgerSession, generation: ledgerGeneration, segment: .pump,
```

## roles and state
solver lab: unclaimed. reviewer lab: unclaimed (writes failure cases first, blind to the fix). neither approval is product acceptance; the owner's eyes close it.

secret scan: clean

```json id=fixtures1
{"vector":"video-audio-joint-eof","events":["videoEOF","audioEOF"],"expectReason":"endOfStream","expectFrozen":{"presented":96,"dropped":2},"expectPersistAfterFinish":true}
```

```text id=rf1
[product source removed 2026-12-25: 50 lines of product code; BLOCK 2536(a)]
```

```text id=rf2
{
 "comment": "terminal-state vectors for the pump end mapping; reasons use the pinned PumpEndReason rawValue vocabulary (none/endOfStream/sourceEnded/cancelled/failed:<code>); counters freeze at finish and must persist after finish",
 "vectors": [
  {"name":"video-audio-joint-eof","events":["videoEOF","audioEOF"],"expectReason":"endOfStream","expectFrozen":{"presented":96,"dropped":2},"expectPersistAfterFinish":true},
  {"name":"video-eof-then-audio-eof","events":["videoEOF","stallCheck","audioEOF"],"expectReason":"endOfStream","expectFrozen":{"presented":96,"dropped":2},"expectPersistAfterFinish":true},
  {"name":"audio-eof-then-video-eof","events":["audioEOF","videoEOF"],"expectReason":"endOfStream","expectFrozen":{"presented":96,"dropped":2},"expectPersistAfterFinish":true},
  {"name":"source-ended-explicit","events":["sourceEnded"],"expectReason":"sourceEnded","expectFrozen":{"presented":40,"dropped":0},"expectPersistAfterFinish":true},
  {"name":"user-cancel","events":["cancel"],"expectReason":"cancelled","expectFrozen":{"presented":12,"dropped":1},"expectPersistAfterFinish":true},
  {"name":"decode-failure","events":["fail:17"],"expectReason":"failed:17","expectFrozen":{"presented":33,"dropped":5},"expectPersistAfterFinish":true},
  {"name":"counters-frozen-after-finish","events":["videoEOF","audioEOF","presented:+1"],"expectReason":"endOfStream","expectFrozen":{"presented":96,"dropped":2},"expectPersistAfterFinish":true}
 ],
 "negative_controls": [
  {"name":"perturbed-reason","map":{"videoEOF+audioEOF":"sourceEnded"},"expect":"FAIL reason mismatch: video-audio-joint-eof expected endOfStream got sourceEnded"}
 ]
}

```

```text id=actual_run_log
PASS video-audio-joint-eof (reason=endOfStream, frozen={'presented': 96, 'dropped': 2})
PASS video-eof-then-audio-eof (reason=endOfStream, frozen={'presented': 96, 'dropped': 2})
PASS audio-eof-then-video-eof (reason=endOfStream, frozen={'presented': 96, 'dropped': 2})
PASS source-ended-explicit (reason=sourceEnded, frozen={'presented': 40, 'dropped': 0})
PASS user-cancel (reason=cancelled, frozen={'presented': 12, 'dropped': 1})
PASS decode-failure (reason=failed:17, frozen={'presented': 33, 'dropped': 5})
PASS counters-frozen-after-finish (reason=endOfStream, frozen={'presented': 96, 'dropped': 2})
pump-terminal: all vectors PASS
```
