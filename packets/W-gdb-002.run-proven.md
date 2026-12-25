# W-gdb-002 observation counters portable model + tests
state: candidate
solver lab: unclaimed
reviewer lab: unclaimed
id: W-gdb-002

```packet-json
[product source removed 2026-12-25: 91 lines of product code; BLOCK 2536(a)]
```

## problem (what fails for the user)
the embedded playback snapshot gained presented/audio counters at this pin, but the classic observation fields are still missing: per-stream video-params (codec, pixel format, coded w/h), display width/height after aspect+crop (dwidth/dheight), container fps + measured fps, and cumulative frame-drop-count. without them the host cannot show what is actually playing, and the gate harness cannot assert presentation health.

## reproducer
- repo: ohal/gorav @ 2112af0d60df16c5473173b664903f76ce54173e (branch ohal/gorav).
- real source: Sources/GorAVEmbeddedShell/GorAVEmbeddedSession.swift (sha256 558ab8a4, 78639B) - EmbeddedSnapshot and snapshot(); Sources/GorAVPlaybackCore/PlaybackCore.swift (sha256 0a128f51, 75946B) - FramePump presented/drop accounting; Sources/GorAVMetalPresenter/core/MetalPresenter.swift (available at the same pin) - where display geometry lives.
- real test command (Linux): swift build + the package's cue-output-tests/seek-composition-tests stay green; the returned model runs its own portable tests.

## expected behaviour
a portable (Swift or C/Python) observation-surface model with typed fields for video-params, dwidth/dheight, fps (container + measured), frame-drop-count, plus change notification; deterministic synthetic fixtures drive open/param-change/resize/drop-burst transitions and tests assert exact notify sequences and values. the integrator wires the model to the real session.

## exact call site and interface
EmbeddedSnapshot (additive optional fields, same style as presentedFrames/audioCallbacks at this pin) and snapshot(); the property/notify ABI is pinned below (integrator decision); the deliverable implements exactly it.

## pinned ABI decisions (integrator, 2026-11-15)
additive snapshot fields (same optional-never-placeholder style as presentedFrames/audioCallbacks at the pin):
  public var videoCodec: String?            // e.g. "h264"; nil until the inventory knows it
  public var videoPixelFormat: String?      // e.g. "yuv420p"
  public var codedWidth: Int?
  public var codedHeight: Int?
  public var displayWidth: Int?             // after aspect+crop; pairs with effectiveVideo
  public var displayHeight: Int?
  public var containerFPS: Double?
  public var measuredFPS: Double?
  public var droppedFrameCount: UInt64?     // cumulative; pairs with terminal PumpStats.dropped
