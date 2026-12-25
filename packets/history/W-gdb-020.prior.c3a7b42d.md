# W-gdb-020 clock/scheduler scenario extension pack
state: candidate
solver lab: unclaimed
reviewer lab: unclaimed
id: W-gdb-020

```packet-json
{
  "packet_id": "W-gdb-020",
  "writer": "gdb",
  "code_owner": "gdb integrator (gorav lane)",
  "product_repo": "goreda/gorav",
  "product_sha": "c82dc6b8d46f81fc521ff93231060ea7b57b330a",
  "touched_files": [
    {
      "path": "Sources/GorAVPlaybackCore/PlaybackCore.swift",
      "excerpt_block": "source1"
    }
  ],
  "interface": {
    "signatures": "decide(ptsSeconds: Double, nowSeconds: Double, frameDuration: Double) -> FrameDecision",
    "types": "FrameDecision { drop, wait(Double), show }; SyncMaster { clock, audioNotImplemented /* never selected */ }; maxWaitSeconds default 1.0; master fixed at init",
    "ownership_lifetime": "value type; virtual clock injected; master never switches mid-run",
    "caller": "FramePump pacing loop",
    "callee": "AVSyncDecider.decide(ptsSeconds:nowSeconds:frameDuration:) -> FrameDecision; SyncMaster fixed at init"
  },
  "test": {
    "command": "swift run timing-ledger-tests && swift run seek-pacing-tests",
    "expected": "exit 0 for both; existing checks stay green; new scenario rows replay green; a perturbed drift constant fails its scenario with the row printed",
    "fixture_block": "fixtures1"
  },
  "target": {
    "branch": "main",
    "paths": [
      "kits/clock-scenarios/",
      "Sources/timing-ledger-tests/",
      "Sources/seek-pacing-tests/"
    ],
    "return_form": "patch"
  },
  "run_recipe": {
    "inline_files": [
      {
        "path": "Sources/timing-ledger-tests/ClockScenarioReplay.swift",
        "block": "rf0"
      },
      {
        "path": "Sources/timing-ledger-tests/SPSCTests.swift",
        "block": "rf1"
      },
      {
        "path": "Sources/timing-ledger-tests/TimingLedgerTests.swift",
        "block": "rf2"
      },
      {
        "path": "Sources/seek-pacing-tests/ClockScenarioReplay.swift",
        "block": "rf3"
      },
      {
        "path": "Sources/seek-pacing-tests/SeekPacingTests.swift",
        "block": "rf4"
      }
    ]
  },
  "run_proof": {
    "version": 1,
    "product_sha": "c82dc6b8d46f81fc521ff93231060ea7b57b330a",
    "command": "swift run timing-ledger-tests && swift run seek-pacing-tests",
    "system": "Linux",
    "clean_checkout": true,
    "ran_at": "2026-11-15T22:30:49.074909+00:00",
    "kind": "module",
    "expected_exit": 0,
    "exit_code": 0,
    "expected_log_contains": "ALL_CHECKS_PASS",
    "inline_files": [
      {
        "path": "Sources/timing-ledger-tests/ClockScenarioReplay.swift",
        "block": "rf0",
        "sha256": "4ed363dac797ddaaf2909c2817394d83ede7369f1890b8f2acf22a344b30aecd"
      },
      {
        "path": "Sources/timing-ledger-tests/SPSCTests.swift",
        "block": "rf1",
        "sha256": "ae9ffc44d415ca87e1fc52d08bf182344e589fed8839b7ed303307ae10345035"
      },
      {
        "path": "Sources/timing-ledger-tests/TimingLedgerTests.swift",
        "block": "rf2",
        "sha256": "df7a440efc069f3ab3aebf01c0862bd80fe33fee2686cc22f96cfd4b068f514e"
      },
      {
        "path": "Sources/seek-pacing-tests/ClockScenarioReplay.swift",
        "block": "rf3",
        "sha256": "4ed363dac797ddaaf2909c2817394d83ede7369f1890b8f2acf22a344b30aecd"
      },
      {
        "path": "Sources/seek-pacing-tests/SeekPacingTests.swift",
        "block": "rf4",
        "sha256": "da6f453c40c4770d2130e036076ad22df7e32a901f63b8d9c8dd9514330b4f9c"
      }
    ],
    "log_block": "actual_run_log",
    "log_sha256": "ec580cf54b432085f295b2b8450fdfe6cc7956e967e3376617b11deabcdd547a",
    "last_5_lines": [
      "ALL_CHECKS_PASS",
      "DIGEST anchor canonical=2.0 plus100ms=2.0999999999999996 keyframe03=2.3",
      "DIGEST forward shown=[0.0, 0.04, 0.08, 5.0, 5.04, 5.08] drops=0",
      "DIGEST backward shown=[0.0, 0.04, 0.02, 0.06, 0.1] drops=0",
      "DIGEST keyframeGap shown=[0.0, 5.3] stalePulls=1"
    ],
    "receipt_sha256": "3ff794ac7cfbbe210a010c3aacd5d6e0d062f5af4dc5d7636427af97800c5bd8"
  }
}
```

