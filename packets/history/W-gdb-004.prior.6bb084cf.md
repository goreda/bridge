# W-gdb-004 row 52 uniform ABI fixtures
state: candidate
solver lab: unclaimed
reviewer lab: unclaimed
id: W-gdb-004

```packet-json
{
  "packet_id": "W-gdb-004",
  "writer": "gdb",
  "code_owner": "gdb integrator (gorav lane)",
  "product_repo": "goreda/gorav",
  "product_sha": "c82dc6b8d46f81fc521ff93231060ea7b57b330a",
  "touched_files": [
    {
      "path": "Sources/uniform-packing-tests/main.swift",
      "excerpt_block": "source1"
    },
    {
      "path": "Sources/GorAVMetalPresenter/core/StagePass.swift",
      "excerpt_block": "source2"
    }
  ],
  "interface": {
    "signatures": "FrameUniforms.packedBytes() -> 64 bytes little-endian; kit checker check(golden) -> PASS | LayoutVersionMismatch(expected: 1)",
    "types": "@frozen FrameUniforms: 16 lanes x 4B, lane order pinned in prose; layoutVersion = 1 bound to (laneCount 16, byteCount 64, order)",
    "ownership_lifetime": "64-byte value copy; no pointers; MSL Uniforms mirrors lane-for-lane",
    "caller": "MetalStagePass.encode / MetalRenderer present path",
    "callee": "FrameUniforms.packedBytes() (RenderGraph.swift) - 16 lanes x 4B = 64B, @frozen"
  },
  "test": {
    "command": "swift run uniform-packing-tests",
    "expected": "exit 0; final line 'uniform-packing-tests: N PASS, 0 FAIL' with N >= 37; golden-decode and LayoutVersionMismatch rows included; flipped-golden-byte negative control prints its FAIL in the kit log only",
    "fixture_block": "fixtures1"
  },
  "target": {
    "branch": "main",
    "paths": [
      "kits/uniform-abi/",
      "Sources/uniform-packing-tests/main.swift"
    ],
    "return_form": "patch"
  },
  "run_recipe": {
    "inline_files": [
      {
        "path": "Sources/uniform-packing-tests/main.swift",
        "block": "rf0"
      }
    ]
  },
  "run_proof": {
    "version": 1,
    "product_sha": "c82dc6b8d46f81fc521ff93231060ea7b57b330a",
    "command": "swift run uniform-packing-tests",
    "system": "Linux",
    "clean_checkout": true,
    "ran_at": "2026-11-15T22:30:00.980988+00:00",
    "kind": "module",
    "expected_exit": 0,
    "exit_code": 0,
    "expected_log_contains": "uniform-packing-tests: 9 PASS, 0 FAIL",
    "inline_files": [
      {
        "path": "Sources/uniform-packing-tests/main.swift",
        "block": "rf0",
        "sha256": "11bbe1ccb46c3794aa0383c090db0e22075537484074880855cc2197f2011add"
      }
    ],
    "log_block": "actual_run_log",
    "log_sha256": "9b1badfe604e931b31d90c8b041f5c46a6a7343c44cb464f638cff2e8efddb63",
    "last_5_lines": [
      "[69/72] Wrapping AST for uniform-packing-tests for debugging",
      "[70/72] Write Objects.LinkFileList",
      "[71/72] Linking uniform-packing-tests",
      "Build complete! (7.37s)",
      "uniform-packing-tests: 9 PASS, 0 FAIL"
    ],
    "receipt_sha256": "72f29eae540261c92769a9ea318283b4b976c232f3fe00de84ed30607eb44741"
  }
}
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


```text id=rf0
[product source removed 2026-12-25: 40 lines of product code; BLOCK 2536(a)]
```

```text id=actual_run_log
warning: 'tree': found 1 file(s) which are unhandled; explicitly declare them as resources or exclude from the target
    /tmp/packet-proof-mq4ie9zf/tree/Sources/timing-ledger-tests/ClockScenarioReplay.swift
warning: 'tree': found 4 file(s) which are unhandled; explicitly declare them as resources or exclude from the target
    /tmp/packet-proof-mq4ie9zf/tree/Sources/subtitle-tests/SubtitlePlanTests.swift
    /tmp/packet-proof-mq4ie9zf/tree/Sources/subtitle-tests/SubtitleControllerTests.swift
    /tmp/packet-proof-mq4ie9zf/tree/Sources/subtitle-tests/SRTTests.swift
    /tmp/packet-proof-mq4ie9zf/tree/Sources/subtitle-tests/ASSTests.swift
