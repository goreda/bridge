# W-gdb-031 pause/resume atomic receipt vectors
state: candidate
solver lab: unclaimed
reviewer lab: unclaimed
id: W-gdb-031

```packet-json
{
  "packet_id": "W-gdb-031",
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
    "signatures": "resume() -> ResumeReceipt",
    "types": "ResumeReceipt { changedState: Bool, paceAnchorCleared: Bool }",
    "ownership_lifetime": "value receipt; idempotent; real clock preserved",
    "caller": "resume-receipt checker",
    "callee": "FramePump.resume() -> ResumeReceipt { changedState: Bool, paceAnchorCleared: Bool } (excerpt in packet)"
  },
  "test": {
    "command": "swift run pause-resume-tests",
    "expected": "exit 0; the 5 existing checks stay green; matrix rows replay green; a dropped paceAnchorCleared flag fails the affected vector",
    "fixture_block": "fixtures1"
  },
  "target": {
    "branch": "main",
    "paths": [
      "kits/resume-receipt/",
      "Sources/pause-resume-tests/"
    ],
    "return_form": "patch"
  },
  "run_recipe": {
    "inline_files": [
      {
        "path": "Sources/pause-resume-tests/PauseResumeTests.swift",
        "block": "rf0"
      }
    ]
  },
  "run_proof": {
    "version": 1,
    "product_sha": "c82dc6b8d46f81fc521ff93231060ea7b57b330a",
    "command": "swift run pause-resume-tests",
    "system": "Linux",
    "clean_checkout": true,
    "ran_at": "2026-11-15T22:30:27.751568+00:00",
    "kind": "module",
    "expected_exit": 0,
    "exit_code": 0,
    "expected_log_contains": "ALL_CHECKS_PASS",
    "inline_files": [
      {
        "path": "Sources/pause-resume-tests/PauseResumeTests.swift",
        "block": "rf0",
        "sha256": "d11614dc35dc5af2f43181716c9f8103ab136d97458facc3c9bd84c090b74b82"
      }
    ],
    "log_block": "actual_run_log",
    "log_sha256": "7b956940849678fe8fb1043a234d0854bdd2c15227311a383c7b9737aef0897b",
    "last_5_lines": [
      "cancelPaused: endReason=cancelled shown=[0.0, 0.04]",
      "seekPaused: shown=[0.0, 0.04, 5.0, 5.04] fenced=0",
      "close: endReason=cancelled windowClosed=true",
      "closePaused: endReason=cancelled",
      "ALL_CHECKS_PASS"
    ],
    "receipt_sha256": "336a00fe240ec8a4063e63ab895c591e573906a1cf8b4a7cde434a2df97538a8"
  }
}
```

## problem (what fails for the user)
FramePump.resume returns an atomic receipt (state-changed, old-anchor-cleared) replacing a racy two-step read; without vectors over the full op matrix (repeated resume, cancel-while-paused, seek-while-paused), a receipt regression reintroduces the race invisibly.