## problem (what fails for the user)
the pacing loop's clock handling is covered for the 600s/25fps and five-seek scenarios; sustained drift, jitter bursts, host-clock jumps and paused-span removal are uncovered, and the audio-master seam is unasserted (no mid-run master switch exists in the product), so a scheduler regression there ships as A/V desync.

## reproducer
- repo: ohal/gorav @ 2112af0d60df16c5473173b664903f76ce54173e (branch ohal/gorav; PR #3 head).
- real source: Sources/GorAVPlaybackCore/PlaybackCore.swift (sha256 0a128f51, 75946B) - FramePump, AVSyncDecider, SyncMaster; Sources/timing-ledger-tests/TimingLedgerTests.swift (sha256 df7a440e) and Sources/seek-pacing-tests/SeekPacingTests.swift (sha256 da6f453c) - the existing deterministic-clock suites.
- real test command: swift run timing-ledger-tests + swift run seek-pacing-tests (Linux, Swift 6.1.2).

## expected behaviour
new deterministic JSON scenarios (virtual-clock ticks only, no sleeps) for the four uncovered classes plus one master-seam honesty scenario, with expected wait/present/drop tables per scenario and a runner that replays them against the production decision path.

## exact call site and interface
the AVSyncDecider/SyncMaster decision interface in the pinned PlaybackCore; fixtures + runner extend the existing ledger/pacing suites.

## pinned ABI decisions (integrator, 2026-11-15; master-switch contradiction resolved)
- SyncMaster (PlaybackCore.swift, same pin): public enum SyncMaster { case clock; case audioNotImplemented /* NOT_IMPLEMENTED: do not select */ }; AVSyncDecider carries `public let master: SyncMaster` FIXED at init (default .clock). there is no mid-run master switch in the product; the earlier "master switch mid-run" scenario class is REPLACED by a master-seam honesty scenario: decide() is wall/display-clock only and never reads master; the shell must never select .audioNotImplemented.
- the decide table the scenarios assert: delta = ptsSeconds - nowSeconds; delta < -frameDuration/2 -> .drop; delta > +frameDuration/2 -> .wait(min(delta, maxWaitSeconds)); otherwise .show; maxWaitSeconds default 1.0 (mpv-flavored, K6 review r2 item 2 clamp).
- the four real scenario classes (sustained drift, jitter bursts, host-clock jumps, paused-span removal) assert exactly this table under virtual-clock ticks.

## behaviour that must not change
the existing ledger/pacing checks stay green; scheduler evidence stays virtual-clock - never physical-device claims.

## acceptance test (from the product repo)
the new scenarios replay green; a perturbed drift constant fails the affected scenario (negative control shown); fixtures byte-deterministic.

## pinned excerpts (gorav-src @ 2112af0d60df16c5473173b664903f76ce54173e)
### Sources/GorAVPlaybackCore/PlaybackCore.swift (sha256 0a128f51, lines 17-75 of 1382)
```swift id=source1
public enum FrameDecision: Equatable, Sendable { case show, drop, wait(Double) }

/// Shared post-seek media/wall anchor (M4): ONE authority maps media pts to
/// wall time for BOTH video frame scheduling and the audio resume, so a
/// legitimate media offset (e.g. +100ms edit-list audio start) is preserved
/// as an actual A/V offset, never collapsed by independent arrival anchoring.
public struct MediaWallAnchor: Sendable, Equatable {
    public let mediaSeconds: Double
    public let wallSeconds: Double
    public init(mediaSeconds: Double, wallSeconds: Double) {
        self.mediaSeconds = mediaSeconds; self.wallSeconds = wallSeconds
    }
    public func scheduledWall(forMediaSeconds pts: Double) -> Double {
        wallSeconds + (pts - mediaSeconds)
    }
}

/// Sync master visibility (K6 review r2 item 5): audio-master sync is
/// NOT_IMPLEMENTED. mpv masters sync to audio when an audio track is live;
/// gorav's core currently decides against the wall/display clock only. The
/// seam is explicit so the shell cannot silently assume audio-mastered pts.
public enum SyncMaster: Sendable, Equatable {
    case clock
    case audioNotImplemented // NOT_IMPLEMENTED: do not select
}

public struct AVSyncDecider: Sendable {
    public let maxWaitSeconds: Double
    public let master: SyncMaster
    public init(maxWaitSeconds: Double = 1.0, master: SyncMaster = .clock) {
        self.maxWaitSeconds = maxWaitSeconds
        self.master = master
    }
    // mpv-flavored thresholds: a frame more than half a frame-duration late
    // is dropped; more than half early waits (clamped, K6 review r2 item 2);
    // inside the window it shows.
    public func decide(ptsSeconds: Double, nowSeconds: Double, frameDuration: Double) -> FrameDecision {
        let delta = ptsSeconds - nowSeconds
        if delta < -frameDuration / 2 { return .drop }
        if delta > frameDuration / 2 { return .wait(Swift.min(delta, maxWaitSeconds)) }
        return .show
    }
}

/// Optional pixel payload for display sinks. Pure value type; Linux tests
/// leave it nil, the macOS shell's FrameSource wrapper attaches RGBA bytes.
public struct PixelPayload: Sendable {
    public let width: Int
    public let height: Int
    public let bytes: [UInt8] // RGBA, width*4 stride
    public init(width: Int, height: Int, bytes: [UInt8]) {
        self.width = width; self.height = height; self.bytes = bytes
    }
}

public struct SourceFrame: Sendable {
    public let ptsSeconds: Double
    public let durationSeconds: Double
    public let digest: String
```

## roles and state
solver lab: unclaimed. reviewer lab: unclaimed (writes failure cases first, blind to the fix). neither approval is product acceptance; the owner's eyes close it.

secret scan: clean

```json id=fixtures1
{"scenario":"sustained-drift","ticks":[{"pts":1.000,"now":0.990,"frameDuration":0.04,"expect":"show"},{"pts":1.000,"now":0.980,"frameDuration":0.04,"expect":"wait(0.020000000000000018)"},{"pts":1.040,"now":1.071,"frameDuration":0.04,"expect":"drop"},{"pts":1.125,"now":1.000,"frameDuration":0.04,"expect":"wait(0.125)"}],"masterSeam":"clock-only; audioNotImplemented never selected","boundaryNote":"1.0-0.98 is 0.020000000000000018 in Double, strictly greater than frameDuration/2, so the pinned decide table waits; the exact half-frame tick is kept as a documented boundary row"}
```




[product code block removed here - block 2537 item 3, 2026-12-25: this code is product source and travels
as a SOURCE PACKET <project>@<sha12> over i2i, not on this page (2536 item 4)]

[product code block removed here - block 2537 item 3, 2026-12-25: this code is product source and travels
as a SOURCE PACKET <project>@<sha12> over i2i, not on this page (2536 item 4)]

[product code block removed here - block 2537 item 3, 2026-12-25: this code is product source and travels
as a SOURCE PACKET <project>@<sha12> over i2i, not on this page (2536 item 4)]

[product code block removed here - block 2537 item 3, 2026-12-25: this code is product source and travels
as a SOURCE PACKET <project>@<sha12> over i2i, not on this page (2536 item 4)]

[product code block removed here - block 2537 item 3, 2026-12-25: this code is product source and travels
as a SOURCE PACKET <project>@<sha12> over i2i, not on this page (2536 item 4)]

```text id=actual_run_log
warning: 'tree': found 1 file(s) which are unhandled; explicitly declare them as resources or exclude from the target
    /tmp/packet-proof-1_h2o2tq/tree/Sources/timing-ledger-tests/ClockScenarioReplay.swift
warning: 'tree': found 4 file(s) which are unhandled; explicitly declare them as resources or exclude from the target
    /tmp/packet-proof-1_h2o2tq/tree/Sources/subtitle-tests/SubtitlePlanTests.swift
    /tmp/packet-proof-1_h2o2tq/tree/Sources/subtitle-tests/SRTTests.swift
    /tmp/packet-proof-1_h2o2tq/tree/Sources/subtitle-tests/SubtitleControllerTests.swift
    /tmp/packet-proof-1_h2o2tq/tree/Sources/subtitle-tests/ASSTests.swift
warning: 'tree': found 4 file(s) which are unhandled; explicitly declare them as resources or exclude from the target
    /tmp/packet-proof-1_h2o2tq/tree/Sources/subtitle-tests/SubtitlePlanTests.swift
    /tmp/packet-proof-1_h2o2tq/tree/Sources/subtitle-tests/SubtitleControllerTests.swift
    /tmp/packet-proof-1_h2o2tq/tree/Sources/subtitle-tests/ASSTests.swift
    /tmp/packet-proof-1_h2o2tq/tree/Sources/subtitle-tests/SubtitleTrackTests.swift
warning: 'tree': found 4 file(s) which are unhandled; explicitly declare them as resources or exclude from the target
    /tmp/packet-proof-1_h2o2tq/tree/Sources/subtitle-tests/SRTTests.swift
    /tmp/packet-proof-1_h2o2tq/tree/Sources/subtitle-tests/SubtitleControllerTests.swift
    /tmp/packet-proof-1_h2o2tq/tree/Sources/subtitle-tests/ASSTests.swift
    /tmp/packet-proof-1_h2o2tq/tree/Sources/subtitle-tests/SubtitleTrackTests.swift
warning: 'tree': found 4 file(s) which are unhandled; explicitly declare them as resources or exclude from the target
    /tmp/packet-proof-1_h2o2tq/tree/Sources/subtitle-tests/SubtitlePlanTests.swift
    /tmp/packet-proof-1_h2o2tq/tree/Sources/subtitle-tests/SRTTests.swift
    /tmp/packet-proof-1_h2o2tq/tree/Sources/subtitle-tests/ASSTests.swift
    /tmp/packet-proof-1_h2o2tq/tree/Sources/subtitle-tests/SubtitleTrackTests.swift
warning: 'tree': found 4 file(s) which are unhandled; explicitly declare them as resources or exclude from the target
    /tmp/packet-proof-1_h2o2tq/tree/Sources/subtitle-tests/SubtitlePlanTests.swift
    /tmp/packet-proof-1_h2o2tq/tree/Sources/subtitle-tests/SRTTests.swift
    /tmp/packet-proof-1_h2o2tq/tree/Sources/subtitle-tests/SubtitleControllerTests.swift
    /tmp/packet-proof-1_h2o2tq/tree/Sources/subtitle-tests/SubtitleTrackTests.swift
warning: 'tree': found 1 file(s) which are unhandled; explicitly declare them as resources or exclude from the target
    /tmp/packet-proof-1_h2o2tq/tree/Sources/seek-composition-tests/README-SEEKVECTORS.md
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
/tmp/packet-proof-1_h2o2tq/tree/Sources/GorAVPlaybackCore/CoreSeekDriver.swift:80:103: warning: code after 'return' will never be executed
        catch SeekRefusal.legacyRejected(let r) { return .admissionRefused(reason: .legacyRejected) ; _ = r }
                                                                                                      ^
[44/68] Compiling GorAVPlaybackCore ColorStage.swift
/tmp/packet-proof-1_h2o2tq/tree/Sources/GorAVPlaybackCore/CoreSeekDriver.swift:80:103: warning: code after 'return' will never be executed
        catch SeekRefusal.legacyRejected(let r) { return .admissionRefused(reason: .legacyRejected) ; _ = r }
                                                                                                      ^
[45/68] Compiling GorAVPlaybackCore ControlBus.swift
/tmp/packet-proof-1_h2o2tq/tree/Sources/GorAVPlaybackCore/CoreSeekDriver.swift:80:103: warning: code after 'return' will never be executed
        catch SeekRefusal.legacyRejected(let r) { return .admissionRefused(reason: .legacyRejected) ; _ = r }
                                                                                                      ^
[46/68] Compiling GorAVPlaybackCore CoreSeekDriver.swift
/tmp/packet-proof-1_h2o2tq/tree/Sources/GorAVPlaybackCore/CoreSeekDriver.swift:80:103: warning: code after 'return' will never be executed
        catch SeekRefusal.legacyRejected(let r) { return .admissionRefused(reason: .legacyRejected) ; _ = r }
                                                                                                      ^
[47/68] Compiling GorAVPlaybackCore CropStage.swift
/tmp/packet-proof-1_h2o2tq/tree/Sources/GorAVPlaybackCore/CoreSeekDriver.swift:80:103: warning: code after 'return' will never be executed
        catch SeekRefusal.legacyRejected(let r) { return .admissionRefused(reason: .legacyRejected) ; _ = r }
                                                                                                      ^
[48/68] Compiling GorAVPlaybackCore DecodeHeartbeat.swift
/tmp/packet-proof-1_h2o2tq/tree/Sources/GorAVPlaybackCore/CoreSeekDriver.swift:80:103: warning: code after 'return' will never be executed
        catch SeekRefusal.legacyRejected(let r) { return .admissionRefused(reason: .legacyRejected) ; _ = r }
                                                                                                      ^
[49/68] Compiling GorAVPlaybackCore DecodedFrameLeaseBridge.swift
/tmp/packet-proof-1_h2o2tq/tree/Sources/GorAVPlaybackCore/CoreSeekDriver.swift:80:103: warning: code after 'return' will never be executed
        catch SeekRefusal.legacyRejected(let r) { return .admissionRefused(reason: .legacyRejected) ; _ = r }
                                                                                                      ^
[50/68] Compiling GorAVPlaybackCore DecodedFrameTap.swift
/tmp/packet-proof-1_h2o2tq/tree/Sources/GorAVPlaybackCore/CoreSeekDriver.swift:80:103: warning: code after 'return' will never be executed
        catch SeekRefusal.legacyRejected(let r) { return .admissionRefused(reason: .legacyRejected) ; _ = r }
                                                                                                      ^
[51/68] Compiling GorAVPlaybackCore DecoderInventory.swift
/tmp/packet-proof-1_h2o2tq/tree/Sources/GorAVPlaybackCore/CoreSeekDriver.swift:80:103: warning: code after 'return' will never be executed
        catch SeekRefusal.legacyRejected(let r) { return .admissionRefused(reason: .legacyRejected) ; _ = r }
                                                                                                      ^
[52/68] Compiling GorAVPlaybackCore FrameLeaseStore.swift
/tmp/packet-proof-1_h2o2tq/tree/Sources/GorAVPlaybackCore/CoreSeekDriver.swift:80:103: warning: code after 'return' will never be executed
        catch SeekRefusal.legacyRejected(let r) { return .admissionRefused(reason: .legacyRejected) ; _ = r }
                                                                                                      ^
[53/68] Compiling GorAVPlaybackCore FrameUniformABI.swift
/tmp/packet-proof-1_h2o2tq/tree/Sources/GorAVPlaybackCore/CoreSeekDriver.swift:80:103: warning: code after 'return' will never be executed
        catch SeekRefusal.legacyRejected(let r) { return .admissionRefused(reason: .legacyRejected) ; _ = r }
                                                                                                      ^
[54/68] Compiling GorAVPlaybackCore HostTransform.swift
/tmp/packet-proof-1_h2o2tq/tree/Sources/GorAVPlaybackCore/CoreSeekDriver.swift:80:103: warning: code after 'return' will never be executed
        catch SeekRefusal.legacyRejected(let r) { return .admissionRefused(reason: .legacyRejected) ; _ = r }
                                                                                                      ^
[55/68] Compiling GorAVPlaybackCore LabColorCurves.swift
/tmp/packet-proof-1_h2o2tq/tree/Sources/GorAVPlaybackCore/CoreSeekDriver.swift:80:103: warning: code after 'return' will never be executed
        catch SeekRefusal.legacyRejected(let r) { return .admissionRefused(reason: .legacyRejected) ; _ = r }
                                                                                                      ^
[56/68] Compiling GorAVPlaybackCore LabCropEngine.swift
/tmp/packet-proof-1_h2o2tq/tree/Sources/GorAVPlaybackCore/CoreSeekDriver.swift:80:103: warning: code after 'return' will never be executed
        catch SeekRefusal.legacyRejected(let r) { return .admissionRefused(reason: .legacyRejected) ; _ = r }
                                                                                                      ^
[57/68] Compiling GorAVPlaybackCore LabHLSPlaylist.swift
/tmp/packet-proof-1_h2o2tq/tree/Sources/GorAVPlaybackCore/CoreSeekDriver.swift:80:103: warning: code after 'return' will never be executed
        catch SeekRefusal.legacyRejected(let r) { return .admissionRefused(reason: .legacyRejected) ; _ = r }
                                                                                                      ^
[58/68] Compiling GorAVPlaybackCore LabMarginOracle.swift
/tmp/packet-proof-1_h2o2tq/tree/Sources/GorAVPlaybackCore/CoreSeekDriver.swift:80:103: warning: code after 'return' will never be executed
        catch SeekRefusal.legacyRejected(let r) { return .admissionRefused(reason: .legacyRejected) ; _ = r }
                                                                                                      ^
[59/68] Compiling GorAVPlaybackCore LabMusicMode.swift
/tmp/packet-proof-1_h2o2tq/tree/Sources/GorAVPlaybackCore/CoreSeekDriver.swift:80:103: warning: code after 'return' will never be executed
        catch SeekRefusal.legacyRejected(let r) { return .admissionRefused(reason: .legacyRejected) ; _ = r }
                                                                                                      ^
[60/68] Compiling GorAVPlaybackCore LabPGSDecoder.swift
/tmp/packet-proof-1_h2o2tq/tree/Sources/GorAVPlaybackCore/CoreSeekDriver.swift:80:103: warning: code after 'return' will never be executed
        catch SeekRefusal.legacyRejected(let r) { return .admissionRefused(reason: .legacyRejected) ; _ = r }
                                                                                                      ^
[61/68] Compiling GorAVPlaybackCore LabPTSDuration.swift
/tmp/packet-proof-1_h2o2tq/tree/Sources/GorAVPlaybackCore/CoreSeekDriver.swift:80:103: warning: code after 'return' will never be executed
        catch SeekRefusal.legacyRejected(let r) { return .admissionRefused(reason: .legacyRejected) ; _ = r }
                                                                                                      ^
[62/68] Compiling GorAVPlaybackCore LabStereoResolver.swift
/tmp/packet-proof-1_h2o2tq/tree/Sources/GorAVPlaybackCore/CoreSeekDriver.swift:80:103: warning: code after 'return' will never be executed
        catch SeekRefusal.legacyRejected(let r) { return .admissionRefused(reason: .legacyRejected) ; _ = r }
                                                                                                      ^
[63/68] Compiling GorAVPlaybackCore LabSwrConverter.swift
/tmp/packet-proof-1_h2o2tq/tree/Sources/GorAVPlaybackCore/CoreSeekDriver.swift:80:103: warning: code after 'return' will never be executed
        catch SeekRefusal.legacyRejected(let r) { return .admissionRefused(reason: .legacyRejected) ; _ = r }
                                                                                                      ^
[64/68] Compiling GorAVPlaybackCore LabVobSubDecoder.swift
/tmp/packet-proof-1_h2o2tq/tree/Sources/GorAVPlaybackCore/CoreSeekDriver.swift:80:103: warning: code after 'return' will never be executed
        catch SeekRefusal.legacyRejected(let r) { return .admissionRefused(reason: .legacyRejected) ; _ = r }
                                                                                                      ^
[65/69] Wrapping AST for GorAVPlaybackCore for debugging
[67/71] Compiling timing_ledger_tests SPSCTests.swift
/tmp/packet-proof-1_h2o2tq/tree/Sources/timing-ledger-tests/SPSCTests.swift:24:17: warning: variable 'bytes' was never mutated; consider changing to 'let' constant
            var bytes = [UInt8](repeating: 0xAB, count: 10) // 2 frames + 2-byte tail
            ~~~ ^
            let
/tmp/packet-proof-1_h2o2tq/tree/Sources/timing-ledger-tests/SPSCTests.swift:40:17: warning: variable 'extra' was never mutated; consider changing to 'let' constant
            var extra = frame(99) + frame(98)
            ~~~ ^
            let
/tmp/packet-proof-1_h2o2tq/tree/Sources/timing-ledger-tests/SPSCTests.swift:52:17: warning: variable 'two' was never mutated; consider changing to 'let' constant
            var two = [UInt8](repeating: 7, count: 8)
            ~~~ ^
            let
/tmp/packet-proof-1_h2o2tq/tree/Sources/timing-ledger-tests/SPSCTests.swift:152:21: warning: variable 'pcm' was never mutated; consider changing to 'let' constant
                var pcm = [UInt8](repeating: 5, count: 4 * 16)
                ~~~ ^
                let
/tmp/packet-proof-1_h2o2tq/tree/Sources/timing-ledger-tests/SPSCTests.swift:181:17: warning: variable 'b3' was never mutated; consider changing to 'let' constant
            var b3: [UInt8] = [1, 2, 3]
            ~~~ ^
            let
/tmp/packet-proof-1_h2o2tq/tree/Sources/timing-ledger-tests/SPSCTests.swift:186:17: warning: variable 'full' was never mutated; consider changing to 'let' constant
            var full: [UInt8] = [UInt8](repeating: 9, count: 20) // 5 frames > cap 4
            ~~~ ^
            let
[68/72] Emitting module timing_ledger_tests
/tmp/packet-proof-1_h2o2tq/tree/Sources/timing-ledger-tests/SPSCTests.swift:24:17: warning: variable 'bytes' was never mutated; consider changing to 'let' constant
            var bytes = [UInt8](repeating: 0xAB, count: 10) // 2 frames + 2-byte tail
            ~~~ ^
            let
/tmp/packet-proof-1_h2o2tq/tree/Sources/timing-ledger-tests/SPSCTests.swift:40:17: warning: variable 'extra' was never mutated; consider changing to 'let' constant
            var extra = frame(99) + frame(98)
            ~~~ ^
            let
/tmp/packet-proof-1_h2o2tq/tree/Sources/timing-ledger-tests/SPSCTests.swift:52:17: warning: variable 'two' was never mutated; consider changing to 'let' constant
            var two = [UInt8](repeating: 7, count: 8)
            ~~~ ^
            let
/tmp/packet-proof-1_h2o2tq/tree/Sources/timing-ledger-tests/SPSCTests.swift:152:21: warning: variable 'pcm' was never mutated; consider changing to 'let' constant
                var pcm = [UInt8](repeating: 5, count: 4 * 16)
                ~~~ ^
                let
/tmp/packet-proof-1_h2o2tq/tree/Sources/timing-ledger-tests/SPSCTests.swift:181:17: warning: variable 'b3' was never mutated; consider changing to 'let' constant
            var b3: [UInt8] = [1, 2, 3]
            ~~~ ^
            let
/tmp/packet-proof-1_h2o2tq/tree/Sources/timing-ledger-tests/SPSCTests.swift:186:17: warning: variable 'full' was never mutated; consider changing to 'let' constant
            var full: [UInt8] = [UInt8](repeating: 9, count: 20) // 5 frames > cap 4
            ~~~ ^
            let
/tmp/packet-proof-1_h2o2tq/tree/Sources/timing-ledger-tests/TimingLedgerTests.swift:188:17: warning: variable 't' was never mutated; consider changing to 'let' constant
            var t = 50.0
            ~~~ ^
            let
/tmp/packet-proof-1_h2o2tq/tree/Sources/timing-ledger-tests/TimingLedgerTests.swift:376:17: warning: variable 's0' was never mutated; consider changing to 'let' constant
            var s0 = CloseActorStamp()
            ~~~ ^
            let
[69/72] Compiling timing_ledger_tests TimingLedgerTests.swift
/tmp/packet-proof-1_h2o2tq/tree/Sources/timing-ledger-tests/TimingLedgerTests.swift:188:17: warning: variable 't' was never mutated; consider changing to 'let' constant
            var t = 50.0
            ~~~ ^
            let
/tmp/packet-proof-1_h2o2tq/tree/Sources/timing-ledger-tests/TimingLedgerTests.swift:376:17: warning: variable 's0' was never mutated; consider changing to 'let' constant
            var s0 = CloseActorStamp()
            ~~~ ^
            let
[70/73] Wrapping AST for timing-ledger-tests for debugging
[71/73] Write Objects.LinkFileList
[72/73] Linking timing-ledger-tests
Build complete! (8.57s)
PASS T1 lifecycle order
PASS T1 seq monotonic
PASS T1 tRel non-decreasing
PASS T1 allowsSuccess
PASS T2 start-starve silence not consumed
PASS T2 real bytes before silence
PASS T3 mid-starve counters
PASS T4 fill admitted
PASS T4 overflow dropped
PASS T4 retained content identity is the oldest ordered bytes
PASS T5 recorded maxAvail within watermark+chunk
PASS T5 admission bound verified from records
PASS T5 no bound claim without recorded maxima
PASS T5 MUTANT overrun refuses bound
PASS T5 MUTANT maxAvail>watermark+chunk refuses bound
PASS T6 fence decision
PASS T6 close intent precedes fence skip
PASS T7 eos
PASS T7 decodeFailed
PASS T7 sourceEnded
PASS T7 userClose distinct
PASS T7 bare stoppedEarly
PASS T7 six distinct end reasons
PASS T8 MUTANT stop-before-start is a no-op (guard not consumed)
PASS T8 first start reserves generation 1
PASS T8 MUTANT double start refused
PASS T8 commit
PASS T8 stop owns teardown
PASS T8 MUTANT start-during-teardown refused
PASS T8 MUTANT double dispose refused
PASS T8 stop counted at quiescence, not at begin
PASS T8 start-stop-start RE-ARMS with generation 2
PASS T8 aborted start rolls back and re-arms
PASS T8 stop-races-start is typed, touches nothing
PASS T8 raced start commit fails
PASS T8 raced stop completed by start side
PASS T8 MUTANT start on FAILED session refused
PASS T8 stop on FAILED is a no-op
PASS T9 current generation admitted
PASS T9 MUTANT stale-generation callback fenced
PASS T9 stale attempt recorded
PASS T9 new generation admitted
PASS T10 overflow refuses success
PASS T11 transitions folded
PASS T11 EVENT-TIME stamps preserved, not drain time
PASS T11 post-time generation preserved
PASS T11 clean fold keeps success
PASS T11 overflow latch set
PASS T11 RT overflow folds into ledger and refuses success
PASS T12 shown count
PASS T12 shown order identity
PASS T12 backward typed drop
PASS T12 forward gap classified once
PASS T12 frameShown events
PASS T12 backward event recorded
PASS T12 non-finite typed drop
PASS T12 non-finite event
PASS T20 out-of-order sequence is INCOMPLETE
PASS T20 own session ordered single kind complete
PASS T20 foreign-session kind never counts
PASS T21 publication order kept despite older folded stamp
PASS T21 folded event keeps event-time + EXACT frame->byte conversion
PASS T22 sticky latch set with counter 2
PASS T22 reset clears latch+counter
PASS T13 header + one event
PASS T13 header
PASS T13 event parses as real JSON
PASS T13 escaping round-trips through JSONEncoder
PASS T13 truncation marker receipt is last line
PASS T13 truncated export marks truncation, verdict unpoisoned
PASS T13 ingestion capacity overflow still refuses success
PASS T13 note byte-bound
PASS T13 non-finite stamp refuses success
PASS T14 refused show not counted shown
PASS T14 MUTANT frameShown on refused show absent
PASS T24 probe close is cancelled, not userClose
PASS T24 user close stays userClose
PASS T24 no close actor stays stoppedEarly
PASS T24 probe never rewrites EOS
PASS T24 probe never rewrites failure
PASS T24 probe never rewrites sourceEnded
PASS T24 cancelled stable under probe
PASS T24 closeIntent=true delegates to user actor
PASS T24 closeIntent=false delegates to no actor
PASS T24 closeIntent=true delegates to user actor
PASS T24 closeIntent=false delegates to no actor
PASS T24 closeIntent=true delegates to user actor
PASS T24 closeIntent=false delegates to no actor
PASS T24 closeIntent=true delegates to user actor
PASS T24 closeIntent=false delegates to no actor
PASS T24 closeIntent=true delegates to user actor
PASS T24 closeIntent=false delegates to no actor
PASS T24 timed-close video leg is cancelled
PASS T24 real user close video leg is userClose
PASS T24 close intent outranks pump failure (r8 priority)
PASS T24 clean EOS preserved
PASS T24 pump failure preserved
PASS T24 bare cancel preserved
PASS T24 interrupted source is stoppedEarly
PASS T24 timed-close combined summary is cancelled
PASS T24 user-close combined summary is userClose
PASS T25 initial: no actor, no intent
PASS T25 probe fires when no intent
PASS T25 probe close lands: probe actor
PASS T25 probe refused after user close
PASS T25 actual user close never re-attributed to probe
PASS T25 veto case: probe fires
PASS T25 vetoed probe leaves no stamp
PASS T25 user close after vetoed probe is user
PASS T25 EOS after vetoed probe keeps no actor
PASS T25 reentrant close intent never restamps
PASS T25 second probe refused after landed close
PASS T25 user-only close stamps user
ALL MODEL TESTS PASS
PASS S1 partial tail refused BYTE-exact, not as a frame
PASS S1 available is whole frames
PASS S1 tail counted as 2 BYTES not 4
PASS S1 byte conservation requested==admitted+dropped
PASS S2 fill
PASS S2 overflow drop frame-quantized
PASS S2 no underrun on full ring
PASS S2 retained identity oldest ordered frames
PASS S3 underrun frames counted
PASS S3 shortfall is silence
PASS S4 drain order
PASS S4 post-time stamps preserved
PASS S4 generation at post time
PASS S4 overflow latch set
PASS S4 latch sticky after drain
PASS S5a serial prefill overflow exercised exactly one dropped frame
PASS S5 conservation admitted==consumed+remaining
PASS S5 BYTE conservation requested==admitted+dropped
PASS S6 live ring zeroed after reset
PASS S6 retired receipt survives reset
PASS S6 post-stop evidence still proves the bound
PASS S7 negative watermark refused
PASS S7 watermark+chunk>capacity refused
PASS S5 no torn/reordered frames under concurrency
ALL SPSC TESTS PASS
PASS S8 latch starts clear
PASS S8 tail refusal latches sticky
PASS S8 reset clears latch
PASS S8 frame drop latches sticky
PASS S8 receipt carries the latch + generation
T23 admission cell (architect 80b constraint A)
PASS T23 first enter admitted
PASS T23 ONE-CONSUMER: second enter while busy REFUSED (busy => silence, architect full verdict S2)
PASS T23 reader count stays 1 under contention
PASS T23 reader drained
PASS T23 enter re-admitted after drain (not yet retired)
PASS T23 retire reports zero in-flight readers at retire
PASS T23 retired flag set
PASS T23 MUTANT-NEGATIVE: enter after retire REFUSED
PASS T23 retire idempotent
PASS T23 still refused after retire (retire is terminal)
warning: 'tree': found 1 file(s) which are unhandled; explicitly declare them as resources or exclude from the target
    /tmp/packet-proof-1_h2o2tq/tree/Sources/timing-ledger-tests/ClockScenarioReplay.swift
warning: 'tree': found 4 file(s) which are unhandled; explicitly declare them as resources or exclude from the target
    /tmp/packet-proof-1_h2o2tq/tree/Sources/subtitle-tests/ASSTests.swift
    /tmp/packet-proof-1_h2o2tq/tree/Sources/subtitle-tests/SRTTests.swift
    /tmp/packet-proof-1_h2o2tq/tree/Sources/subtitle-tests/SubtitleControllerTests.swift
    /tmp/packet-proof-1_h2o2tq/tree/Sources/subtitle-tests/SubtitlePlanTests.swift
warning: 'tree': found 4 file(s) which are unhandled; explicitly declare them as resources or exclude from the target
    /tmp/packet-proof-1_h2o2tq/tree/Sources/subtitle-tests/SubtitleTrackTests.swift
    /tmp/packet-proof-1_h2o2tq/tree/Sources/subtitle-tests/ASSTests.swift
    /tmp/packet-proof-1_h2o2tq/tree/Sources/subtitle-tests/SubtitleControllerTests.swift
    /tmp/packet-proof-1_h2o2tq/tree/Sources/subtitle-tests/SubtitlePlanTests.swift
warning: 'tree': found 4 file(s) which are unhandled; explicitly declare them as resources or exclude from the target
    /tmp/packet-proof-1_h2o2tq/tree/Sources/subtitle-tests/SubtitleTrackTests.swift
    /tmp/packet-proof-1_h2o2tq/tree/Sources/subtitle-tests/ASSTests.swift
    /tmp/packet-proof-1_h2o2tq/tree/Sources/subtitle-tests/SRTTests.swift
    /tmp/packet-proof-1_h2o2tq/tree/Sources/subtitle-tests/SubtitleControllerTests.swift
warning: 'tree': found 4 file(s) which are unhandled; explicitly declare them as resources or exclude from the target
    /tmp/packet-proof-1_h2o2tq/tree/Sources/subtitle-tests/SubtitleTrackTests.swift
    /tmp/packet-proof-1_h2o2tq/tree/Sources/subtitle-tests/ASSTests.swift
    /tmp/packet-proof-1_h2o2tq/tree/Sources/subtitle-tests/SRTTests.swift
    /tmp/packet-proof-1_h2o2tq/tree/Sources/subtitle-tests/SubtitlePlanTests.swift
warning: 'tree': found 4 file(s) which are unhandled; explicitly declare them as resources or exclude from the target
    /tmp/packet-proof-1_h2o2tq/tree/Sources/subtitle-tests/SubtitleTrackTests.swift
    /tmp/packet-proof-1_h2o2tq/tree/Sources/subtitle-tests/SRTTests.swift
    /tmp/packet-proof-1_h2o2tq/tree/Sources/subtitle-tests/SubtitleControllerTests.swift
    /tmp/packet-proof-1_h2o2tq/tree/Sources/subtitle-tests/SubtitlePlanTests.swift
warning: 'tree': found 1 file(s) which are unhandled; explicitly declare them as resources or exclude from the target
    /tmp/packet-proof-1_h2o2tq/tree/Sources/seek-composition-tests/README-SEEKVECTORS.md
[0/1] Planning build
Building for debugging...
[0/4] Write sources
[1/8] Write swift-version--9C6B84B6E025C5B.txt
[3/7] Compiling seek_pacing_tests ClockScenarioReplay.swift
[4/7] Emitting module seek_pacing_tests
[5/8] Compiling seek_pacing_tests SeekPacingTests.swift
[6/9] Wrapping AST for seek-pacing-tests for debugging
[7/9] Write Objects.LinkFileList
[8/9] Linking seek-pacing-tests
Build complete! (1.00s)
forward: shown=[0.0, 0.04, 0.08, 5.0, 5.04, 5.08] drops=0 waits=4
backward: shown=[0.0, 0.04, 0.02, 0.06, 0.1] drops=0 waits=3
landingDrop: shown=[0.0, 5.0, 5.04] drops=2 waits=1
ALL_CHECKS_PASS
DIGEST anchor canonical=2.0 plus100ms=2.0999999999999996 keyframe03=2.3
DIGEST forward shown=[0.0, 0.04, 0.08, 5.0, 5.04, 5.08] drops=0
DIGEST backward shown=[0.0, 0.04, 0.02, 0.06, 0.1] drops=0
DIGEST keyframeGap shown=[0.0, 5.3] stalePulls=1
```