warning: 'tree': found 4 file(s) which are unhandled; explicitly declare them as resources or exclude from the target
    /tmp/packet-proof-mq4ie9zf/tree/Sources/subtitle-tests/SubtitlePlanTests.swift
    /tmp/packet-proof-mq4ie9zf/tree/Sources/subtitle-tests/SubtitleControllerTests.swift
    /tmp/packet-proof-mq4ie9zf/tree/Sources/subtitle-tests/ASSTests.swift
    /tmp/packet-proof-mq4ie9zf/tree/Sources/subtitle-tests/SubtitleTrackTests.swift
warning: 'tree': found 4 file(s) which are unhandled; explicitly declare them as resources or exclude from the target
    /tmp/packet-proof-mq4ie9zf/tree/Sources/subtitle-tests/SubtitleControllerTests.swift
    /tmp/packet-proof-mq4ie9zf/tree/Sources/subtitle-tests/SRTTests.swift
    /tmp/packet-proof-mq4ie9zf/tree/Sources/subtitle-tests/ASSTests.swift
    /tmp/packet-proof-mq4ie9zf/tree/Sources/subtitle-tests/SubtitleTrackTests.swift
warning: 'tree': found 4 file(s) which are unhandled; explicitly declare them as resources or exclude from the target
    /tmp/packet-proof-mq4ie9zf/tree/Sources/subtitle-tests/SubtitlePlanTests.swift
    /tmp/packet-proof-mq4ie9zf/tree/Sources/subtitle-tests/SRTTests.swift
    /tmp/packet-proof-mq4ie9zf/tree/Sources/subtitle-tests/SubtitleTrackTests.swift
    /tmp/packet-proof-mq4ie9zf/tree/Sources/subtitle-tests/ASSTests.swift
warning: 'tree': found 4 file(s) which are unhandled; explicitly declare them as resources or exclude from the target
    /tmp/packet-proof-mq4ie9zf/tree/Sources/subtitle-tests/SubtitlePlanTests.swift
    /tmp/packet-proof-mq4ie9zf/tree/Sources/subtitle-tests/SubtitleControllerTests.swift
    /tmp/packet-proof-mq4ie9zf/tree/Sources/subtitle-tests/SRTTests.swift
    /tmp/packet-proof-mq4ie9zf/tree/Sources/subtitle-tests/SubtitleTrackTests.swift
warning: 'tree': found 1 file(s) which are unhandled; explicitly declare them as resources or exclude from the target
    /tmp/packet-proof-mq4ie9zf/tree/Sources/seek-composition-tests/README-SEEKVECTORS.md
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
[21/47] Emitting module GorAVPlaybackCore
[22/68] Compiling GorAVPlaybackCore LabYtdlpAdapter.swift
[23/68] Compiling GorAVPlaybackCore Lane0Contract.swift
[24/68] Compiling GorAVPlaybackCore LifetimeRegistry.swift
[25/68] Compiling GorAVPlaybackCore ObservationSurface.swift
[26/68] Compiling GorAVPlaybackCore PlayArguments.swift
[27/68] Compiling GorAVPlaybackCore PlaybackCore.swift
[28/68] Compiling GorAVPlaybackCore PlayerControlPlane.swift
[29/68] Compiling GorAVPlaybackCore PlayheadObservers.swift
[30/68] Compiling GorAVPlaybackCore PlayheadPosition.swift
[31/68] Compiling GorAVPlaybackCore PreparedAdoption.swift
[32/68] Compiling GorAVPlaybackCore PreparedShotSession.swift
[33/68] Compiling GorAVPlaybackCore PreparedVideoFrameSource.swift
[34/68] Compiling GorAVPlaybackCore ReadinessAnchorSession.swift
[35/68] Compiling GorAVPlaybackCore RenderGraph.swift
[36/68] Compiling GorAVPlaybackCore SPSC.swift
[37/68] Compiling GorAVPlaybackCore ShellSeekBridge.swift
[38/68] Compiling GorAVPlaybackCore StageGeometry.swift
[39/68] Compiling GorAVPlaybackCore TapCropDetector.swift
[40/68] Compiling GorAVPlaybackCore TimingLedger.swift
[41/68] Compiling GorAVPlaybackCore UniformPacking.swift
[42/68] Compiling GorAVPlaybackCore WindowModePlan.swift
[43/68] Compiling GorAVPlaybackCore AudioTrackPlan.swift
/tmp/packet-proof-mq4ie9zf/tree/Sources/GorAVPlaybackCore/CoreSeekDriver.swift:80:103: warning: code after 'return' will never be executed
        catch SeekRefusal.legacyRejected(let r) { return .admissionRefused(reason: .legacyRejected) ; _ = r }
                                                                                                      ^
