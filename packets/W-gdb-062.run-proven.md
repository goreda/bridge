# W-gdb-062 concurrency race witnesses (product suite)
state: candidate
solver lab: unclaimed
reviewer lab: unclaimed
id: W-gdb-062

```packet-json
{
  "packet_id": "W-gdb-062",
  "writer": "gdb",
  "code_owner": "gdb integrator (gorav lane)",
  "product_repo": "goreda/gorav",
  "product_sha": "91a359f7b38cc0e6c4974661d85f389ef6041b1f",
  "touched_files": [
    {
      "path": "Sources/race-witness-tests/RaceArms2.swift",
      "excerpt_block": "source1"
    }
  ],
  "interface": {
    "signatures": "product test target race-witness-tests",
    "types": "see excerpt",
    "ownership_lifetime": "product sources at the pinned sha",
    "caller": "lab run-proof gate",
    "callee": "race-witness-tests (product target on main)"
  },
  "test": {
    "command": "swift run race-witness-tests",
    "expected": "exit 0; final line 'ALL RACE WITNESSES PASS (incl RW34/RW35)'",
    "fixture_block": "fixtures1"
  },
  "target": {
    "branch": "main",
    "paths": [
      "Sources/race-witness-tests/"
    ],
    "return_form": "full-files"
  },
  "run_recipe": {
    "inline_files": [
      {
        "path": "Sources/race-witness-tests/RaceArms2.swift",
        "block": "rf1"
      },
      {
        "path": "Sources/race-witness-tests/main.swift",
        "block": "rf2"
      }
    ]
  },
  "run_proof": {
    "version": 1,
    "product_sha": "91a359f7b38cc0e6c4974661d85f389ef6041b1f",
    "command": "swift run race-witness-tests",
    "system": "Linux",
    "clean_checkout": true,
    "ran_at": "2026-11-15T22:59:17.468787+00:00",
    "kind": "module",
    "expected_exit": 0,
    "exit_code": 0,
    "expected_log_contains": "ALL RACE WITNESSES PASS (incl RW34/RW35)",
    "inline_files": [
      {
        "path": "Sources/race-witness-tests/RaceArms2.swift",
        "block": "rf1",
        "sha256": "5172fac0e70123865f771261b0d8960e68e308e1227f67ad68a09850159592a5"
      },
      {
        "path": "Sources/race-witness-tests/main.swift",
        "block": "rf2",
        "sha256": "fe6d3db1afd2ba606d4fec82f1dcd60c53504f17c1ec9da29b5f34538b701842"
      }
    ],
    "log_block": "actual_run_log",
    "log_sha256": "08c1653b4d265cf681ddc07fee515302a79a11f39c6a37455c0fd1e69b3afe60",
    "last_5_lines": [
      "PASS RW35/B the wait is the pts delta off the anchor, never a wall-absolute",
      "PASS RW35/C decider: exactly-on-pts shows (the anchor-frame case)",
      "PASS RW35/C decider: half-frame-late drops (the double-sample failure mode)",
      "PASS RW35/C decider: early frame waits its delta",
      "ALL RACE WITNESSES PASS (incl RW34/RW35)"
    ],
    "receipt_sha256": "ac8f47b774fd5b0503ff345f66c661387d23758e7f83844702bb017f1791bf46"
  }
}
```

## problem (what fails for the user)
playback races surface as random hangs or corrupted frames for the owner; the product race witnesses pin the interleavings

