# W-gdb-011 N7 mobius tone map (rewrites W-0277)
state: candidate
solver lab: unclaimed
reviewer lab: unclaimed
id: W-gdb-011

```packet-json
[product source removed 2026-12-25: 74 lines of product code; BLOCK 2536(a)]
```

## problem (what fails for the user)
HDR tone mapping is on the render graph's color stage, but the mobius->BT.1886/perceptual-gamut pass exists only as an open request with no generator-compatible implementation bound to the stage; wrong tone mapping shows as blown highlights or washed HDR for the user.

## reproducer
- repo: ohal/gorav @ 2112af0d60df16c5473173b664903f76ce54173e (branch ohal/gorav; PR #3 head).
- real source: Sources/GorAVMetalPresenter/core/StagePass.swift (sha256 9d3a46b3, 6249B) - the stage-pass seam; Sources/color-stage-tests/main.swift (sha256 76de7b53, 4131B) - the existing 12-check color-stage suite; Sources/render-graph-tests/main.swift (same pin) - graph routing.
- real test command: swift run color-stage-tests (12 PASS on Linux, Swift 6.1.2).

## expected behaviour
a generator-compatible mobius tone-map pass targeting BT.1886 with perceptual gamut compression: luminance units, transfer/range, gamut transform and parameter domains pinned below (integrator decision); portable reference implementation + scalar checks, dE-ITP where oracle terms apply. the new pass adds no runtime shader source compilation - parameters ride the typed per-frame uniform block.

## exact call site and interface
the StagePass color-stage seam and the color-stage-tests executable; the new pass integrates as a stage with its parameters in the typed uniform block.

## pinned ABI decisions (integrator, 2026-11-15; domains now pinned)
parameter domains from ColorStage.swift + RenderGraph.swift at the pin:
- public enum ToneMapCurve: String, CaseIterable { none, clip, mobius, hable, reinhard } - the new pass is .mobius
- public enum SourceTRC: String { bt709, bt2020PQ, hlg, dolbyVision, unknown }
- defaultPeak(trc): bt709/unknown = 100 nits; hlg/bt2020PQ/dolbyVision = 1000 nits; a valid signalled mastering peak wins; negative/NaN signalled peaks ignored (color-stage-tests T4/T4b)
- DisplayTarget guards: peakNits > 0; saturation in [0, 2.0] inclusive (2.5 and -1 refused, T10); public enum GamutMode { perceptual, relativeColorimetric }
- uniform lanes (FrameUniforms): toneCurveID U32 via FrameUniforms.curveID(_:), srcPeakNits/dstPeakNits/saturation F32; gamutID: perceptual = 0, relativeColorimetric = 1
- luminance units: nits (cd/m2); PQ/HLG source normalized to its peak; BT.1886 target at targetPeakNits; dE-ITP oracle terms only where a public reference formula is cited.
the pinned StagePass compiles its embedded MSL once at MetalStagePass.init; the new pass adds no runtime shader compilation - parameters ride the uniform lanes above.

## behaviour that must not change
the 12 existing color-stage checks and 14 render-graph checks stay green; no unrelated delta-E variant; no GPU correctness claim from CPU execution.

## acceptance test (from the product repo)
the pass's scalar reference checks PASS on Linux; golden vectors (open request COL1 vectors may ride) reproduce within tolerance; existing suites stay green.

## pinned excerpts (gorav-src @ 2112af0d60df16c5473173b664903f76ce54173e)
### Sources/GorAVMetalPresenter/core/StagePass.swift (sha256 9d3a46b3, lines 1-143 of 143)
```swift id=source1
[product source removed 2026-12-25: 130 lines of product code; BLOCK 2536(a)]
```

### Sources/color-stage-tests/main.swift (sha256 76de7b53, lines 1-68 of 68)
```swift id=source2
[product source removed 2026-12-25: 54 lines of product code; BLOCK 2536(a)]
```

## roles and state
solver lab: unclaimed. reviewer lab: unclaimed (writes failure cases first, blind to the fix). neither approval is product acceptance; the owner's eyes close it.

secret scan: clean

```json id=fixtures1
{"curve":"mobius","srcPeakNits":1000,"dstPeakNits":100,"input":0.18,"expected":"<reference implementation value>","tol_rel":1e-4}
```

```text id=rf1
[product source removed 2026-12-25: 54 lines of product code; BLOCK 2536(a)]
```

```text id=actual_run_log
warning: 'tree': found 4 file(s) which are unhandled; explicitly declare them as resources or exclude from the target
    /tmp/packet-proof-201h337y/tree/Sources/subtitle-tests/SRTTests.swift
    /tmp/packet-proof-201h337y/tree/Sources/subtitle-tests/SubtitleControllerTests.swift
    /tmp/packet-proof-201h337y/tree/Sources/subtitle-tests/SubtitlePlanTests.swift
    /tmp/packet-proof-201h337y/tree/Sources/subtitle-tests/ASSTests.swift
warning: 'tree': found 4 file(s) which are unhandled; explicitly declare them as resources or exclude from the target
    /tmp/packet-proof-201h337y/tree/Sources/subtitle-tests/SubtitleTrackTests.swift
    /tmp/packet-proof-201h337y/tree/Sources/subtitle-tests/SubtitleControllerTests.swift
    /tmp/packet-proof-201h337y/tree/Sources/subtitle-tests/SubtitlePlanTests.swift
    /tmp/packet-proof-201h337y/tree/Sources/subtitle-tests/ASSTests.swift
warning: 'tree': found 4 file(s) which are unhandled; explicitly declare them as resources or exclude from the target
    /tmp/packet-proof-201h337y/tree/Sources/subtitle-tests/SRTTests.swift
    /tmp/packet-proof-201h337y/tree/Sources/subtitle-tests/SubtitleTrackTests.swift
    /tmp/packet-proof-201h337y/tree/Sources/subtitle-tests/SubtitleControllerTests.swift
    /tmp/packet-proof-201h337y/tree/Sources/subtitle-tests/ASSTests.swift
warning: 'tree': found 4 file(s) which are unhandled; explicitly declare them as resources or exclude from the target
    /tmp/packet-proof-201h337y/tree/Sources/subtitle-tests/SRTTests.swift
    /tmp/packet-proof-201h337y/tree/Sources/subtitle-tests/SubtitleTrackTests.swift
    /tmp/packet-proof-201h337y/tree/Sources/subtitle-tests/SubtitlePlanTests.swift
    /tmp/packet-proof-201h337y/tree/Sources/subtitle-tests/ASSTests.swift
warning: 'tree': found 4 file(s) which are unhandled; explicitly declare them as resources or exclude from the target
    /tmp/packet-proof-201h337y/tree/Sources/subtitle-tests/SRTTests.swift
    /tmp/packet-proof-201h337y/tree/Sources/subtitle-tests/SubtitleTrackTests.swift
    /tmp/packet-proof-201h337y/tree/Sources/subtitle-tests/SubtitleControllerTests.swift
    /tmp/packet-proof-201h337y/tree/Sources/subtitle-tests/SubtitlePlanTests.swift
Building for debugging...
[0/12] Write sources
[4/12] Compiling GorAVCAtomics gorav_atomics.c
[5/12] Write swift-version--9C6B84B6E025C5B.txt
[7/15] Compiling GorAVCore AdmissionTable.swift
[8/15] Compiling GorAVCore Boundary.swift
[9/15] Emitting module GorAVCore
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
/tmp/packet-proof-201h337y/tree/Sources/GorAVPlaybackCore/CoreSeekDriver.swift:80:103: warning: code after 'return' will never be executed
        catch SeekRefusal.legacyRejected(let r) { return .admissionRefused(reason: .legacyRejected) ; _ = r }
                                                                                                      ^
[23/57] Compiling GorAVPlaybackCore ColorStage.swift
/tmp/packet-proof-201h337y/tree/Sources/GorAVPlaybackCore/CoreSeekDriver.swift:80:103: warning: code after 'return' will never be executed
        catch SeekRefusal.legacyRejected(let r) { return .admissionRefused(reason: .legacyRejected) ; _ = r }
                                                                                                      ^
[24/57] Compiling GorAVPlaybackCore ControlBus.swift
/tmp/packet-proof-201h337y/tree/Sources/GorAVPlaybackCore/CoreSeekDriver.swift:80:103: warning: code after 'return' will never be executed
        catch SeekRefusal.legacyRejected(let r) { return .admissionRefused(reason: .legacyRejected) ; _ = r }
                                                                                                      ^
[25/57] Compiling GorAVPlaybackCore CoreSeekDriver.swift
/tmp/packet-proof-201h337y/tree/Sources/GorAVPlaybackCore/CoreSeekDriver.swift:80:103: warning: code after 'return' will never be executed
        catch SeekRefusal.legacyRejected(let r) { return .admissionRefused(reason: .legacyRejected) ; _ = r }
                                                                                                      ^
[26/57] Compiling GorAVPlaybackCore CropStage.swift
/tmp/packet-proof-201h337y/tree/Sources/GorAVPlaybackCore/CoreSeekDriver.swift:80:103: warning: code after 'return' will never be executed
        catch SeekRefusal.legacyRejected(let r) { return .admissionRefused(reason: .legacyRejected) ; _ = r }
                                                                                                      ^
[27/57] Compiling GorAVPlaybackCore DecodeHeartbeat.swift
/tmp/packet-proof-201h337y/tree/Sources/GorAVPlaybackCore/CoreSeekDriver.swift:80:103: warning: code after 'return' will never be executed
        catch SeekRefusal.legacyRejected(let r) { return .admissionRefused(reason: .legacyRejected) ; _ = r }
                                                                                                      ^
[28/57] Compiling GorAVPlaybackCore DecodedFrameLeaseBridge.swift
/tmp/packet-proof-201h337y/tree/Sources/GorAVPlaybackCore/CoreSeekDriver.swift:80:103: warning: code after 'return' will never be executed
        catch SeekRefusal.legacyRejected(let r) { return .admissionRefused(reason: .legacyRejected) ; _ = r }
                                                                                                      ^
[29/57] Compiling GorAVPlaybackCore DecodedFrameTap.swift
/tmp/packet-proof-201h337y/tree/Sources/GorAVPlaybackCore/CoreSeekDriver.swift:80:103: warning: code after 'return' will never be executed
        catch SeekRefusal.legacyRejected(let r) { return .admissionRefused(reason: .legacyRejected) ; _ = r }
                                                                                                      ^
[30/57] Compiling GorAVPlaybackCore DecoderInventory.swift
/tmp/packet-proof-201h337y/tree/Sources/GorAVPlaybackCore/CoreSeekDriver.swift:80:103: warning: code after 'return' will never be executed
        catch SeekRefusal.legacyRejected(let r) { return .admissionRefused(reason: .legacyRejected) ; _ = r }
                                                                                                      ^
[31/57] Compiling GorAVPlaybackCore FrameLeaseStore.swift
/tmp/packet-proof-201h337y/tree/Sources/GorAVPlaybackCore/CoreSeekDriver.swift:80:103: warning: code after 'return' will never be executed
        catch SeekRefusal.legacyRejected(let r) { return .admissionRefused(reason: .legacyRejected) ; _ = r }
                                                                                                      ^
[32/57] Compiling GorAVPlaybackCore FrameUniformABI.swift
/tmp/packet-proof-201h337y/tree/Sources/GorAVPlaybackCore/CoreSeekDriver.swift:80:103: warning: code after 'return' will never be executed
        catch SeekRefusal.legacyRejected(let r) { return .admissionRefused(reason: .legacyRejected) ; _ = r }
                                                                                                      ^
[33/57] Compiling GorAVPlaybackCore HostTransform.swift
/tmp/packet-proof-201h337y/tree/Sources/GorAVPlaybackCore/CoreSeekDriver.swift:80:103: warning: code after 'return' will never be executed
        catch SeekRefusal.legacyRejected(let r) { return .admissionRefused(reason: .legacyRejected) ; _ = r }
                                                                                                      ^
[34/57] Compiling GorAVPlaybackCore Lane0Contract.swift
/tmp/packet-proof-201h337y/tree/Sources/GorAVPlaybackCore/CoreSeekDriver.swift:80:103: warning: code after 'return' will never be executed
        catch SeekRefusal.legacyRejected(let r) { return .admissionRefused(reason: .legacyRejected) ; _ = r }
                                                                                                      ^
[35/57] Compiling GorAVPlaybackCore LifetimeRegistry.swift
/tmp/packet-proof-201h337y/tree/Sources/GorAVPlaybackCore/CoreSeekDriver.swift:80:103: warning: code after 'return' will never be executed
        catch SeekRefusal.legacyRejected(let r) { return .admissionRefused(reason: .legacyRejected) ; _ = r }
                                                                                                      ^
[36/57] Compiling GorAVPlaybackCore ObservationSurface.swift
/tmp/packet-proof-201h337y/tree/Sources/GorAVPlaybackCore/CoreSeekDriver.swift:80:103: warning: code after 'return' will never be executed
        catch SeekRefusal.legacyRejected(let r) { return .admissionRefused(reason: .legacyRejected) ; _ = r }
                                                                                                      ^
[37/57] Compiling GorAVPlaybackCore PlayArguments.swift
/tmp/packet-proof-201h337y/tree/Sources/GorAVPlaybackCore/CoreSeekDriver.swift:80:103: warning: code after 'return' will never be executed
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
[56/60] Compiling color_stage_tests main.swift
[57/60] Emitting module color_stage_tests
[58/61] Wrapping AST for color-stage-tests for debugging
[59/61] Write Objects.LinkFileList
[60/61] Linking color-stage-tests
Build complete! (6.32s)
color-stage-tests: 12 PASS, 0 FAIL
```