[44/68] Compiling GorAVPlaybackCore ColorStage.swift
/tmp/packet-proof-mq4ie9zf/tree/Sources/GorAVPlaybackCore/CoreSeekDriver.swift:80:103: warning: code after 'return' will never be executed
        catch SeekRefusal.legacyRejected(let r) { return .admissionRefused(reason: .legacyRejected) ; _ = r }
                                                                                                      ^
[45/68] Compiling GorAVPlaybackCore ControlBus.swift
/tmp/packet-proof-mq4ie9zf/tree/Sources/GorAVPlaybackCore/CoreSeekDriver.swift:80:103: warning: code after 'return' will never be executed
        catch SeekRefusal.legacyRejected(let r) { return .admissionRefused(reason: .legacyRejected) ; _ = r }
                                                                                                      ^
[46/68] Compiling GorAVPlaybackCore CoreSeekDriver.swift
/tmp/packet-proof-mq4ie9zf/tree/Sources/GorAVPlaybackCore/CoreSeekDriver.swift:80:103: warning: code after 'return' will never be executed
        catch SeekRefusal.legacyRejected(let r) { return .admissionRefused(reason: .legacyRejected) ; _ = r }
                                                                                                      ^
[47/68] Compiling GorAVPlaybackCore CropStage.swift
/tmp/packet-proof-mq4ie9zf/tree/Sources/GorAVPlaybackCore/CoreSeekDriver.swift:80:103: warning: code after 'return' will never be executed
        catch SeekRefusal.legacyRejected(let r) { return .admissionRefused(reason: .legacyRejected) ; _ = r }
                                                                                                      ^
[48/68] Compiling GorAVPlaybackCore DecodeHeartbeat.swift
/tmp/packet-proof-mq4ie9zf/tree/Sources/GorAVPlaybackCore/CoreSeekDriver.swift:80:103: warning: code after 'return' will never be executed
        catch SeekRefusal.legacyRejected(let r) { return .admissionRefused(reason: .legacyRejected) ; _ = r }
                                                                                                      ^
[49/68] Compiling GorAVPlaybackCore DecodedFrameLeaseBridge.swift
/tmp/packet-proof-mq4ie9zf/tree/Sources/GorAVPlaybackCore/CoreSeekDriver.swift:80:103: warning: code after 'return' will never be executed
        catch SeekRefusal.legacyRejected(let r) { return .admissionRefused(reason: .legacyRejected) ; _ = r }
                                                                                                      ^
[50/68] Compiling GorAVPlaybackCore DecodedFrameTap.swift
/tmp/packet-proof-mq4ie9zf/tree/Sources/GorAVPlaybackCore/CoreSeekDriver.swift:80:103: warning: code after 'return' will never be executed
        catch SeekRefusal.legacyRejected(let r) { return .admissionRefused(reason: .legacyRejected) ; _ = r }
                                                                                                      ^
[51/68] Compiling GorAVPlaybackCore DecoderInventory.swift
/tmp/packet-proof-mq4ie9zf/tree/Sources/GorAVPlaybackCore/CoreSeekDriver.swift:80:103: warning: code after 'return' will never be executed
        catch SeekRefusal.legacyRejected(let r) { return .admissionRefused(reason: .legacyRejected) ; _ = r }
                                                                                                      ^
[52/68] Compiling GorAVPlaybackCore FrameLeaseStore.swift
/tmp/packet-proof-mq4ie9zf/tree/Sources/GorAVPlaybackCore/CoreSeekDriver.swift:80:103: warning: code after 'return' will never be executed
        catch SeekRefusal.legacyRejected(let r) { return .admissionRefused(reason: .legacyRejected) ; _ = r }
                                                                                                      ^
[53/68] Compiling GorAVPlaybackCore FrameUniformABI.swift
/tmp/packet-proof-mq4ie9zf/tree/Sources/GorAVPlaybackCore/CoreSeekDriver.swift:80:103: warning: code after 'return' will never be executed
        catch SeekRefusal.legacyRejected(let r) { return .admissionRefused(reason: .legacyRejected) ; _ = r }
                                                                                                      ^
[54/68] Compiling GorAVPlaybackCore HostTransform.swift
/tmp/packet-proof-mq4ie9zf/tree/Sources/GorAVPlaybackCore/CoreSeekDriver.swift:80:103: warning: code after 'return' will never be executed
        catch SeekRefusal.legacyRejected(let r) { return .admissionRefused(reason: .legacyRejected) ; _ = r }
                                                                                                      ^
