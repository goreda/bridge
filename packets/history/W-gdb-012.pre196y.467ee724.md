# W-gdb-012 N10 crop-detection (rewrites W-0280)
state: candidate
solver lab: unclaimed
reviewer lab: unclaimed
id: W-gdb-012

```packet-json
[product source removed 2026-12-25: 74 lines of product code; BLOCK 2536(a)]
```

## problem (what fails for the user)
auto-crop decisions come from TapCropDetector feeding CropStage; the detector exists but has no synthetic threshold atlas proving its black-bar/noise behavior, so a threshold regression ships as visible crop jitter or wrong crop on letterboxed content.

## reproducer
- repo: ohal/gorav @ 2112af0d60df16c5473173b664903f76ce54173e (branch ohal/gorav; PR #3 head).
- real source: Sources/GorAVPlaybackCore/TapCropDetector.swift (sha256 648d03d4, 11343B) - the detector; Sources/GorAVPlaybackCore/CropStage.swift (sha256 f42207d0, 5541B) - the consuming stage; Sources/crop-tests/main.swift (same pin) - the existing 18-check suite.
- real test command: swift run crop-tests (18 PASS on Linux, Swift 6.1.2).

## expected behaviour
a per-frame detector + temporal stabilization fixture atlas: synthetic hard black bars, noisy near-black at stated sigma, letterbox+pillarbox combined, mid-stream crop animation, single-frame flashes that must NOT move the stabilized crop; expected crop rectangles per pattern with documented threshold parameters; detector output ABI pinned.

## exact call site and interface
TapCropDetector's detection entry and CropStage's crop consumption (pinned files); the atlas generator + expected tables + runner are the deliverable.

## pinned ABI decisions (integrator, 2026-11-15; thresholds/stabilization now pinned)
- detector ABI: public static func TapCropDetector.detect(_ p: LumaPlane, config: BorderScanConfig = .init()) -> CropSuggestion? (deterministic; nil on invalid config / dark frame / over-aggressive result)
- BorderScanConfig defaults (the pinned thresholds): barMaxLuma = 16, barMaxPeak = 48, minBarPx = 2, maxBarFraction = 0.45, minRemainFraction = 0.20, sampleStride = 8; config.isValid gate
- consumption/stabilization (CropController, same pin): autoThreshold in [0,1] (typed init? refuses out-of-range); ONE detection pass per frame; suggestion.confidence >= autoThreshold replaces the crop and returns .applied(CropGeometry); weaker = .noSuggestion (untouched); stale session = .refusedStaleSession; resolve failure = .rejected(CropStageError); CropStage.minimumEdgePx = 1
- NO temporal accumulation exists at the pin: a single-frame flash moves the crop only when its single suggestion clears autoThreshold. the atlas asserts exactly this single-pass rule (flash rows place confidence below/above the threshold), never an invented temporal filter.

## behaviour that must not change
the 18 existing crop checks stay green; the consuming player's crop convention (threshold/stabilization) is pinned below by the integrator (single-pass apply at confidence >= autoThreshold).

## acceptance test (from the product repo)
the atlas replays green against the pinned detector; one mutated expected rect fails; existing crop-tests stay green.

## pinned excerpts (gorav-src @ 2112af0d60df16c5473173b664903f76ce54173e)
### Sources/GorAVPlaybackCore/TapCropDetector.swift (sha256 648d03d4, lines 80-120 of 235)
```swift id=source1
[product source removed 2026-12-25: 40 lines of product code; BLOCK 2536(a)]
```

### Sources/GorAVPlaybackCore/CropStage.swift (sha256 f42207d0, lines 1-129 of 129)
[product code block removed here - block 2537 item 3, 2026-12-25: this code is product source and travels
as a SOURCE PACKET <project>@<sha12> over i2i, not on this page (2536 item 4)]

## roles and state
solver lab: unclaimed. reviewer lab: unclaimed (writes failure cases first, blind to the fix). neither approval is product acceptance; the owner's eyes close it.

secret scan: clean

```json id=fixtures1
[{"pattern":"hard-black-bars","plane":{"w":1920,"h":1080,"topBarPx":120,"bottomBarPx":120},"config":"defaults","expect":{"rect":{"x":0,"y":120,"w":1920,"h":840},"confidence":">=autoThreshold"}},
 {"pattern":"near-black-noise","sigma":2.0,"config":"defaults","expect":"noSuggestion"}]
```

[product code block removed here - block 2537 item 3, 2026-12-25: this code is product source and travels
as a SOURCE PACKET <project>@<sha12> over i2i, not on this page (2536 item 4)]

```text id=actual_run_log
warning: 'tree': found 4 file(s) which are unhandled; explicitly declare them as resources or exclude from the target
    /tmp/packet-proof-8437a64b/tree/Sources/subtitle-tests/SRTTests.swift
    /tmp/packet-proof-8437a64b/tree/Sources/subtitle-tests/SubtitleControllerTests.swift
    /tmp/packet-proof-8437a64b/tree/Sources/subtitle-tests/ASSTests.swift
    /tmp/packet-proof-8437a64b/tree/Sources/subtitle-tests/SubtitlePlanTests.swift
warning: 'tree': found 4 file(s) which are unhandled; explicitly declare them as resources or exclude from the target
    /tmp/packet-proof-8437a64b/tree/Sources/subtitle-tests/SubtitleTrackTests.swift
    /tmp/packet-proof-8437a64b/tree/Sources/subtitle-tests/SubtitleControllerTests.swift
    /tmp/packet-proof-8437a64b/tree/Sources/subtitle-tests/ASSTests.swift
    /tmp/packet-proof-8437a64b/tree/Sources/subtitle-tests/SubtitlePlanTests.swift
warning: 'tree': found 4 file(s) which are unhandled; explicitly declare them as resources or exclude from the target
    /tmp/packet-proof-8437a64b/tree/Sources/subtitle-tests/SRTTests.swift
    /tmp/packet-proof-8437a64b/tree/Sources/subtitle-tests/SubtitleControllerTests.swift
    /tmp/packet-proof-8437a64b/tree/Sources/subtitle-tests/ASSTests.swift
    /tmp/packet-proof-8437a64b/tree/Sources/subtitle-tests/SubtitleTrackTests.swift
warning: 'tree': found 4 file(s) which are unhandled; explicitly declare them as resources or exclude from the target
    /tmp/packet-proof-8437a64b/tree/Sources/subtitle-tests/SubtitleTrackTests.swift
    /tmp/packet-proof-8437a64b/tree/Sources/subtitle-tests/SRTTests.swift
    /tmp/packet-proof-8437a64b/tree/Sources/subtitle-tests/ASSTests.swift
    /tmp/packet-proof-8437a64b/tree/Sources/subtitle-tests/SubtitlePlanTests.swift
warning: 'tree': found 4 file(s) which are unhandled; explicitly declare them as resources or exclude from the target
    /tmp/packet-proof-8437a64b/tree/Sources/subtitle-tests/SRTTests.swift
    /tmp/packet-proof-8437a64b/tree/Sources/subtitle-tests/SubtitleControllerTests.swift
    /tmp/packet-proof-8437a64b/tree/Sources/subtitle-tests/SubtitleTrackTests.swift
    /tmp/packet-proof-8437a64b/tree/Sources/subtitle-tests/SubtitlePlanTests.swift
Building for debugging...
[0/12] Write sources
[4/12] Compiling GorAVCAtomics gorav_atomics.c
[5/12] Write swift-version--9C6B84B6E025C5B.txt
[7/15] Emitting module GorAVCore
[8/15] Compiling GorAVCore AdmissionTable.swift
[9/15] Compiling GorAVCore Boundary.swift
[10/16] Compiling GorAVCore OpenURLRouter.swift
[11/17] Wrapping AST for GorAVCore for debugging
[13/21] Emitting module GorAVNativeProbeKit
[14/23] Compiling GorAVNativeProbeKit NativeProbe.swift
[15/23] Compiling GorAVNativeProbeKit PacketFeedMachine.swift
[16/23] Compiling GorAVNativeProbeKit DemuxerPolicy.swift
[17/23] Compiling GorAVNativeProbeKit GorAVSeekContract.swift
[18/23] Compiling GorAVNativeProbeKit LeaseTable.swift
[19/24] Wrapping AST for GorAVNativeProbeKit for debugging
[21/41] Emitting module GorAVPlaybackCore
[22/57] Compiling GorAVPlaybackCore AudioTrackPlan.swift
/tmp/packet-proof-8437a64b/tree/Sources/GorAVPlaybackCore/CoreSeekDriver.swift:80:103: warning: code after 'return' will never be executed
        catch SeekRefusal.legacyRejected(let r) { return .admissionRefused(reason: .legacyRejected) ; _ = r }
                                                                                                      ^
[23/57] Compiling GorAVPlaybackCore ColorStage.swift
/tmp/packet-proof-8437a64b/tree/Sources/GorAVPlaybackCore/CoreSeekDriver.swift:80:103: warning: code after 'return' will never be executed
        catch SeekRefusal.legacyRejected(let r) { return .admissionRefused(reason: .legacyRejected) ; _ = r }
                                                                                                      ^
[24/57] Compiling GorAVPlaybackCore ControlBus.swift
/tmp/packet-proof-8437a64b/tree/Sources/GorAVPlaybackCore/CoreSeekDriver.swift:80:103: warning: code after 'return' will never be executed
        catch SeekRefusal.legacyRejected(let r) { return .admissionRefused(reason: .legacyRejected) ; _ = r }
                                                                                                      ^
[25/57] Compiling GorAVPlaybackCore CoreSeekDriver.swift
/tmp/packet-proof-8437a64b/tree/Sources/GorAVPlaybackCore/CoreSeekDriver.swift:80:103: warning: code after 'return' will never be executed
        catch SeekRefusal.legacyRejected(let r) { return .admissionRefused(reason: .legacyRejected) ; _ = r }
                                                                                                      ^
[26/57] Compiling GorAVPlaybackCore CropStage.swift
/tmp/packet-proof-8437a64b/tree/Sources/GorAVPlaybackCore/CoreSeekDriver.swift:80:103: warning: code after 'return' will never be executed
        catch SeekRefusal.legacyRejected(let r) { return .admissionRefused(reason: .legacyRejected) ; _ = r }
                                                                                                      ^
[27/57] Compiling GorAVPlaybackCore DecodeHeartbeat.swift
/tmp/packet-proof-8437a64b/tree/Sources/GorAVPlaybackCore/CoreSeekDriver.swift:80:103: warning: code after 'return' will never be executed
        catch SeekRefusal.legacyRejected(let r) { return .admissionRefused(reason: .legacyRejected) ; _ = r }
                                                                                                      ^
[28/57] Compiling GorAVPlaybackCore DecodedFrameLeaseBridge.swift
/tmp/packet-proof-8437a64b/tree/Sources/GorAVPlaybackCore/CoreSeekDriver.swift:80:103: warning: code after 'return' will never be executed
        catch SeekRefusal.legacyRejected(let r) { return .admissionRefused(reason: .legacyRejected) ; _ = r }
                                                                                                      ^
[29/57] Compiling GorAVPlaybackCore DecodedFrameTap.swift
/tmp/packet-proof-8437a64b/tree/Sources/GorAVPlaybackCore/CoreSeekDriver.swift:80:103: warning: code after 'return' will never be executed
        catch SeekRefusal.legacyRejected(let r) { return .admissionRefused(reason: .legacyRejected) ; _ = r }
                                                                                                      ^
[30/57] Compiling GorAVPlaybackCore DecoderInventory.swift
/tmp/packet-proof-8437a64b/tree/Sources/GorAVPlaybackCore/CoreSeekDriver.swift:80:103: warning: code after 'return' will never be executed
        catch SeekRefusal.legacyRejected(let r) { return .admissionRefused(reason: .legacyRejected) ; _ = r }
                                                                                                      ^
[31/57] Compiling GorAVPlaybackCore FrameLeaseStore.swift
/tmp/packet-proof-8437a64b/tree/Sources/GorAVPlaybackCore/CoreSeekDriver.swift:80:103: warning: code after 'return' will never be executed
        catch SeekRefusal.legacyRejected(let r) { return .admissionRefused(reason: .legacyRejected) ; _ = r }
                                                                                                      ^
[32/57] Compiling GorAVPlaybackCore FrameUniformABI.swift
/tmp/packet-proof-8437a64b/tree/Sources/GorAVPlaybackCore/CoreSeekDriver.swift:80:103: warning: code after 'return' will never be executed
        catch SeekRefusal.legacyRejected(let r) { return .admissionRefused(reason: .legacyRejected) ; _ = r }
                                                                                                      ^
[33/57] Compiling GorAVPlaybackCore HostTransform.swift
/tmp/packet-proof-8437a64b/tree/Sources/GorAVPlaybackCore/CoreSeekDriver.swift:80:103: warning: code after 'return' will never be executed
        catch SeekRefusal.legacyRejected(let r) { return .admissionRefused(reason: .legacyRejected) ; _ = r }
                                                                                                      ^
[34/57] Compiling GorAVPlaybackCore Lane0Contract.swift
/tmp/packet-proof-8437a64b/tree/Sources/GorAVPlaybackCore/CoreSeekDriver.swift:80:103: warning: code after 'return' will never be executed
        catch SeekRefusal.legacyRejected(let r) { return .admissionRefused(reason: .legacyRejected) ; _ = r }
                                                                                                      ^
[35/57] Compiling GorAVPlaybackCore LifetimeRegistry.swift
/tmp/packet-proof-8437a64b/tree/Sources/GorAVPlaybackCore/CoreSeekDriver.swift:80:103: warning: code after 'return' will never be executed
        catch SeekRefusal.legacyRejected(let r) { return .admissionRefused(reason: .legacyRejected) ; _ = r }
                                                                                                      ^
[36/57] Compiling GorAVPlaybackCore ObservationSurface.swift
/tmp/packet-proof-8437a64b/tree/Sources/GorAVPlaybackCore/CoreSeekDriver.swift:80:103: warning: code after 'return' will never be executed
        catch SeekRefusal.legacyRejected(let r) { return .admissionRefused(reason: .legacyRejected) ; _ = r }
                                                                                                      ^
[37/57] Compiling GorAVPlaybackCore PlayArguments.swift
/tmp/packet-proof-8437a64b/tree/Sources/GorAVPlaybackCore/CoreSeekDriver.swift:80:103: warning: code after 'return' will never be executed
        catch SeekRefusal.legacyRejected(let r) { return .admissionRefused(reason: .legacyRejected) ; _ = r }
                                                                                                      ^
[38/57] Compiling GorAVPlaybackCore PlaybackCore.swift
[39/57] Compiling GorAVPlaybackCore PlayerControlPlane.swift
[40/57] Compiling GorAVPlaybackCore PlayheadObservers.swift
[41/57] Compiling GorAVPlaybackCore PlayheadPosition.swift
[42/57] Compiling GorAVPlaybackCore PreparedAdoption.swift
[43/57] Compiling GorAVPlaybackCore PreparedShotSession.swift
[44/57] Compiling GorAVPlaybackCore PreparedVideoFrameSource.swift
[45/57] Compiling GorAVPlaybackCore ReadinessAnchorSession.swift
[46/57] Compiling GorAVPlaybackCore RenderGraph.swift
[47/57] Compiling GorAVPlaybackCore SPSC.swift
[48/57] Compiling GorAVPlaybackCore ShellSeekBridge.swift
[49/57] Compiling GorAVPlaybackCore StageGeometry.swift
[50/57] Compiling GorAVPlaybackCore TapCropDetector.swift
[51/57] Compiling GorAVPlaybackCore TimingLedger.swift
[52/57] Compiling GorAVPlaybackCore UniformPacking.swift
[53/57] Compiling GorAVPlaybackCore WindowModePlan.swift
[54/58] Wrapping AST for GorAVPlaybackCore for debugging
[56/60] Compiling crop_tests main.swift
[57/60] Emitting module crop_tests
[58/61] Wrapping AST for crop-tests for debugging
[59/61] Write Objects.LinkFileList
[60/61] Linking crop-tests
Build complete! (6.45s)
crop-tests: 35 PASS, 0 FAIL
```