notify ABI (the deliverable's model): enum ObservationChange: Equatable { case videoParams, displayGeometry, fps, dropCount } - one notify per actual change, never per poll (the TimePosGate emit-on-change rule, PlayheadObservers.swift, same pin). field sources at the pin: codec/kind from MediaInventory.Track (MediaInventory.swift), drops from PumpStats.dropped, geometry from EmbeddedSnapshot.effectiveVideo.

## behaviour that must not change
existing snapshot fields and their semantics at the pin stay; pause-contract witnesses (silence advances, presented frozen) stay exact; no new dependency.

## acceptance test (from the product repo)
model tests PASS on Linux; a negative control (drop a notify) fails; the integrator can map each model field to a real source in the pinned files without inventing values.

## pinned excerpts (gorav-src @ 2112af0d60df16c5473173b664903f76ce54173e)
### Sources/GorAVEmbeddedShell/GorAVEmbeddedSession.swift (sha256 558ab8a4, lines 127-146 of 1537)
```swift id=source1
public struct EmbeddedSnapshot: Sendable, Equatable {
    /// Read-only measured diagnostics. Sequence is local to this session.
    public var seekTrace: [String] = []
    public var audioFirstAdmissionWallSeconds: [Double] = []
    public var audioLandingFirstSampleSeconds: [Double] = []
    /// Pace-anchor media seconds (set at the first frame decision of
    /// the current presentation generation; reset on seek). This is
    /// the actual presentation anchor, not a sampled playhead; nil
    /// before the first frame.
    public var anchorMediaSeconds: Double?
    public var isPaused: Bool?
    /// nil: no honest duration source exists at the pin.
    public var timePositionSeconds: Double?
    /// G3: presented frame size, drawable size and on-screen video rect incl. the host transform.
    /// nil before the first presented frame.
    public var effectiveVideo: EffectiveVideoGeometry?
    public var durationSeconds: Double?
    /// Terminal pump counters from the actual PumpStats of the last
    /// finished pump run (EOS, cancel, failure or windowClosed).
    /// nil while no pump run has ended in this session - never a
```

### Sources/GorAVEmbeddedShell/GorAVEmbeddedSession.swift (sha256 558ab8a4, lines 148-154 of 1537)
```swift id=source1_1
    public var shown: Int?
    public var dropped: Int?
    public var waits: Int?
    /// Real plane state + generation (never a constant).
    public var lifecycle: PlayerLifecycleState = .idle
    public var generation: UInt64 = 0
    /// native87 B-gate LIVE fields (additive; nil = honest absence, never a
```

### Sources/GorAVEmbeddedShell/GorAVEmbeddedSession.swift (sha256 558ab8a4, lines 156-178 of 1537)
```swift id=source1_2
[product source removed 2026-12-25: 22 lines of product code; BLOCK 2536(a)]
```

### Sources/GorAVEmbeddedShell/GorAVEmbeddedSession.swift (sha256 558ab8a4, lines 1210-1225 of 1537)
```swift id=source2
    public func snapshot() async -> EmbeddedSnapshot {
        var s = EmbeddedSnapshot()
        s.seekTrace = seekTrace
        s.audioFirstAdmissionWallSeconds = landingBoxes.compactMap { $0.admissionWall }
        s.audioLandingFirstSampleSeconds = landingBoxes.flatMap { box in
            box.admittedAll.map { Double($0.firstSample.value) / Double($0.firstSample.timescale) }
        }
        s.durationSeconds = durationSeconds
        s.effectiveVideo = presenter?.effectiveVideo()
        if plane.state != .seeking { s.timePositionSeconds = tracker.read(clockNow: trackerClockNow(), durationSeconds: durationSeconds) }
        s.lifecycle = plane.state
        s.generation = plane.generation
        if let pump {
            s.isPaused = await pump.isPaused
            s.anchorMediaSeconds = await pump.currentPaceAnchor?.mediaSeconds
            s.presentedFrames = await pump.livePresentedCount
```

## roles and state
solver lab: unclaimed. reviewer lab: unclaimed. neither approval is product acceptance; the owner's eyes close it.

secret scan: clean

```json id=fixtures1
[{"transition":"open","expect":{"videoCodec":"h264","codedWidth":1920,"codedHeight":1080,"notify":["videoParams","displayGeometry"]}},
 {"transition":"resize","expect":{"displayWidth":1280,"displayHeight":720,"notify":["displayGeometry"]}},
 {"transition":"drop-burst","expect":{"droppedFrameCount":7,"notify":["dropCount"]}}]
```

```text id=rf0
[product source removed 2026-12-25: 197 lines of product code; BLOCK 2536(a)]
```

[product code block removed here - block 2537 item 3, 2026-12-25: this code is product source and travels
as a SOURCE PACKET <project>@<sha12> over i2i, not on this page (2536 item 4)]

```text id=actual_run_log
warning: 'tree': found 4 file(s) which are unhandled; explicitly declare them as resources or exclude from the target
    /tmp/packet-proof-0q6fjsqx/tree/Sources/subtitle-tests/SubtitleControllerTests.swift
    /tmp/packet-proof-0q6fjsqx/tree/Sources/subtitle-tests/SubtitlePlanTests.swift
    /tmp/packet-proof-0q6fjsqx/tree/Sources/subtitle-tests/ASSTests.swift
    /tmp/packet-proof-0q6fjsqx/tree/Sources/subtitle-tests/SRTTests.swift
warning: 'tree': found 4 file(s) which are unhandled; explicitly declare them as resources or exclude from the target
    /tmp/packet-proof-0q6fjsqx/tree/Sources/subtitle-tests/SubtitleControllerTests.swift
    /tmp/packet-proof-0q6fjsqx/tree/Sources/subtitle-tests/SubtitlePlanTests.swift
    /tmp/packet-proof-0q6fjsqx/tree/Sources/subtitle-tests/SubtitleTrackTests.swift
    /tmp/packet-proof-0q6fjsqx/tree/Sources/subtitle-tests/ASSTests.swift
warning: 'tree': found 4 file(s) which are unhandled; explicitly declare them as resources or exclude from the target
    /tmp/packet-proof-0q6fjsqx/tree/Sources/subtitle-tests/SubtitleControllerTests.swift
    /tmp/packet-proof-0q6fjsqx/tree/Sources/subtitle-tests/SubtitleTrackTests.swift
    /tmp/packet-proof-0q6fjsqx/tree/Sources/subtitle-tests/ASSTests.swift
    /tmp/packet-proof-0q6fjsqx/tree/Sources/subtitle-tests/SRTTests.swift
warning: 'tree': found 4 file(s) which are unhandled; explicitly declare them as resources or exclude from the target
    /tmp/packet-proof-0q6fjsqx/tree/Sources/subtitle-tests/SRTTests.swift
    /tmp/packet-proof-0q6fjsqx/tree/Sources/subtitle-tests/SubtitlePlanTests.swift
    /tmp/packet-proof-0q6fjsqx/tree/Sources/subtitle-tests/SubtitleTrackTests.swift
    /tmp/packet-proof-0q6fjsqx/tree/Sources/subtitle-tests/ASSTests.swift
warning: 'tree': found 4 file(s) which are unhandled; explicitly declare them as resources or exclude from the target
    /tmp/packet-proof-0q6fjsqx/tree/Sources/subtitle-tests/SubtitleControllerTests.swift
    /tmp/packet-proof-0q6fjsqx/tree/Sources/subtitle-tests/SubtitlePlanTests.swift
    /tmp/packet-proof-0q6fjsqx/tree/Sources/subtitle-tests/SubtitleTrackTests.swift
    /tmp/packet-proof-0q6fjsqx/tree/Sources/subtitle-tests/SRTTests.swift
Building for debugging...
[0/5] Write sources
[1/5] Write swift-version--9C6B84B6E025C5B.txt
[3/7] Emitting module observation_model_tests
[4/7] Compiling observation_model_tests main.swift
[5/8] Wrapping AST for observation-model-tests for debugging
[6/8] Write Objects.LinkFileList
[7/8] Linking observation-model-tests
Build complete! (2.17s)
observation-model-tests: 13 PASS, 0 FAIL
```