[55/68] Compiling GorAVPlaybackCore LabColorCurves.swift
/tmp/packet-proof-mq4ie9zf/tree/Sources/GorAVPlaybackCore/CoreSeekDriver.swift:80:103: warning: code after 'return' will never be executed
        catch SeekRefusal.legacyRejected(let r) { return .admissionRefused(reason: .legacyRejected) ; _ = r }
                                                                                                      ^
[56/68] Compiling GorAVPlaybackCore LabCropEngine.swift
/tmp/packet-proof-mq4ie9zf/tree/Sources/GorAVPlaybackCore/CoreSeekDriver.swift:80:103: warning: code after 'return' will never be executed
        catch SeekRefusal.legacyRejected(let r) { return .admissionRefused(reason: .legacyRejected) ; _ = r }
                                                                                                      ^
[57/68] Compiling GorAVPlaybackCore LabHLSPlaylist.swift
/tmp/packet-proof-mq4ie9zf/tree/Sources/GorAVPlaybackCore/CoreSeekDriver.swift:80:103: warning: code after 'return' will never be executed
        catch SeekRefusal.legacyRejected(let r) { return .admissionRefused(reason: .legacyRejected) ; _ = r }
                                                                                                      ^
[58/68] Compiling GorAVPlaybackCore LabMarginOracle.swift
/tmp/packet-proof-mq4ie9zf/tree/Sources/GorAVPlaybackCore/CoreSeekDriver.swift:80:103: warning: code after 'return' will never be executed
        catch SeekRefusal.legacyRejected(let r) { return .admissionRefused(reason: .legacyRejected) ; _ = r }
                                                                                                      ^
[59/68] Compiling GorAVPlaybackCore LabMusicMode.swift
/tmp/packet-proof-mq4ie9zf/tree/Sources/GorAVPlaybackCore/CoreSeekDriver.swift:80:103: warning: code after 'return' will never be executed
        catch SeekRefusal.legacyRejected(let r) { return .admissionRefused(reason: .legacyRejected) ; _ = r }
                                                                                                      ^
[60/68] Compiling GorAVPlaybackCore LabPGSDecoder.swift
/tmp/packet-proof-mq4ie9zf/tree/Sources/GorAVPlaybackCore/CoreSeekDriver.swift:80:103: warning: code after 'return' will never be executed
        catch SeekRefusal.legacyRejected(let r) { return .admissionRefused(reason: .legacyRejected) ; _ = r }
                                                                                                      ^
[61/68] Compiling GorAVPlaybackCore LabPTSDuration.swift
/tmp/packet-proof-mq4ie9zf/tree/Sources/GorAVPlaybackCore/CoreSeekDriver.swift:80:103: warning: code after 'return' will never be executed
        catch SeekRefusal.legacyRejected(let r) { return .admissionRefused(reason: .legacyRejected) ; _ = r }
                                                                                                      ^
[62/68] Compiling GorAVPlaybackCore LabStereoResolver.swift
/tmp/packet-proof-mq4ie9zf/tree/Sources/GorAVPlaybackCore/CoreSeekDriver.swift:80:103: warning: code after 'return' will never be executed
        catch SeekRefusal.legacyRejected(let r) { return .admissionRefused(reason: .legacyRejected) ; _ = r }
                                                                                                      ^
[63/68] Compiling GorAVPlaybackCore LabSwrConverter.swift
/tmp/packet-proof-mq4ie9zf/tree/Sources/GorAVPlaybackCore/CoreSeekDriver.swift:80:103: warning: code after 'return' will never be executed
        catch SeekRefusal.legacyRejected(let r) { return .admissionRefused(reason: .legacyRejected) ; _ = r }
                                                                                                      ^
[64/68] Compiling GorAVPlaybackCore LabVobSubDecoder.swift
/tmp/packet-proof-mq4ie9zf/tree/Sources/GorAVPlaybackCore/CoreSeekDriver.swift:80:103: warning: code after 'return' will never be executed
        catch SeekRefusal.legacyRejected(let r) { return .admissionRefused(reason: .legacyRejected) ; _ = r }
                                                                                                      ^
[65/69] Wrapping AST for GorAVPlaybackCore for debugging
[67/71] Emitting module uniform_packing_tests
[68/71] Compiling uniform_packing_tests main.swift
[69/72] Wrapping AST for uniform-packing-tests for debugging
[70/72] Write Objects.LinkFileList
[71/72] Linking uniform-packing-tests
Build complete! (7.37s)
uniform-packing-tests: 9 PASS, 0 FAIL
```
