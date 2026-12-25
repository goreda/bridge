# W-gdb-004 row 52 uniform ABI fixtures
state: candidate
solver lab: unclaimed
reviewer lab: unclaimed
id: W-gdb-004

```packet-json
[product source removed 2026-12-25: 74 lines of product code; BLOCK 2536(a)]
```

## problem (what fails for the user)
live parameters reach the renderer through a typed per-frame uniform block (195b-52 "validated uniform-consumer boundary"). the block's byte layout has no external golden fixtures: a layout drift (alignment, size, field order) silently corrupts every rendered frame.

## reproducer
- repo: ohal/gorav @ 2112af0d60df16c5473173b664903f76ce54173e (branch ohal/gorav).
- real source: Sources/uniform-packing-tests/main.swift (sha256 11bbe1cc, 2415B) - the existing 37-check packing suite entry; the uniform block types it imports (GorAVMetalPresenter, same pin).
- real test command: swift run uniform-packing-tests (currently 37 PASS on Linux, Swift 6.1.2).

## expected behaviour
a fixture kit: byte-layout spec (alignment, endianness, size stability across versions), a generator emitting parameter-vector frames across the crop/color/transform classes, golden byte images, a decode checker asserting field offsets/values round-trip, and the version-bump case where the consumer rejects a mismatched layout version as a typed error, never silently reinterpreting.

## exact call site and interface
the uniform block type consumed by uniform-packing-tests; kit rides as fixtures + checker the suite adopts.

## pinned ABI decisions (integrator, 2026-11-15)
the uniform block is @frozen FrameUniforms (Sources/GorAVPlaybackCore/RenderGraph.swift, same pin): laneCount = 16, 16 lanes x 4 bytes = 64 bytes via packedBytes(); fixed lane order: frameWidth F32, frameHeight F32, fitModeID U32, reserved0 U32, cropX F32, cropY F32, cropW F32, cropH F32, panX F32, panY F32, log2Zoom F32, flags U32, toneCurveID U32, srcPeakNits F32 (default 100), dstPeakNits F32 (default 100), saturation F32 (default 1); little-endian; the MSL Uniforms struct in StagePassShader.source mirrors this lane for lane (asserted at the seam).
version-reject ABI (integrator decision - no version field exists at the pin): the kit defines layoutVersion = 1 bound to (laneCount 16, byteCount 64, the lane order above); the decode checker rejects any other (laneCount, byteCount, order) as typed LayoutVersionMismatch(expected: 1), never silently reinterpreting. a later product-side version lane bumps the constant.

## behaviour that must not change
the 37 existing checks stay green; the shader seam stays embedded-source (StagePassShader.source compiled once via makeLibrary(source:) at MetalStagePass.init - no .metal build step); this kit is offline bytes only, no GPU claim.

## acceptance test (from the product repo)
golden images reproduce byte-identically from the generator seed; flipping one golden byte fails the checker; swift run uniform-packing-tests with the kit integrated stays green.

## pinned excerpts (gorav-src @ 2112af0d60df16c5473173b664903f76ce54173e)
### Sources/uniform-packing-tests/main.swift (sha256 11bbe1cc, lines 1-50 of 50)
```swift id=source1
[product source removed 2026-12-25: 40 lines of product code; BLOCK 2536(a)]
```

### Sources/GorAVMetalPresenter/core/StagePass.swift (sha256 9d3a46b3, lines 1-60 of 143)
```swift id=source2
[product source removed 2026-12-25: 52 lines of product code; BLOCK 2536(a)]
```

## roles and state
solver lab: unclaimed. reviewer lab: unclaimed. neither approval is product acceptance; the owner's eyes close it.

secret scan: clean

```json id=fixtures1
{"layoutVersion":1,"laneCount":16,"byteCount":64,"laneOrder":["frameWidth","frameHeight","fitModeID","reserved0","cropX","cropY","cropW","cropH","panX","panY","log2Zoom","flags","toneCurveID","srcPeakNits","dstPeakNits","saturation"],"vector":{"frameWidth":1920,"frameHeight":1080,"cropW":0.5,"cropH":0.5,"toneCurveID":2,"srcPeakNits":1000,"dstPeakNits":100,"saturation":1},"goldenLE64B":"<deliverable-generated hex>"}
```

```text id=rf1
[product source removed 2026-12-25: 40 lines of product code; BLOCK 2536(a)]
```

