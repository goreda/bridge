# W-gdb-025 audio ring-buffer seek-reset model + property tests
state: candidate
solver lab: unclaimed
reviewer lab: unclaimed
id: W-gdb-025

```packet-json
[product source removed 2026-12-25: 109 lines of product code; BLOCK 2536(a)]
```

## problem (what fails for the user)
the audio ring (SPSC) and the sink's pause-silence contract carry seek generations and counters; without a portable model + property tests over randomized op sequences, a fencing regression (stale-generation write accepted) ships as a post-seek audio pop or bleed.

## reproducer
- repo: ohal/gorav @ 2112af0d60df16c5473173b664903f76ce54173e (branch ohal/gorav; PR #3 head).
- real source: Sources/GorAVPlaybackCore/SPSC.swift (sha256 fcba3646; ring excerpt below) and Sources/GorAVMacShell/AudioUnitSink.swift (sha256 22cb8c69; pause-contract excerpt below).
- real test command: the returned model runs on Linux; existing seek-ring-reset/audio suites stay green.

## expected behaviour
a portable ring model with seek generations (reset fencing, underrun accounting, pause-silence counters, resume re-arm) plus property tests over randomized push/reset/pause/resume/read sequences asserting counter invariants and fence honesty; deterministic seeds.

## exact call site and interface
the ring's push/reset/read semantics and the sink's silence-counter contract (pinned excerpts) define the model's vocabulary.

## pinned ABI decisions (integrator, 2026-11-15; push/reset fence ABI)
- public func SPSCPCMRing.push(_ pcm: UnsafeBufferPointer<UInt8>) -> (admittedFrames: UInt64, droppedFrames: UInt64, droppedTailBytes: UInt64) (SPSC.swift, same pin); PCMRingReceipt carries the same accounting fields
- reset fencing: resetForNewGeneration() clears per-generation state; a write tagged with an old generation after the bump is fenced - RTEvent.Kind.staleFenced (= 3) is the typed witness; RTEvent { kind, generation: UInt64 (session generation AT POST TIME), tEvent: Double, payload: .frames(UInt64) | .bytes(UInt64) }
- AdmissionCell (LOCAL payload lifetime fence, no provider-quiescence claim): enter() -> Bool, exit(), retire() -> UInt64, readers: UInt64, isRetired: Bool; payload zeroed BEFORE any reset/reuse/dispose
- AtomicU64: load/store/fetchAdd/compareExchange - the counter primitives the model mirrors
property invariants the model asserts: admitted + dropped == offered per push; a stale-generation push is fenced (staleFenced, never admitted); underrun accounting matches underrunStart/underrunEnd events.

## behaviour that must not change
the pause contract (callbacks continue rendering intentional silence) is preserved exactly; no audio-device claim.

## acceptance test (from the product repo)
property tests PASS on Linux across seeds; a seeded stale-generation write is caught (negative control shown).

## pinned excerpts (gorav-src @ 2112af0d60df16c5473173b664903f76ce54173e)
### Sources/GorAVPlaybackCore/SPSC.swift (sha256 fcba3646, lines 260-290 of 333)
```swift id=source1
[product source removed 2026-12-25: 31 lines of product code; BLOCK 2536(a)]
```

### Sources/GorAVMacShell/AudioUnitSink.swift (sha256 22cb8c69, lines 634-678 of 1284)
```swift id=source2
[product source removed 2026-12-25: 43 lines of product code; BLOCK 2536(a)]
```

## roles and state
solver lab: unclaimed. reviewer lab: unclaimed (writes failure cases first, blind to the fix). neither approval is product acceptance; the owner's eyes close it.

secret scan: clean

```json id=fixtures1
{"seed":42,"ops":[{"push":{"frames":480}},{"resetForNewGeneration":{}},{"push":{"frames":480,"generation":"stale"},"expect":"staleFenced"},{"read":{"frames":480}}],"expectReceipts":[{"admitted":480,"dropped":0},{"admitted":0,"fenced":true}]}
```

## repair note (arch-196x item 4)
test.command corrected to `swift run --package-path kits/ring-model ring-model-tests` (the vendored kit is a nested Swift package; decision via main). inline files: kits/ring-model text sources + its Package.swift from gorav main (arch-196s disposition 10/15); README.md and the checked-in binary not inlined.

```text id=rf1
// swift-tools-version:5.9
import PackageDescription
let package = Package(
    name: "ring-model",
    targets: [
        .target(name: "RingModel", path: "Sources/RingModel"),
        .executableTarget(name: "ring-model-tests", dependencies: ["RingModel"], path: "Sources/ring-model-tests"),
    ]
)

```

[product code block removed here - block 2537 item 3, 2026-12-25: this code is product source and travels
as a SOURCE PACKET <project>@<sha12> over i2i, not on this page (2536 item 4)]

[product code block removed here - block 2537 item 3, 2026-12-25: this code is product source and travels
as a SOURCE PACKET <project>@<sha12> over i2i, not on this page (2536 item 4)]

```text id=rf7
[product source removed 2026-12-25: 146 lines of product code; BLOCK 2536(a)]
```

```text id=rf8
[product source removed 2026-12-25: 125 lines of product code; BLOCK 2536(a)]
```

```text id=actual_run_log
Building for debugging...
[0/7] Write sources
[2/7] Write swift-version--9C6B84B6E025C5B.txt
[4/9] Emitting module RingModel
[5/9] Compiling RingModel RingModel.swift
[6/10] Wrapping AST for RingModel for debugging
[8/12] Emitting module ring_model_tests
[9/12] Compiling ring_model_tests main.swift
[10/13] Wrapping AST for ring-model-tests for debugging
[11/13] Write Objects.LinkFileList
[12/13] Linking ring-model-tests
Build complete! (1.93s)
ring-model-tests (swift model)
seeds: 42 1 7 2026 31337 99991 123456 8675309
negative control BuggyStaleAcceptRing: caught on 8/8 seeds; first violation: stale write admitted
negative control BuggyPauseUnderrunRing: caught on 8/8 seeds; first violation: underrun frames counter (pause silence leaked?)
negative control BuggyNoRearmRing: caught on 8/8 seeds; first violation: underrun events 19/14 vs 19/19
ring-model-tests: 36 PASS, 0 FAIL
```