## reproducer
- repo: goreda/gorav @ 91a359f7b38cc0e6c4974661d85f389ef6041b1f (branch main).
- real source: Sources/race-witness-tests/RaceArms2.swift (product target sources inlined below).
- real test command: swift run race-witness-tests (product's own target on main, Linux).

## expected behaviour
exit 0 with the product suite's summary line 'ALL RACE WITNESSES PASS (incl RW34/RW35)'; any regression fails with its row id.

[product code block removed here - block 2537 item 3, 2026-12-25: this code is product source and travels
as a SOURCE PACKET <project>@<sha12> over i2i, not on this page (2536 item 4)]

[product code block removed here - block 2537 item 3, 2026-12-25: this code is product source and travels
as a SOURCE PACKET <project>@<sha12> over i2i, not on this page (2536 item 4)]

[product code block removed here - block 2537 item 3, 2026-12-25: this code is product source and travels
as a SOURCE PACKET <project>@<sha12> over i2i, not on this page (2536 item 4)]

```text id=fixtures1
fixtures are embedded in the product target sources (inlined above).
```

```text id=actual_run_log
warning: 'tree': found 1 file(s) which are unhandled; explicitly declare them as resources or exclude from the target
    /tmp/packet-proof-cwwu6xna/tree/Sources/timing-ledger-tests/ClockScenarioReplay.swift
warning: 'tree': found 4 file(s) which are unhandled; explicitly declare them as resources or exclude from the target
    /tmp/packet-proof-cwwu6xna/tree/Sources/subtitle-tests/SRTTests.swift
    /tmp/packet-proof-cwwu6xna/tree/Sources/subtitle-tests/SubtitlePlanTests.swift
    /tmp/packet-proof-cwwu6xna/tree/Sources/subtitle-tests/ASSTests.swift
    /tmp/packet-proof-cwwu6xna/tree/Sources/subtitle-tests/SubtitleControllerTests.swift
warning: 'tree': found 4 file(s) which are unhandled; explicitly declare them as resources or exclude from the target
    /tmp/packet-proof-cwwu6xna/tree/Sources/subtitle-tests/SubtitleTrackTests.swift
    /tmp/packet-proof-cwwu6xna/tree/Sources/subtitle-tests/SubtitlePlanTests.swift
    /tmp/packet-proof-cwwu6xna/tree/Sources/subtitle-tests/ASSTests.swift
    /tmp/packet-proof-cwwu6xna/tree/Sources/subtitle-tests/SubtitleControllerTests.swift
warning: 'tree': found 4 file(s) which are unhandled; explicitly declare them as resources or exclude from the target
    /tmp/packet-proof-cwwu6xna/tree/Sources/subtitle-tests/SRTTests.swift
    /tmp/packet-proof-cwwu6xna/tree/Sources/subtitle-tests/SubtitleTrackTests.swift
    /tmp/packet-proof-cwwu6xna/tree/Sources/subtitle-tests/ASSTests.swift
    /tmp/packet-proof-cwwu6xna/tree/Sources/subtitle-tests/SubtitleControllerTests.swift
warning: 'tree': found 4 file(s) which are unhandled; explicitly declare them as resources or exclude from the target
    /tmp/packet-proof-cwwu6xna/tree/Sources/subtitle-tests/SRTTests.swift
    /tmp/packet-proof-cwwu6xna/tree/Sources/subtitle-tests/SubtitleTrackTests.swift
    /tmp/packet-proof-cwwu6xna/tree/Sources/subtitle-tests/SubtitlePlanTests.swift
    /tmp/packet-proof-cwwu6xna/tree/Sources/subtitle-tests/ASSTests.swift
warning: 'tree': found 4 file(s) which are unhandled; explicitly declare them as resources or exclude from the target
    /tmp/packet-proof-cwwu6xna/tree/Sources/subtitle-tests/SRTTests.swift
    /tmp/packet-proof-cwwu6xna/tree/Sources/subtitle-tests/SubtitleTrackTests.swift
    /tmp/packet-proof-cwwu6xna/tree/Sources/subtitle-tests/SubtitlePlanTests.swift
    /tmp/packet-proof-cwwu6xna/tree/Sources/subtitle-tests/SubtitleControllerTests.swift
warning: 'tree': found 1 file(s) which are unhandled; explicitly declare them as resources or exclude from the target
    /tmp/packet-proof-cwwu6xna/tree/Sources/seek-composition-tests/README-SEEKVECTORS.md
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
/tmp/packet-proof-cwwu6xna/tree/Sources/GorAVPlaybackCore/CoreSeekDriver.swift:80:103: warning: code after 'return' will never be executed
        catch SeekRefusal.legacyRejected(let r) { return .admissionRefused(reason: .legacyRejected) ; _ = r }
                                                                                                      ^
[44/68] Compiling GorAVPlaybackCore ColorStage.swift
/tmp/packet-proof-cwwu6xna/tree/Sources/GorAVPlaybackCore/CoreSeekDriver.swift:80:103: warning: code after 'return' will never be executed
        catch SeekRefusal.legacyRejected(let r) { return .admissionRefused(reason: .legacyRejected) ; _ = r }
                                                                                                      ^
[45/68] Compiling GorAVPlaybackCore ControlBus.swift
/tmp/packet-proof-cwwu6xna/tree/Sources/GorAVPlaybackCore/CoreSeekDriver.swift:80:103: warning: code after 'return' will never be executed
        catch SeekRefusal.legacyRejected(let r) { return .admissionRefused(reason: .legacyRejected) ; _ = r }
                                                                                                      ^
[46/68] Compiling GorAVPlaybackCore CoreSeekDriver.swift
/tmp/packet-proof-cwwu6xna/tree/Sources/GorAVPlaybackCore/CoreSeekDriver.swift:80:103: warning: code after 'return' will never be executed
        catch SeekRefusal.legacyRejected(let r) { return .admissionRefused(reason: .legacyRejected) ; _ = r }
                                                                                                      ^
[47/68] Compiling GorAVPlaybackCore CropStage.swift
/tmp/packet-proof-cwwu6xna/tree/Sources/GorAVPlaybackCore/CoreSeekDriver.swift:80:103: warning: code after 'return' will never be executed
        catch SeekRefusal.legacyRejected(let r) { return .admissionRefused(reason: .legacyRejected) ; _ = r }
                                                                                                      ^
[48/68] Compiling GorAVPlaybackCore DecodeHeartbeat.swift
/tmp/packet-proof-cwwu6xna/tree/Sources/GorAVPlaybackCore/CoreSeekDriver.swift:80:103: warning: code after 'return' will never be executed
        catch SeekRefusal.legacyRejected(let r) { return .admissionRefused(reason: .legacyRejected) ; _ = r }
                                                                                                      ^
[49/68] Compiling GorAVPlaybackCore DecodedFrameLeaseBridge.swift
/tmp/packet-proof-cwwu6xna/tree/Sources/GorAVPlaybackCore/CoreSeekDriver.swift:80:103: warning: code after 'return' will never be executed
        catch SeekRefusal.legacyRejected(let r) { return .admissionRefused(reason: .legacyRejected) ; _ = r }
                                                                                                      ^
[50/68] Compiling GorAVPlaybackCore DecodedFrameTap.swift
/tmp/packet-proof-cwwu6xna/tree/Sources/GorAVPlaybackCore/CoreSeekDriver.swift:80:103: warning: code after 'return' will never be executed
        catch SeekRefusal.legacyRejected(let r) { return .admissionRefused(reason: .legacyRejected) ; _ = r }
                                                                                                      ^
[51/68] Compiling GorAVPlaybackCore DecoderInventory.swift
/tmp/packet-proof-cwwu6xna/tree/Sources/GorAVPlaybackCore/CoreSeekDriver.swift:80:103: warning: code after 'return' will never be executed
        catch SeekRefusal.legacyRejected(let r) { return .admissionRefused(reason: .legacyRejected) ; _ = r }
                                                                                                      ^
[52/68] Compiling GorAVPlaybackCore FrameLeaseStore.swift
/tmp/packet-proof-cwwu6xna/tree/Sources/GorAVPlaybackCore/CoreSeekDriver.swift:80:103: warning: code after 'return' will never be executed
        catch SeekRefusal.legacyRejected(let r) { return .admissionRefused(reason: .legacyRejected) ; _ = r }
                                                                                                      ^
[53/68] Compiling GorAVPlaybackCore FrameUniformABI.swift
/tmp/packet-proof-cwwu6xna/tree/Sources/GorAVPlaybackCore/CoreSeekDriver.swift:80:103: warning: code after 'return' will never be executed
        catch SeekRefusal.legacyRejected(let r) { return .admissionRefused(reason: .legacyRejected) ; _ = r }
                                                                                                      ^
[54/68] Compiling GorAVPlaybackCore HostTransform.swift
/tmp/packet-proof-cwwu6xna/tree/Sources/GorAVPlaybackCore/CoreSeekDriver.swift:80:103: warning: code after 'return' will never be executed
        catch SeekRefusal.legacyRejected(let r) { return .admissionRefused(reason: .legacyRejected) ; _ = r }
                                                                                                      ^
[55/68] Compiling GorAVPlaybackCore LabColorCurves.swift
/tmp/packet-proof-cwwu6xna/tree/Sources/GorAVPlaybackCore/CoreSeekDriver.swift:80:103: warning: code after 'return' will never be executed
        catch SeekRefusal.legacyRejected(let r) { return .admissionRefused(reason: .legacyRejected) ; _ = r }
                                                                                                      ^
[56/68] Compiling GorAVPlaybackCore LabCropEngine.swift
/tmp/packet-proof-cwwu6xna/tree/Sources/GorAVPlaybackCore/CoreSeekDriver.swift:80:103: warning: code after 'return' will never be executed
        catch SeekRefusal.legacyRejected(let r) { return .admissionRefused(reason: .legacyRejected) ; _ = r }
                                                                                                      ^
[57/68] Compiling GorAVPlaybackCore LabHLSPlaylist.swift
/tmp/packet-proof-cwwu6xna/tree/Sources/GorAVPlaybackCore/CoreSeekDriver.swift:80:103: warning: code after 'return' will never be executed
        catch SeekRefusal.legacyRejected(let r) { return .admissionRefused(reason: .legacyRejected) ; _ = r }
                                                                                                      ^
[58/68] Compiling GorAVPlaybackCore LabMarginOracle.swift
/tmp/packet-proof-cwwu6xna/tree/Sources/GorAVPlaybackCore/CoreSeekDriver.swift:80:103: warning: code after 'return' will never be executed
        catch SeekRefusal.legacyRejected(let r) { return .admissionRefused(reason: .legacyRejected) ; _ = r }
                                                                                                      ^
[59/68] Compiling GorAVPlaybackCore LabMusicMode.swift
/tmp/packet-proof-cwwu6xna/tree/Sources/GorAVPlaybackCore/CoreSeekDriver.swift:80:103: warning: code after 'return' will never be executed
        catch SeekRefusal.legacyRejected(let r) { return .admissionRefused(reason: .legacyRejected) ; _ = r }
                                                                                                      ^
[60/68] Compiling GorAVPlaybackCore LabPGSDecoder.swift
/tmp/packet-proof-cwwu6xna/tree/Sources/GorAVPlaybackCore/CoreSeekDriver.swift:80:103: warning: code after 'return' will never be executed
        catch SeekRefusal.legacyRejected(let r) { return .admissionRefused(reason: .legacyRejected) ; _ = r }
                                                                                                      ^
[61/68] Compiling GorAVPlaybackCore LabPTSDuration.swift
/tmp/packet-proof-cwwu6xna/tree/Sources/GorAVPlaybackCore/CoreSeekDriver.swift:80:103: warning: code after 'return' will never be executed
        catch SeekRefusal.legacyRejected(let r) { return .admissionRefused(reason: .legacyRejected) ; _ = r }
                                                                                                      ^
[62/68] Compiling GorAVPlaybackCore LabStereoResolver.swift
/tmp/packet-proof-cwwu6xna/tree/Sources/GorAVPlaybackCore/CoreSeekDriver.swift:80:103: warning: code after 'return' will never be executed
        catch SeekRefusal.legacyRejected(let r) { return .admissionRefused(reason: .legacyRejected) ; _ = r }
                                                                                                      ^
[63/68] Compiling GorAVPlaybackCore LabSwrConverter.swift
/tmp/packet-proof-cwwu6xna/tree/Sources/GorAVPlaybackCore/CoreSeekDriver.swift:80:103: warning: code after 'return' will never be executed
        catch SeekRefusal.legacyRejected(let r) { return .admissionRefused(reason: .legacyRejected) ; _ = r }
                                                                                                      ^
[64/68] Compiling GorAVPlaybackCore LabVobSubDecoder.swift
/tmp/packet-proof-cwwu6xna/tree/Sources/GorAVPlaybackCore/CoreSeekDriver.swift:80:103: warning: code after 'return' will never be executed
        catch SeekRefusal.legacyRejected(let r) { return .admissionRefused(reason: .legacyRejected) ; _ = r }
                                                                                                      ^
[65/69] Wrapping AST for GorAVPlaybackCore for debugging
[67/71] Compiling race_witness_tests RaceArms2.swift
[68/71] Emitting module race_witness_tests
[69/72] Compiling race_witness_tests main.swift
/tmp/packet-proof-cwwu6xna/tree/Sources/race-witness-tests/main.swift:180:37: warning: initialization of immutable value 'bGo' was never used; consider replacing with assignment to '_' or removing it
    let aLoaded = AtomicU64()!; let bGo = AtomicU64()!; let done = AtomicU64()!
                                ~~~~^~~
                                _
/tmp/packet-proof-cwwu6xna/tree/Sources/race-witness-tests/main.swift:574:9: warning: variable 'bytes' was never mutated; consider changing to 'let' constant
    var bytes = [UInt8](repeating: 0xAB, count: 12)
    ~~~ ^
    let
/tmp/packet-proof-cwwu6xna/tree/Sources/race-witness-tests/main.swift:584:9: warning: variable 'five' was never mutated; consider changing to 'let' constant
    var five = [UInt8](repeating: 1, count: 20)
    ~~~ ^
    let
/tmp/packet-proof-cwwu6xna/tree/Sources/race-witness-tests/main.swift:587:9: warning: variable 'tail' was never mutated; consider changing to 'let' constant
    var tail = [UInt8](repeating: 2, count: 10)
    ~~~ ^
    let
/tmp/packet-proof-cwwu6xna/tree/Sources/race-witness-tests/main.swift:626:7: warning: 't' mutated after capture by sendable closure
    t += 1
      ^
/tmp/packet-proof-cwwu6xna/tree/Sources/race-witness-tests/main.swift:612:29: note: variable defined here
    nonisolated(unsafe) var t = 1000.0
                            ^
/tmp/packet-proof-cwwu6xna/tree/Sources/race-witness-tests/main.swift:613:47: note: variable captured by sendable closure
    let l = TimingLedger(capacity: 64, clock: { t })
                                              ^
/tmp/packet-proof-cwwu6xna/tree/Sources/race-witness-tests/main.swift:613:49: note: capturing use
    let l = TimingLedger(capacity: 64, clock: { t })
                                                ^
/tmp/packet-proof-cwwu6xna/tree/Sources/race-witness-tests/main.swift:626:7: warning: 't' mutated after capture by sendable closure
    t += 1
      ^
/tmp/packet-proof-cwwu6xna/tree/Sources/race-witness-tests/main.swift:612:29: note: variable defined here
    nonisolated(unsafe) var t = 1000.0
                            ^
/tmp/packet-proof-cwwu6xna/tree/Sources/race-witness-tests/main.swift:619:47: note: variable captured by sendable closure
    let l2 = TimingLedger(capacity: 3, clock: { t })
                                              ^
/tmp/packet-proof-cwwu6xna/tree/Sources/race-witness-tests/main.swift:619:49: note: capturing use
    let l2 = TimingLedger(capacity: 3, clock: { t })
                                                ^
/tmp/packet-proof-cwwu6xna/tree/Sources/race-witness-tests/main.swift:623:63: warning: 'bad' mutated after capture by sendable closure
    let l3 = TimingLedger(capacity: 16, clock: badClock); bad = true
                                                              ^
/tmp/packet-proof-cwwu6xna/tree/Sources/race-witness-tests/main.swift:622:29: note: variable defined here
    nonisolated(unsafe) var bad = false; let badClock: @Sendable () -> Double = { bad ? .nan : 1000.0 }
                            ^
/tmp/packet-proof-cwwu6xna/tree/Sources/race-witness-tests/main.swift:622:81: note: variable captured by sendable closure
    nonisolated(unsafe) var bad = false; let badClock: @Sendable () -> Double = { bad ? .nan : 1000.0 }
                                                                                ^
/tmp/packet-proof-cwwu6xna/tree/Sources/race-witness-tests/main.swift:622:83: note: capturing use
    nonisolated(unsafe) var bad = false; let badClock: @Sendable () -> Double = { bad ? .nan : 1000.0 }
                                                                                  ^
[70/73] Wrapping AST for race-witness-tests for debugging
[71/73] Write Objects.LinkFileList
[72/73] Linking race-witness-tests
Build complete! (7.85s)
RW canonical race witnesses (lane-0)
SEAM RW6 registry-exhaustion: MacShell arm, owner-run; NOT claimed from Linux
PASS RW1 post-retire enter refused (silence, no payload)
PASS RW1 readers 0 after refused enter
PASS RW2 pre-retire enter admitted
PASS RW2 admitted reader still counted post-retire
PASS RW2 second enter refused while reader in flight
PASS RW2 readers drain to zero
PASS RW2 post-drain enter still refused
PASS RW3 retire idempotent
PASS RW3 retired cell never reopens (no generation reuse)
PASS RW4 enter
PASS RW4 stuck reader observable (blocks reset/reuse)
PASS boundedWait [main.swift:97 group]
PASS RW5 readers drain to zero under race
PASS RW5 no enter after final retire
PASS RW5 admitted-before-retire count = 64 (informational)
PASS RW7 refused-enter hot path leaves no state
ALL RACE WITNESSES PASS
ARM RW8 old=EXPECTED-FAIL reproduced(weak=true) revised-core=COVERED-BY-RW12(registry-level-only) native=BLOCKED(owner-Mac-seam)
ARM RW9 old=EXPECTED-FAIL reproduced(weak=false) revised-core=COVERED-BY-RW12(registry-level-only) native=BLOCKED(owner-Mac-seam)
PASS boundedWait [main.swift:195 sem]
ARM RW10 old=EXPECTED-FAIL reproduced(overshot=2>1) revised-core=PASS-RW11(registry-level) native=BLOCKED(owner-Mac-seam)
ARM-STATUS convention: old=EXPECTED-FAIL(reproduced) revised-core=<arm coverage, registry-level ONLY> native=BLOCKED(off-Mac seams are owner-run; no parse-only closure claimed).
PASS boundedWait [main.swift:230 group]
PASS RW11 every racer got success-or-typed-refusal
PASS RW11 every token rolled back exactly once
PASS RW11 token is once-consume (second rollback refused typed)
PASS RW11 no leaked reservation after rollback
PASS RW11b held active reservation commits under full fault backlog
PASS RW11b FINDING-1-FIX active->fault commits with reserved terminal slot (concurrent terminal backlog full)
PASS RW11b fault headroom stops one short while a terminal obligation is held
PASS RW12 FINDING-3-FIX registration ROOT immutably retained (no rebind can free it)
PASS RW12 registration token issued by token commit
PASS RW12 consumed token cannot register twice (typed nil)
PASS RW12b typed fault graph ATTACHED (root untouched)
PASS RW12b graph edges (owner+handle) survive caller release
PASS RW12b ATTACH-ONCE second attach refused typed (graph not replaceable)
PASS RW12c active->fault commits (valid transition)
PASS RW12c FINDING-2-FIX terminal->active REFUSED (no resurrection)
PASS RW12c terminal kind immutable (fault->tombstone refused)
PASS RW12c token drives its OWN entry (active->tombstone commits)
PASS RW12c retentionState typed query: fault registration retained
PASS RW13 fault exhaustion at the per-kind cap
PASS RW13 typed exhaustion at per-kind cap (active=0 faults=4 tombstones=2)
PASS RW13 active reserve refuses typed while a terminal backlog is full
PASS RW13 tombstone headroom independent of fault cap
PASS RW26 no evidence -> .noop
PASS RW26 FINDING-7-FIX in-flight stop reads .pending (not stale, not noop)
PASS RW26 published outcome returned for its generation
PASS RW26 repeat idle query returns the SAME preserved outcome
PASS RW26 FINDING-7-FIX new generation invalidates the old cache (no g1 outcome from g2 stop)
PASS RW26 FINDING-8-FIX start/stop-owned failure evidence preserved for its generation
PASS RW26 stale-generation publish refused typed
PASS RW26 stale publish did not clear the current in-flight marker
PASS boundedWait [main.swift:499 grp]
PASS RW26b exactly one teardown owner across concurrent stops
PASS RW26b concurrent loser saw pending-or-cached, never a bare noop gap
PASS RW26b post-finish beginStop is a no-op
PASS RW26b repeat stop returns the preserved outcome
RW11-RW13+RW26 registry/outcome acceptance arms done (r3-rev1 capability state machine).
SEAM RW23 real-AudioUnit stop/uninit/dispose error injection + retired-callback zero-output: MacShell arms, owner-run; NOT claimed from Linux
PASS RW24 commit cell available
PASS RW24 admit before cancel succeeds (tickets issued)
PASS RW24 pre-ACK ticket may finish its commit
PASS RW24 admissions counted on the cell
PASS RW24 cancel set monotonically
PASS RW24 no admission after cancel (serialized refusal)
PASS RW24 pre-admitted ticket stays GENUINE (sequence issued)
PASS RW24 ACK=NO-FURTHER-COMMIT fresh unconsumed ticket fenced after the cancel-ACK
PASS RW24 post-cancel refusal not counted
PASS RW24 cancelled seek is a typed .cancelled refusal
PASS RW24 cancelled commit refuses admission
PASS RW24 stale revision refused typed
PASS RW24 current revision admitted
PASS RW24 ALIAS-FIX out-of-range revision refused (no mask alias)
PASS RW24 pre-seek ticket stays GENUINE (sequence issued)
PASS RW24 ACK=NO-FURTHER-COMMIT old-revision ticket fenced at commit after seek
PASS RW24 post-seek admission needs the exact new revision
PASS boundedWait [main.swift:751 g]
PASS RW24 race: every racer admitted-or-refused
PASS RW24 cell admission count == successful admits (no interleave)
PASS boundedWait [main.swift:765 sem]
PASS RW25 source-reported cancel sets stats.cancelled
PASS RW25 end reason is TYPED .cancelled
PASS boundedWait [main.swift:780 sem2]
PASS RW25 externally-cancelled commit admits zero shows
PASS RW25 commit cell recorded zero admissions
PASS RW25 pump ends typed cancelled via commit
PASS boundedWait [main.swift:803 sem3]
PASS RW25 post-invalidation pull on a stateless source admits under the live revision
PASS RW25 admission is not an end; source EOS reached
PASS RW25 no stale pull: the pull started after the invalidation
PASS boundedWait [main.swift:456 g]
PASS RW27 concurrent registration ids unique (no re-issue/overwrite)
PASS RW27 every concurrent registration keeps its own root
PASS RW28 first mint is the seeded next id
PASS RW28 held-token rollback releases the slot
PASS RW28 mints continue in order after a burn (no re-issue): 18446744073709551614, 18446744073709551615
PASS RW28 reserve at the issuance ceiling refuses typed
PASS RW28 exhaustion LATCHED (second reserve still refuses)
PASS boundedWait [main.swift:861 g]
PASS RW28 held pre-ceiling tokens register post-ceiling DISTINCT
PASS RW28 both boundary roots retained (no overwrite)
PASS RW28 capability-gated root reachable post-ceiling
PASS RW28 capability-gated root reachable post-ceiling
PASS RW28 retention kind intact post-ceiling
PASS RW29 cross-cell validate refuses a foreign ticket
PASS RW29 cross-cell mayFinish refuses a foreign ticket
PASS RW29 issuer validate accepts its own ticket
PASS RW29 first mayFinish consumes the ticket
PASS RW29 replayed mayFinish refused (single consume)
PASS RW29 consumed ticket stays genuine (validate is not the gate)
PASS RW29 seeded admission ceiling refuses typed
PASS RW29 admission saturation never carries into revision
PASS RW29 admissionExhausted reads true at the ceiling
PASS RW29 seeded near-ceiling bump lands exactly at the ceiling
PASS RW29 ceiling bump is a typed .exhausted refusal
PASS RW29 revision saturation never carries into the cancel bit
PASS RW29 seekExhausted reads true at the ceiling
PASS RW29 admissions still issue at the seek ceiling (independent fields)
PASS boundedWait [RaceArms2.swift:49 holdEntered]
PASS boundedWait [RaceArms2.swift:56 ackAttempted]
PASS RW30 cancel ACK blocked while the commit section was held after consume
PASS boundedWait [RaceArms2.swift:34 releaseHold]
PASS RW30 after-consume: the ACK never returns before the assignment lands
PASS boundedWait [RaceArms2.swift:63 commitDone]
PASS boundedWait [RaceArms2.swift:63 cancelDone]
PASS RW30 the in-section commit completed WITH its assignment
PASS RW30 the cancel ACK landed after the assignment
PASS RW30 no admission after the ACK
PASS RW30 post-ACK admission stays refused
PASS boundedWait [RaceArms2.swift:99 hold2Entered]
PASS boundedWait [RaceArms2.swift:106 seekAttempted]
PASS RW30 seek ACK blocked while the commit section was held before consume
PASS boundedWait [RaceArms2.swift:81 release2]
PASS RW30 before-consume: the seek ACK never returns before the assignment lands
PASS RW30 the held pre-seek commit still commits (it won the section race)
PASS boundedWait [RaceArms2.swift:110 commit2Done]
PASS boundedWait [RaceArms2.swift:110 seekDone]
PASS RW30 seek ACK landed after the assignment; revision now current
PASS RW30 current-revision admission after the seek ACK
PASS RW30 post-seek current-revision frame commits
PASS RW30 ticket refuses a DIFFERENT pts (frame binding)
PASS RW30 ticket refuses a DIFFERENT digest (frame binding)
PASS RW30 a refused attempt did not burn the ticket; the exact frame commits
PASS RW30 the committed ticket cannot replay
PASS RW30 foreign-issuer ticket refused at commitFrame
PASS RW30 foreign-registry token refused at register (owner checked before consume)
PASS RW30 foreign-registry token refused at rollback
PASS RW30 the TRUE owner's rollback still completes
PASS RW30 same seeded ids on separate registries stay ISOLATED (no collision class)
PASS RW30 each registry retains only its own root
PASS RW30 a foreign capability reaches no root (capability is registry-scoped)
PASS RW31/A pull parked before the seek
PASS boundedWait [RaceArms2.swift:242 ackDoneA]
PASS RW31/A seek ACK succeeded (typed revision bump)
PASS RW31/A coordinated source seek fired with the NEW revision
PASS RW31/A pump parked on the next pull after the fence
PASS boundedWait [RaceArms2.swift:248 runDoneA]
PASS RW31/A held-pull old frame landed NO commit
PASS RW31/A held-pull old frame minted NO new-revision ticket
PASS RW31/A the old frame was fenced TYPED at the post-await provenance gate
PASS RW31/A the fence is not an end; EOS reached
PASS RW31/B pull parked before frame0 release
PASS RW31/B pull parked before old-frame release
PASS RW31/B frame parked in the pacing wait
PASS boundedWait [RW31/B phase=pacing-wait wait=release frame=0.1 rev=pre-ack]
PASS RW31/B pump parked on the next pull after the fence
PASS boundedWait [RW31/B wait=runDone frame=held0.1 rev=post-ack]
PASS RW31/B only frame0 showed; the held-wait old frame landed NO commit
PASS RW31/B held-wait old frame minted NO new-revision ticket (frame0's ticket only)
PASS RW31/B the completed post-ACK wait was fenced TYPED at the after-wait provenance check
PASS RW31/B the fence is not an end; EOS reached
PASS boundedWait [RaceArms2.swift:386 ackDoneA]
PASS RW32/A seek ACK after actual flush receipt
PASS RW32/A barrier ran with the TARGET revision before the bump
PASS RW32/A the flush receipt ACTUALLY dropped the pre-seek queue
PASS RW32/A the bump published only after the receipt
PASS RW32/A first pull parked
PASS RW32/A second pull parked
PASS boundedWait [RaceArms2.swift:398 runDoneA]
PASS RW32/A post-barrier pulls carry only NEW production - no old digest can surface
PASS boundedWait [RaceArms2.swift:414 ackDoneB]
PASS RW32/B typed barrier failure is a typed seek refusal (false)
PASS RW32/B NO revision bump on a failed barrier
PASS RW32/B failed barrier did not drop source state
PASS RW32/B first pull parked
PASS RW32/B second pull parked
PASS boundedWait [RaceArms2.swift:425 runDoneB]
PASS RW32/B refused seek: pre-seek production still admits under the unchanged revision
PASS boundedWait [RaceArms2.swift:437 ackDoneC]
PASS RW32/C .unsupported fails closed: typed refusal, no bump
PASS RW32/D older reset parked in the barrier
PASS boundedWait [RaceArms2.swift:451 doneD2]
PASS RW32/D the newer reset wins and ACKs
PASS boundedWait [RaceArms2.swift:454 doneD1]
PASS RW32/D the superseded older reset publishes nothing (typed false)
PASS RW32/D exactly one bump across overlapping resets
PASS RW32/D both resets ran the barrier
PASS RW32/E first pull parked
PASS RW32/E barrier in flight
PASS RW32/E the crossed pull is GATED: zero admissions, zero shows while the barrier is in flight
PASS boundedWait [RaceArms2.swift:480 ackDoneE]
PASS RW32/E ACK lands only after the actual receipt
PASS RW32/E pump re-pulled after the fence
PASS boundedWait [RaceArms2.swift:484 runDoneE]
PASS RW32/E the crossed pull was fenced TYPED after the barrier, then EOS
PASS RW33 the outer commit still landed (no deadlock)
PASS RW33 reentrant bump/mayFinish/commitFrame are TYPED refusals
PASS RW33 every reentrant call counted (cancel+bump+mayFinish+commit)
PASS RW33 reentrant cancel/bump changed nothing
PASS RW33 the cell is still live after the section (cancel was refused)
PASS RW14 runningGen born with active transition
PASS RW14 beginStop -> teardownOwned
PASS RW14 runningGen nil in the SAME transition (no late-running window)
PASS RW14 NEG second beginStop no-op (single teardown owner)
PASS RW14 NEG finishStop(wrong g) ignored
PASS RW14 generations strictly monotonic, no reuse
PASS RW15 failStop -> failed terminal
PASS RW15 restart after failed teardown refused (retained handle never overwritten)
PASS RW15 NEG finishStop after failStop is NOT a fake completion
PASS RW15 NEG no re-teardown, no running resurrection in failed
PASS RW15 failStart terminal, start refused
PASS RW16 stop during starting -> startWillTearDown (stop does NOT tear down)
PASS RW16 runningGen never born for torn-down start
PASS RW16 commitStart after stop race refused
PASS RW16 abort in stopping completes the stop once
PASS RW17 active generation admitted
PASS RW17 late callback from retired generation fenced + counted
PASS RW17 every stale call counted (no dedup)
PASS RW17 old generation stays fenced after new commit
PASS RW18 3 frames admitted
PASS RW18 receipt holds retired-session evidence across reset
PASS RW18 live counters zero after reset
PASS RW18 NEG overflow drop byte-exact + sticky latch
PASS RW18 NEG partial-frame tail refused byte-exact, never misaligned
PASS RW18 byte conservation requested==admitted+dropped
PASS RW18 reset clears the sticky latch
PASS RW19 producer pre-check sees running generation
PASS RW19 joined/absent stop-reset: re-check refuses (no old push into stopped session)
PASS RW19 new session generation differs from captured stale one
PASS RW20 ordered teardown sequence complete
PASS RW20 NEG foreign generation fulfills nothing
PASS RW20 NEG foreign session fulfills nothing
PASS RW20 NEG ceiling exact: 3 kept 2 dropped, refuses success
PASS RW20 NEG non-finite stamp counted, marked, refuses success
PASS RW21a export byte ceiling holds for every budget
PASS RW21b export budget does not poison the run verdict
ARM RW22 old=EXPECTED-FAIL reproduced(readerLeak=true) revised-core=PASS-by-control native=BLOCKED(Mac callback body owner-run)
PASS RW22 control: exit-on-nil drains to zero
RW14-RW22 L9 teardown subset done (RW21 now ACCEPTANCE after production fix; RW22 ARM status).
PASS boundedWait [RaceArms2.swift:544 sem]
PASS RW34/A pre-terminal frame passes through
PASS RW34/A first terminal delivered once, then replayed idempotently (late frame/second terminal/starve/failure never surface)
PASS RW34/A inner source never pulled again once latched (revival fence)
PASS RW34/A session binding preserved
PASS RW34/A no violation before any pump-side report
PASS RW34/A violation hook observable (count + last kind)
PASS boundedWait [RaceArms2.swift:559 barrierSem]
PASS RW34/A stateless source barrier is the typed .flushed receipt
PASS boundedWait [RaceArms2.swift:568 semB]
PASS RW34/B typed failure terminal latched and replayed (later EOS never leaks)
PASS RW34/B inner never pulled after failure latch
PASS boundedWait [RaceArms2.swift:585 semC]
PASS RW34/C only the pre-terminal frame shows; the ghost frame never lands
PASS RW34/C exactly one typed EOS finalization
PASS boundedWait [RaceArms2.swift:620 semA]
PASS RW35/A anchor frame shows on arrival under a per-read jump clock (single decisionNow sample)
PASS RW35/A the shown frame is the anchor frame
PASS RW35/A no spurious long wait minted by a double clock sample
PASS RW35/A clean EOS after the anchor frame
PASS boundedWait [RaceArms2.swift:642 semB]
PASS RW35/B both frames show in pts order
PASS RW35/B exactly one pacing wait (anchor frame shows on arrival)
PASS RW35/B the wait is the pts delta off the anchor, never a wall-absolute
PASS RW35/C decider: exactly-on-pts shows (the anchor-frame case)
PASS RW35/C decider: half-frame-late drops (the double-sample failure mode)
PASS RW35/C decider: early frame waits its delta
ALL RACE WITNESSES PASS (incl RW34/RW35)
```