```text id=actual_run_log
warning: 'tree': found 4 file(s) which are unhandled; explicitly declare them as resources or exclude from the target
    /tmp/packet-proof-3lm2q_wv/tree/Sources/subtitle-tests/ASSTests.swift
    /tmp/packet-proof-3lm2q_wv/tree/Sources/subtitle-tests/SRTTests.swift
    /tmp/packet-proof-3lm2q_wv/tree/Sources/subtitle-tests/SubtitlePlanTests.swift
    /tmp/packet-proof-3lm2q_wv/tree/Sources/subtitle-tests/SubtitleControllerTests.swift
warning: 'tree': found 4 file(s) which are unhandled; explicitly declare them as resources or exclude from the target
    /tmp/packet-proof-3lm2q_wv/tree/Sources/subtitle-tests/ASSTests.swift
    /tmp/packet-proof-3lm2q_wv/tree/Sources/subtitle-tests/SubtitleTrackTests.swift
    /tmp/packet-proof-3lm2q_wv/tree/Sources/subtitle-tests/SubtitlePlanTests.swift
    /tmp/packet-proof-3lm2q_wv/tree/Sources/subtitle-tests/SubtitleControllerTests.swift
warning: 'tree': found 4 file(s) which are unhandled; explicitly declare them as resources or exclude from the target
    /tmp/packet-proof-3lm2q_wv/tree/Sources/subtitle-tests/ASSTests.swift
    /tmp/packet-proof-3lm2q_wv/tree/Sources/subtitle-tests/SubtitleTrackTests.swift
    /tmp/packet-proof-3lm2q_wv/tree/Sources/subtitle-tests/SRTTests.swift
    /tmp/packet-proof-3lm2q_wv/tree/Sources/subtitle-tests/SubtitleControllerTests.swift
warning: 'tree': found 4 file(s) which are unhandled; explicitly declare them as resources or exclude from the target
    /tmp/packet-proof-3lm2q_wv/tree/Sources/subtitle-tests/SRTTests.swift
    /tmp/packet-proof-3lm2q_wv/tree/Sources/subtitle-tests/SubtitleTrackTests.swift
    /tmp/packet-proof-3lm2q_wv/tree/Sources/subtitle-tests/ASSTests.swift
    /tmp/packet-proof-3lm2q_wv/tree/Sources/subtitle-tests/SubtitlePlanTests.swift
warning: 'tree': found 4 file(s) which are unhandled; explicitly declare them as resources or exclude from the target
    /tmp/packet-proof-3lm2q_wv/tree/Sources/subtitle-tests/SRTTests.swift
    /tmp/packet-proof-3lm2q_wv/tree/Sources/subtitle-tests/SubtitleTrackTests.swift
    /tmp/packet-proof-3lm2q_wv/tree/Sources/subtitle-tests/SubtitlePlanTests.swift
    /tmp/packet-proof-3lm2q_wv/tree/Sources/subtitle-tests/SubtitleControllerTests.swift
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
/tmp/packet-proof-3lm2q_wv/tree/Sources/GorAVPlaybackCore/CoreSeekDriver.swift:80:103: warning: code after 'return' will never be executed
        catch SeekRefusal.legacyRejected(let r) { return .admissionRefused(reason: .legacyRejected) ; _ = r }
                                                                                                      ^
[23/57] Compiling GorAVPlaybackCore ColorStage.swift
/tmp/packet-proof-3lm2q_wv/tree/Sources/GorAVPlaybackCore/CoreSeekDriver.swift:80:103: warning: code after 'return' will never be executed
        catch SeekRefusal.legacyRejected(let r) { return .admissionRefused(reason: .legacyRejected) ; _ = r }
                                                                                                      ^
[24/57] Compiling GorAVPlaybackCore ControlBus.swift
/tmp/packet-proof-3lm2q_wv/tree/Sources/GorAVPlaybackCore/CoreSeekDriver.swift:80:103: warning: code after 'return' will never be executed
        catch SeekRefusal.legacyRejected(let r) { return .admissionRefused(reason: .legacyRejected) ; _ = r }
                                                                                                      ^
[25/57] Compiling GorAVPlaybackCore CoreSeekDriver.swift
/tmp/packet-proof-3lm2q_wv/tree/Sources/GorAVPlaybackCore/CoreSeekDriver.swift:80:103: warning: code after 'return' will never be executed
        catch SeekRefusal.legacyRejected(let r) { return .admissionRefused(reason: .legacyRejected) ; _ = r }
                                                                                                      ^
[26/57] Compiling GorAVPlaybackCore CropStage.swift
/tmp/packet-proof-3lm2q_wv/tree/Sources/GorAVPlaybackCore/CoreSeekDriver.swift:80:103: warning: code after 'return' will never be executed
        catch SeekRefusal.legacyRejected(let r) { return .admissionRefused(reason: .legacyRejected) ; _ = r }
                                                                                                      ^
[27/57] Compiling GorAVPlaybackCore DecodeHeartbeat.swift
/tmp/packet-proof-3lm2q_wv/tree/Sources/GorAVPlaybackCore/CoreSeekDriver.swift:80:103: warning: code after 'return' will never be executed
        catch SeekRefusal.legacyRejected(let r) { return .admissionRefused(reason: .legacyRejected) ; _ = r }
                                                                                                      ^
[28/57] Compiling GorAVPlaybackCore DecodedFrameLeaseBridge.swift
/tmp/packet-proof-3lm2q_wv/tree/Sources/GorAVPlaybackCore/CoreSeekDriver.swift:80:103: warning: code after 'return' will never be executed
        catch SeekRefusal.legacyRejected(let r) { return .admissionRefused(reason: .legacyRejected) ; _ = r }
                                                                                                      ^
[29/57] Compiling GorAVPlaybackCore DecodedFrameTap.swift
/tmp/packet-proof-3lm2q_wv/tree/Sources/GorAVPlaybackCore/CoreSeekDriver.swift:80:103: warning: code after 'return' will never be executed
        catch SeekRefusal.legacyRejected(let r) { return .admissionRefused(reason: .legacyRejected) ; _ = r }
                                                                                                      ^
[30/57] Compiling GorAVPlaybackCore DecoderInventory.swift
/tmp/packet-proof-3lm2q_wv/tree/Sources/GorAVPlaybackCore/CoreSeekDriver.swift:80:103: warning: code after 'return' will never be executed
        catch SeekRefusal.legacyRejected(let r) { return .admissionRefused(reason: .legacyRejected) ; _ = r }
                                                                                                      ^
[31/57] Compiling GorAVPlaybackCore FrameLeaseStore.swift
/tmp/packet-proof-3lm2q_wv/tree/Sources/GorAVPlaybackCore/CoreSeekDriver.swift:80:103: warning: code after 'return' will never be executed
        catch SeekRefusal.legacyRejected(let r) { return .admissionRefused(reason: .legacyRejected) ; _ = r }
                                                                                                      ^
[32/57] Compiling GorAVPlaybackCore FrameUniformABI.swift
/tmp/packet-proof-3lm2q_wv/tree/Sources/GorAVPlaybackCore/CoreSeekDriver.swift:80:103: warning: code after 'return' will never be executed
        catch SeekRefusal.legacyRejected(let r) { return .admissionRefused(reason: .legacyRejected) ; _ = r }
                                                                                                      ^
[33/57] Compiling GorAVPlaybackCore HostTransform.swift
/tmp/packet-proof-3lm2q_wv/tree/Sources/GorAVPlaybackCore/CoreSeekDriver.swift:80:103: warning: code after 'return' will never be executed
        catch SeekRefusal.legacyRejected(let r) { return .admissionRefused(reason: .legacyRejected) ; _ = r }
                                                                                                      ^
[34/57] Compiling GorAVPlaybackCore Lane0Contract.swift
/tmp/packet-proof-3lm2q_wv/tree/Sources/GorAVPlaybackCore/CoreSeekDriver.swift:80:103: warning: code after 'return' will never be executed
        catch SeekRefusal.legacyRejected(let r) { return .admissionRefused(reason: .legacyRejected) ; _ = r }
                                                                                                      ^
[35/57] Compiling GorAVPlaybackCore LifetimeRegistry.swift
/tmp/packet-proof-3lm2q_wv/tree/Sources/GorAVPlaybackCore/CoreSeekDriver.swift:80:103: warning: code after 'return' will never be executed
        catch SeekRefusal.legacyRejected(let r) { return .admissionRefused(reason: .legacyRejected) ; _ = r }
                                                                                                      ^
[36/57] Compiling GorAVPlaybackCore ObservationSurface.swift
/tmp/packet-proof-3lm2q_wv/tree/Sources/GorAVPlaybackCore/CoreSeekDriver.swift:80:103: warning: code after 'return' will never be executed
        catch SeekRefusal.legacyRejected(let r) { return .admissionRefused(reason: .legacyRejected) ; _ = r }
                                                                                                      ^
[37/57] Compiling GorAVPlaybackCore PlayArguments.swift
/tmp/packet-proof-3lm2q_wv/tree/Sources/GorAVPlaybackCore/CoreSeekDriver.swift:80:103: warning: code after 'return' will never be executed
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
[56/60] Compiling uniform_packing_tests main.swift
[57/60] Emitting module uniform_packing_tests
[58/61] Wrapping AST for uniform-packing-tests for debugging
[59/61] Write Objects.LinkFileList
[60/61] Linking uniform-packing-tests
Build complete! (6.36s)
uniform-packing-tests: 9 PASS, 0 FAIL
```