## reproducer
- repo: ohal/gorav @ 2112af0d60df16c5473173b664903f76ce54173e (branch ohal/gorav; PR #3 head).
- real source: Sources/GorAVPlaybackCore/PlaybackCore.swift (sha256 0a128f51; ResumeReceipt excerpt below); pause-resume-tests suite (5 checks, Linux per the harness map).
- real test command: swift run pause-resume-tests stays green.

## expected behaviour
vectors for the full operation matrix with expected receipt fields per sequence and the exact anchor re-establishment point; deterministic model clock; checker scores a candidate implementation's receipts.

## exact call site and interface
ResumeReceipt's fields (pinned excerpt) are the asserted vocabulary.

## behaviour that must not change
the 5 existing checks stay green; idempotence and the real clock are preserved.

## acceptance test (from the product repo)
the matrix replays green; a dropped anchor-cleared flag fails the affected vector.

## pinned excerpts (gorav-src @ 2112af0d60df16c5473173b664903f76ce54173e)
### Sources/GorAVPlaybackCore/PlaybackCore.swift (sha256 0a128f51, lines 641-660 of 1382)
```swift id=source1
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
                       subsystem: .video, kind: .pauseResumed,
                       note: "pausedWall_s=\(pausedWall)")
        return ResumeReceipt(changedState: true, paceAnchorCleared: paceAnchorPts == nil)
    }
    /// The park loop: while paused, wait in bounded cancellable slices and
```

## roles and state
solver lab: unclaimed. reviewer lab: unclaimed (writes failure cases first, blind to the fix). neither approval is product acceptance; the owner's eyes close it.

secret scan: clean

```json id=fixtures1
[{"seq":["resume"],"pausedBefore":true,"expect":{"changedState":true,"paceAnchorCleared":true}},
 {"seq":["resume","resume"],"expect":[{"changedState":true,"paceAnchorCleared":true},{"changedState":false,"paceAnchorCleared":false}]}]
```


[product code block removed here - block 2537 item 3, 2026-12-25: this code is product source and travels
as a SOURCE PACKET <project>@<sha12> over i2i, not on this page (2536 item 4)]

```text id=actual_run_log
warning: 'tree': found 1 file(s) which are unhandled; explicitly declare them as resources or exclude from the target
    /tmp/packet-proof-tkkx1rvs/tree/Sources/timing-ledger-tests/ClockScenarioReplay.swift
warning: 'tree': found 4 file(s) which are unhandled; explicitly declare them as resources or exclude from the target
    /tmp/packet-proof-tkkx1rvs/tree/Sources/subtitle-tests/SRTTests.swift
    /tmp/packet-proof-tkkx1rvs/tree/Sources/subtitle-tests/SubtitleControllerTests.swift
    /tmp/packet-proof-tkkx1rvs/tree/Sources/subtitle-tests/ASSTests.swift
    /tmp/packet-proof-tkkx1rvs/tree/Sources/subtitle-tests/SubtitlePlanTests.swift
warning: 'tree': found 4 file(s) which are unhandled; explicitly declare them as resources or exclude from the target
    /tmp/packet-proof-tkkx1rvs/tree/Sources/subtitle-tests/SubtitlePlanTests.swift
    /tmp/packet-proof-tkkx1rvs/tree/Sources/subtitle-tests/SubtitleControllerTests.swift
    /tmp/packet-proof-tkkx1rvs/tree/Sources/subtitle-tests/ASSTests.swift
    /tmp/packet-proof-tkkx1rvs/tree/Sources/subtitle-tests/SubtitleTrackTests.swift
warning: 'tree': found 4 file(s) which are unhandled; explicitly declare them as resources or exclude from the target
    /tmp/packet-proof-tkkx1rvs/tree/Sources/subtitle-tests/SRTTests.swift
    /tmp/packet-proof-tkkx1rvs/tree/Sources/subtitle-tests/SubtitleControllerTests.swift
    /tmp/packet-proof-tkkx1rvs/tree/Sources/subtitle-tests/ASSTests.swift
    /tmp/packet-proof-tkkx1rvs/tree/Sources/subtitle-tests/SubtitleTrackTests.swift
warning: 'tree': found 4 file(s) which are unhandled; explicitly declare them as resources or exclude from the target
    /tmp/packet-proof-tkkx1rvs/tree/Sources/subtitle-tests/SubtitlePlanTests.swift
    /tmp/packet-proof-tkkx1rvs/tree/Sources/subtitle-tests/SRTTests.swift
    /tmp/packet-proof-tkkx1rvs/tree/Sources/subtitle-tests/ASSTests.swift
    /tmp/packet-proof-tkkx1rvs/tree/Sources/subtitle-tests/SubtitleTrackTests.swift
warning: 'tree': found 4 file(s) which are unhandled; explicitly declare them as resources or exclude from the target
    /tmp/packet-proof-tkkx1rvs/tree/Sources/subtitle-tests/SubtitlePlanTests.swift
    /tmp/packet-proof-tkkx1rvs/tree/Sources/subtitle-tests/SubtitleControllerTests.swift
    /tmp/packet-proof-tkkx1rvs/tree/Sources/subtitle-tests/SRTTests.swift
    /tmp/packet-proof-tkkx1rvs/tree/Sources/subtitle-tests/SubtitleTrackTests.swift
warning: 'tree': found 1 file(s) which are unhandled; explicitly declare them as resources or exclude from the target
    /tmp/packet-proof-tkkx1rvs/tree/Sources/seek-composition-tests/README-SEEKVECTORS.md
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
/tmp/packet-proof-tkkx1rvs/tree/Sources/GorAVPlaybackCore/CoreSeekDriver.swift:80:103: warning: code after 'return' will never be executed
        catch SeekRefusal.legacyRejected(let r) { return .admissionRefused(reason: .legacyRejected) ; _ = r }
                                                                                                      ^
[44/68] Compiling GorAVPlaybackCore ColorStage.swift
/tmp/packet-proof-tkkx1rvs/tree/Sources/GorAVPlaybackCore/CoreSeekDriver.swift:80:103: warning: code after 'return' will never be executed
        catch SeekRefusal.legacyRejected(let r) { return .admissionRefused(reason: .legacyRejected) ; _ = r }
                                                                                                      ^
[45/68] Compiling GorAVPlaybackCore ControlBus.swift
/tmp/packet-proof-tkkx1rvs/tree/Sources/GorAVPlaybackCore/CoreSeekDriver.swift:80:103: warning: code after 'return' will never be executed
        catch SeekRefusal.legacyRejected(let r) { return .admissionRefused(reason: .legacyRejected) ; _ = r }
                                                                                                      ^
[46/68] Compiling GorAVPlaybackCore CoreSeekDriver.swift
/tmp/packet-proof-tkkx1rvs/tree/Sources/GorAVPlaybackCore/CoreSeekDriver.swift:80:103: warning: code after 'return' will never be executed
        catch SeekRefusal.legacyRejected(let r) { return .admissionRefused(reason: .legacyRejected) ; _ = r }
                                                                                                      ^
[47/68] Compiling GorAVPlaybackCore CropStage.swift
/tmp/packet-proof-tkkx1rvs/tree/Sources/GorAVPlaybackCore/CoreSeekDriver.swift:80:103: warning: code after 'return' will never be executed
        catch SeekRefusal.legacyRejected(let r) { return .admissionRefused(reason: .legacyRejected) ; _ = r }
                                                                                                      ^
[48/68] Compiling GorAVPlaybackCore DecodeHeartbeat.swift
/tmp/packet-proof-tkkx1rvs/tree/Sources/GorAVPlaybackCore/CoreSeekDriver.swift:80:103: warning: code after 'return' will never be executed
        catch SeekRefusal.legacyRejected(let r) { return .admissionRefused(reason: .legacyRejected) ; _ = r }
                                                                                                      ^
[49/68] Compiling GorAVPlaybackCore DecodedFrameLeaseBridge.swift
/tmp/packet-proof-tkkx1rvs/tree/Sources/GorAVPlaybackCore/CoreSeekDriver.swift:80:103: warning: code after 'return' will never be executed
        catch SeekRefusal.legacyRejected(let r) { return .admissionRefused(reason: .legacyRejected) ; _ = r }
                                                                                                      ^
[50/68] Compiling GorAVPlaybackCore DecodedFrameTap.swift
/tmp/packet-proof-tkkx1rvs/tree/Sources/GorAVPlaybackCore/CoreSeekDriver.swift:80:103: warning: code after 'return' will never be executed
        catch SeekRefusal.legacyRejected(let r) { return .admissionRefused(reason: .legacyRejected) ; _ = r }
                                                                                                      ^
[51/68] Compiling GorAVPlaybackCore DecoderInventory.swift
/tmp/packet-proof-tkkx1rvs/tree/Sources/GorAVPlaybackCore/CoreSeekDriver.swift:80:103: warning: code after 'return' will never be executed
        catch SeekRefusal.legacyRejected(let r) { return .admissionRefused(reason: .legacyRejected) ; _ = r }
                                                                                                      ^
[52/68] Compiling GorAVPlaybackCore FrameLeaseStore.swift
/tmp/packet-proof-tkkx1rvs/tree/Sources/GorAVPlaybackCore/CoreSeekDriver.swift:80:103: warning: code after 'return' will never be executed
        catch SeekRefusal.legacyRejected(let r) { return .admissionRefused(reason: .legacyRejected) ; _ = r }
                                                                                                      ^
[53/68] Compiling GorAVPlaybackCore FrameUniformABI.swift
/tmp/packet-proof-tkkx1rvs/tree/Sources/GorAVPlaybackCore/CoreSeekDriver.swift:80:103: warning: code after 'return' will never be executed
        catch SeekRefusal.legacyRejected(let r) { return .admissionRefused(reason: .legacyRejected) ; _ = r }
                                                                                                      ^
[54/68] Compiling GorAVPlaybackCore HostTransform.swift
/tmp/packet-proof-tkkx1rvs/tree/Sources/GorAVPlaybackCore/CoreSeekDriver.swift:80:103: warning: code after 'return' will never be executed
        catch SeekRefusal.legacyRejected(let r) { return .admissionRefused(reason: .legacyRejected) ; _ = r }
                                                                                                      ^
[55/68] Compiling GorAVPlaybackCore LabColorCurves.swift
/tmp/packet-proof-tkkx1rvs/tree/Sources/GorAVPlaybackCore/CoreSeekDriver.swift:80:103: warning: code after 'return' will never be executed
        catch SeekRefusal.legacyRejected(let r) { return .admissionRefused(reason: .legacyRejected) ; _ = r }
                                                                                                      ^
[56/68] Compiling GorAVPlaybackCore LabCropEngine.swift
/tmp/packet-proof-tkkx1rvs/tree/Sources/GorAVPlaybackCore/CoreSeekDriver.swift:80:103: warning: code after 'return' will never be executed
        catch SeekRefusal.legacyRejected(let r) { return .admissionRefused(reason: .legacyRejected) ; _ = r }
                                                                                                      ^
[57/68] Compiling GorAVPlaybackCore LabHLSPlaylist.swift
/tmp/packet-proof-tkkx1rvs/tree/Sources/GorAVPlaybackCore/CoreSeekDriver.swift:80:103: warning: code after 'return' will never be executed
        catch SeekRefusal.legacyRejected(let r) { return .admissionRefused(reason: .legacyRejected) ; _ = r }
                                                                                                      ^
[58/68] Compiling GorAVPlaybackCore LabMarginOracle.swift
/tmp/packet-proof-tkkx1rvs/tree/Sources/GorAVPlaybackCore/CoreSeekDriver.swift:80:103: warning: code after 'return' will never be executed
        catch SeekRefusal.legacyRejected(let r) { return .admissionRefused(reason: .legacyRejected) ; _ = r }
                                                                                                      ^
[59/68] Compiling GorAVPlaybackCore LabMusicMode.swift
/tmp/packet-proof-tkkx1rvs/tree/Sources/GorAVPlaybackCore/CoreSeekDriver.swift:80:103: warning: code after 'return' will never be executed
        catch SeekRefusal.legacyRejected(let r) { return .admissionRefused(reason: .legacyRejected) ; _ = r }
                                                                                                      ^
[60/68] Compiling GorAVPlaybackCore LabPGSDecoder.swift
/tmp/packet-proof-tkkx1rvs/tree/Sources/GorAVPlaybackCore/CoreSeekDriver.swift:80:103: warning: code after 'return' will never be executed
        catch SeekRefusal.legacyRejected(let r) { return .admissionRefused(reason: .legacyRejected) ; _ = r }
                                                                                                      ^
[61/68] Compiling GorAVPlaybackCore LabPTSDuration.swift
/tmp/packet-proof-tkkx1rvs/tree/Sources/GorAVPlaybackCore/CoreSeekDriver.swift:80:103: warning: code after 'return' will never be executed
        catch SeekRefusal.legacyRejected(let r) { return .admissionRefused(reason: .legacyRejected) ; _ = r }
                                                                                                      ^
[62/68] Compiling GorAVPlaybackCore LabStereoResolver.swift
/tmp/packet-proof-tkkx1rvs/tree/Sources/GorAVPlaybackCore/CoreSeekDriver.swift:80:103: warning: code after 'return' will never be executed
        catch SeekRefusal.legacyRejected(let r) { return .admissionRefused(reason: .legacyRejected) ; _ = r }
                                                                                                      ^
[63/68] Compiling GorAVPlaybackCore LabSwrConverter.swift
/tmp/packet-proof-tkkx1rvs/tree/Sources/GorAVPlaybackCore/CoreSeekDriver.swift:80:103: warning: code after 'return' will never be executed
        catch SeekRefusal.legacyRejected(let r) { return .admissionRefused(reason: .legacyRejected) ; _ = r }
                                                                                                      ^
[64/68] Compiling GorAVPlaybackCore LabVobSubDecoder.swift
/tmp/packet-proof-tkkx1rvs/tree/Sources/GorAVPlaybackCore/CoreSeekDriver.swift:80:103: warning: code after 'return' will never be executed
        catch SeekRefusal.legacyRejected(let r) { return .admissionRefused(reason: .legacyRejected) ; _ = r }
                                                                                                      ^
[65/69] Wrapping AST for GorAVPlaybackCore for debugging
[67/71] Compiling pause_resume_tests PauseResumeTests.swift
/tmp/packet-proof-tkkx1rvs/tree/Sources/pause-resume-tests/PauseResumeTests.swift:204:52: warning: no 'async' operations occur within 'await' expression
                                 closeRequested: { await closed.value() }, onWait: makeWait(clock, gate))
                                                   ^
/tmp/packet-proof-tkkx1rvs/tree/Sources/pause-resume-tests/PauseResumeTests.swift:207:13: warning: no 'async' operations occur within 'await' expression
            await closed.set()
            ^
/tmp/packet-proof-tkkx1rvs/tree/Sources/pause-resume-tests/PauseResumeTests.swift:221:52: warning: no 'async' operations occur within 'await' expression
                                 closeRequested: { await closed.value() }, onWait: makeWait(clock, gate))
                                                   ^
/tmp/packet-proof-tkkx1rvs/tree/Sources/pause-resume-tests/PauseResumeTests.swift:226:13: warning: no 'async' operations occur within 'await' expression
            await closed.set()
            ^
[68/71] Emitting module pause_resume_tests
[69/72] Wrapping AST for pause-resume-tests for debugging
[70/72] Write Objects.LinkFileList
[71/72] Linking pause-resume-tests
Build complete! (8.45s)
held: shown=[0.0, 0.04, 5.0, 5.04] drops=0 pausedWall=0.060227412999893204
idem: pauseCount=1 EOS ok
cancelPaused: endReason=cancelled shown=[0.0, 0.04]
seekPaused: shown=[0.0, 0.04, 5.0, 5.04] fenced=0
close: endReason=cancelled windowClosed=true
closePaused: endReason=cancelled
ALL_CHECKS_PASS
```
