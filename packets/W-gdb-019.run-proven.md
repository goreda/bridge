# W-gdb-019 adversarial seek vector pack
state: candidate
solver lab: unclaimed
reviewer lab: unclaimed
id: W-gdb-019

```packet-json
{
  "packet_id": "W-gdb-019",
  "writer": "gdb",
  "code_owner": "gdb integrator (gorav lane)",
  "product_repo": "goreda/gorav",
  "product_sha": "91a359f7b38cc0e6c4974661d85f389ef6041b1f",
  "touched_files": [
    {
      "path": "Sources/GorAVSeekComposition/SeekComposition.swift",
      "excerpt_block": "source1"
    }
  ],
  "interface": {
    "signatures": "coordinateSeekAudio(audioBinding:audioCorrelation:videoSeek:firstFrameAnchor:decoder:session:sink:target:targetSeconds:correlation:parkedVideo:stopAndJoinProducer:resumeProducer:closeAudio:onAudioRingReset:onAudioSeekDone:) async -> SeekAudioOutcome",
    "types": "SeekAudioOutcome 8 cases; AudioSeekResult { refused(AudioSeekRefusal), nativeReady(binding,correlation,commonTarget,seekTicks), closeRequired(binding,correlation,nativeCode) }; AudioSeekRefusal 7 cases (prose)",
    "ownership_lifetime": "async orchestration; injected closures; no retained state across vectors",
    "caller": "seek-vector checker (reviewer-runnable)",
    "callee": "SeekOrchestration.coordinateSeekAudio(...) -> SeekAudioOutcome + AudioSeekResult (pinned vocabulary)"
  },
  "test": {
    "command": "swift run seek-composition-tests",
    "expected": "exit 0; suite stays green incl. the (c4) parked case; vector pack replay rows green; one flipped expected outcome fails with its vector id",
    "fixture_block": "fixtures1"
  },
  "target": {
    "branch": "main",
    "paths": [
      "kits/seek-vectors/",
      "Sources/seek-composition-tests/"
    ],
    "return_form": "patch"
  },
  "run_recipe": {
    "inline_files": [
      {
        "path": "Sources/seek-composition-tests/SeekCompositionTests.swift",
        "block": "rf0"
      },
      {
        "path": "Sources/seek-composition-tests/SeekVectorPack.swift",
        "block": "rf1"
      },
      {
        "path": "Sources/seek-composition-tests/SeekVectorReplay.swift",
        "block": "rf2"
      }
    ]
  },
  "run_proof": {
    "version": 1,
    "product_sha": "91a359f7b38cc0e6c4974661d85f389ef6041b1f",
    "command": "swift run seek-composition-tests",
    "system": "Linux",
    "clean_checkout": true,
    "ran_at": "2026-11-15T23:04:42.881537+00:00",
    "kind": "module",
    "expected_exit": 0,
    "exit_code": 0,
    "expected_log_contains": "ALL_CHECKS_PASS",
    "inline_files": [
      {
        "path": "Sources/seek-composition-tests/SeekCompositionTests.swift",
        "block": "rf0",
        "sha256": "4d3218d975a57d2f5b4331590180a30d41ad60aa06f23851308e3bf952ba9e8d"
      },
      {
        "path": "Sources/seek-composition-tests/SeekVectorPack.swift",
        "block": "rf1",
        "sha256": "aeaa1460ee4432bd98f2e0b46a7702a8d8637640ab7945acea8b320ac29ad359"
      },
      {
        "path": "Sources/seek-composition-tests/SeekVectorReplay.swift",
        "block": "rf2",
        "sha256": "26f5e056c53262d983f54cee03634dbe0d45336240876f845de50eeec22182c8"
      }
    ],
    "log_block": "actual_run_log",
    "log_sha256": "ed95a6c1139917a553822562777fcaf2d6f7ee82ded01c0b904bae21609258db",
    "last_5_lines": [
      "DIGEST cancelWait terminal=stoppedEarly pushed=0",
      "DIGEST order out=nativeReady revAtReset=1 preRev=1",
      "DIGEST repeated resets=2",
      "DIGEST masterLoss waits=1 terminal=failed(-94) pushed=0",
      "DIGEST initialMasterLoss terminal=failed(-94) pushed=0"
    ],
    "receipt_sha256": "3eedeca698f3e1190878fc805a192338d0f6e4942271389604a171c514a6e2f3"
  }
}
```

## problem (what fails for the user)
seeks pass through SeekComposition's typed outcomes, but there is no independent adversarial vector pack a reviewer can replay: edge seeks (GOP boundary, pre-zero, edit-list offset, back-to-back, seek-during-seek, seek-to-EOF) could regress silently.

## reproducer
- repo: ohal/gorav @ 2112af0d60df16c5473173b664903f76ce54173e (branch ohal/gorav; PR #3 head).
- real source: Sources/GorAVSeekComposition/SeekComposition.swift (sha256 6c43336c, 17930B) - the orchestration incl. the parkedVideo gate skip; Sources/seek-composition-tests/SeekCompositionTests.swift (sha256 f6a1ecfc, 33979B) - the existing suite.
- real test command: swift run seek-composition-tests (exit 0 on Linux, Swift 6.1.2, incl. the (c4) parked case).

## expected behaviour
a JSON seek-vector pack: the six edge classes above, each with the expected decision table (accepted target, anchor expectation, reset requirement, typed outcome); deterministic generator + checker scoring a candidate seek planner.

## exact call site and interface
coordinateSeekAudio's typed outcomes (pinned source) are the vocabulary the vectors assert; the pack's schema is the deliverable interface.

## pinned ABI decisions (integrator, 2026-11-15)
the typed outcome vocabularies the vectors assert (SeekComposition.swift excerpt + FFmpegSoftwareAudioDecoder.swift, same pin):
- public enum SeekAudioOutcome: String { nativeReady, resumeRefusedMuted, closeRequired, refusedMuted, ringResetRefusedMuted, firstFrameTimeoutMuted, videoRefusedResumed, ringResetRefusedResumed } - a refused VIDEO seek mutates nothing (producer resumed, ring intact); after a COMMITTED video seek there is no rollback: refused ring reset / refused audio seek / frame0 timeout CLOSE the audio leg (typed mute)
- public enum AudioSeekResult { refused(AudioSeekRefusal), nativeReady(binding: AudioSourceBinding, correlation: UInt64, commonTarget: RationalTime, seekTicks: Int64), closeRequired(binding: AudioSourceBinding, correlation: UInt64, nativeCode: Int32) } - av_seek_frame can mutate even on failure: closeRequired, never resume
- AudioSeekRefusal cases at the pin: .closed, .staleBinding, .poisoned, .legacyMode, .invalidTarget, .unknownOrigin, .notSeekable
every vector's expected outcome is one of these exact cases - no invented outcome strings.

## behaviour that must not change
existing composition checks stay green incl. (c4); no media bytes - synthetic stream descriptions only.

## acceptance test (from the product repo)
the pack replays green against the pinned orchestration; one flipped expected outcome fails; generator is byte-deterministic across runs.

## pinned excerpts (gorav-src @ 2112af0d60df16c5473173b664903f76ce54173e)
### Sources/GorAVSeekComposition/SeekComposition.swift (sha256 6c43336c, lines 232-285 of 312)
```swift id=source1
    public static func coordinateSeekAudio(
        audioBinding: AudioSourceBinding,
        audioCorrelation: UInt64?,
        videoSeek: () async -> Bool,                     // true = committed (pump in seek-landing)
        firstFrameAnchor: () async -> MediaWallAnchor?,  // RULES.md:69 gate: first PRESENTED frame's anchor, nil on timeout
        decoder: FFmpegSoftwareAudioDecoder,
        session: SessionID,
        sink: any AudioSinkControlling,
        target: RationalTime,
        targetSeconds: Double,
        correlation: UInt64,
        /// PARKED seek (video paused): frame0 cannot present before resume
        /// and the render path is quiesced, so the RULES.md:69 render-order
        /// gate is vacuous until resume. Blocking on it stalls the seek for
        /// the full gate window and then MUTES audio
        /// (firstFrameTimeoutMuted) for a seek that is legal while paused.
        /// When true the gate is skipped and the producer is rearmed with a
        /// nil shared anchor (the same supported shape as the
        /// video-refused-resumed path); the pump's landing discipline
        /// re-arms the presentation anchor at the first accepted present
        /// after resume, and the resume path's first-frame watch delivers
        /// acceptFirstFrame there.
        parkedVideo: Bool = false,
        stopAndJoinProducer: () async -> Void,
        resumeProducer: (AudioSourceBinding, UInt64?, MediaWallAnchor?, UInt64) -> Bool,
        closeAudio: () async -> Void,
        onAudioRingReset: (() -> Void)? = nil,
        onAudioSeekDone: ((AudioSeekResult) -> Void)? = nil
    ) async -> SeekAudioOutcome {
        let originalFence = sink.currentFenceGeneration
        await stopAndJoinProducer()
        guard await videoSeek() else {
            // Video refused PRE-mutation: resume with ring INTACT - truly
            // nothing mutated (provider cursors AND sink state).
            guard resumeProducer(audioBinding, audioCorrelation, nil, originalFence) else {
                await closeAudio()
                return .resumeRefusedMuted
            }
            return .videoRefusedResumed
        }
        // A committed seek must present frame0 before any audio mutation
        // (skipped parked: the gate is vacuous while the render path is
        // quiesced - see parkedVideo above).
        let anchor: MediaWallAnchor?
        if parkedVideo {
            anchor = nil
        } else {
            guard let a = await firstFrameAnchor() else {
                await closeAudio()
                return .firstFrameTimeoutMuted
            }
            anchor = a
        }
        // Video COMMITTED and frame0 accepted: reset the quiesced ring.
```

## roles and state
solver lab: unclaimed. reviewer lab: unclaimed (writes failure cases first, blind to the fix). neither approval is product acceptance; the owner's eyes close it.

secret scan: clean

```json id=fixtures1
[{"class":"seek-to-EOF","expectedOutcome":"nativeReady"},
 {"class":"parked-seek","parkedVideo":true,"expectedOutcome":"nativeReady","note":"frame0 gate vacuous while parked"},
 {"class":"ring-reset-refused-after-commit","expectedOutcome":"ringResetRefusedMuted"}]
```

## repair note (arch-196x item 4)
inline files: vendored seek-composition-tests sources (incl. SeekVectorReplay.swift, SV-011 corrected) + kits/seek-vectors from gorav main (arch-196s disposition 12/15). FFmpeg-dependent target: needs the pinned 7.1 provider headers on the runner. Expected per disposition: vector rows 18/18 PASS, negative control flipped SV-001 FAILs; pre-existing media-leg failures (FAILURES=24, pinned 7.1 lacks pcm_s16le) are environmental - the vendored replay runs before the media-leg exit.











[product code block removed here - block 2537 item 3, 2026-12-25: this code is product source and travels
as a SOURCE PACKET <project>@<sha12> over i2i, not on this page (2536 item 4)]

[product code block removed here - block 2537 item 3, 2026-12-25: this code is product source and travels
as a SOURCE PACKET <project>@<sha12> over i2i, not on this page (2536 item 4)]

[product code block removed here - block 2537 item 3, 2026-12-25: this code is product source and travels
as a SOURCE PACKET <project>@<sha12> over i2i, not on this page (2536 item 4)]

```text id=actual_run_log
warning: 'tree': found 1 file(s) which are unhandled; explicitly declare them as resources or exclude from the target
    /tmp/packet-proof-2hdhyswn/tree/Sources/seek-composition-tests/README-SEEKVECTORS.md
Building for debugging...
[0/16] Write sources
[6/16] Compiling GorAVCAtomics gorav_atomics.c
[7/16] Write swift-version--6630B1A18289934C.txt
[9/19] Compiling GorAVCore AdmissionTable.swift
[10/19] Compiling GorAVCore Boundary.swift
[11/19] Emitting module GorAVCore
[12/20] Compiling GorAVCore OpenURLRouter.swift
[13/21] Wrapping AST for GorAVCore for debugging
[15/25] Emitting module GorAVNativeProbeKit
[16/27] Compiling GorAVNativeProbeKit NativeProbe.swift
[17/27] Compiling GorAVNativeProbeKit PacketFeedMachine.swift
[18/27] Compiling GorAVNativeProbeKit DemuxerPolicy.swift
[19/27] Compiling GorAVNativeProbeKit GorAVSeekContract.swift
[20/27] Compiling GorAVNativeProbeKit LeaseTable.swift
[21/28] Wrapping AST for GorAVNativeProbeKit for debugging
[23/51] Emitting module GorAVPlaybackCore
[24/72] Compiling GorAVPlaybackCore LabYtdlpAdapter.swift
[25/72] Compiling GorAVPlaybackCore Lane0Contract.swift
[26/72] Compiling GorAVPlaybackCore LifetimeRegistry.swift
[27/72] Compiling GorAVPlaybackCore ObservationSurface.swift
[28/72] Compiling GorAVPlaybackCore PlayArguments.swift
[29/72] Compiling GorAVPlaybackCore PlaybackCore.swift
[30/72] Compiling GorAVPlaybackCore PlayerControlPlane.swift
[31/72] Compiling GorAVPlaybackCore PlayheadObservers.swift
[32/72] Compiling GorAVPlaybackCore PlayheadPosition.swift
[33/72] Compiling GorAVPlaybackCore PreparedAdoption.swift
[34/72] Compiling GorAVPlaybackCore PreparedShotSession.swift
[35/72] Compiling GorAVPlaybackCore PreparedVideoFrameSource.swift
[36/72] Compiling GorAVPlaybackCore ReadinessAnchorSession.swift
[37/72] Compiling GorAVPlaybackCore RenderGraph.swift
[38/72] Compiling GorAVPlaybackCore SPSC.swift
[39/72] Compiling GorAVPlaybackCore ShellSeekBridge.swift
[40/72] Compiling GorAVPlaybackCore StageGeometry.swift
[41/72] Compiling GorAVPlaybackCore TapCropDetector.swift
[42/72] Compiling GorAVPlaybackCore TimingLedger.swift
[43/72] Compiling GorAVPlaybackCore UniformPacking.swift
[44/72] Compiling GorAVPlaybackCore WindowModePlan.swift
[45/72] Compiling GorAVPlaybackCore AudioTrackPlan.swift
/tmp/packet-proof-2hdhyswn/tree/Sources/GorAVPlaybackCore/CoreSeekDriver.swift:84:14: warning: instance method 'lock' is unavailable from asynchronous contexts; Use async-safe scoped locking instead; this is an error in the Swift 6 language mode; this is an error in the Swift 6 language mode
 82 |         catch { return .admissionRefused(reason: .unsupported("\(error)")) }
 83 |         let adopted = txn.reservedRevision   // PINNED HANDSHAKE: adopt, never reserve separately
 84 |         lock.lock(); active = txn; lock.unlock()
    |              `- warning: instance method 'lock' is unavailable from asynchronous contexts; Use async-safe scoped locking instead; this is an error in the Swift 6 language mode; this is an error in the Swift 6 language mode
 85 |         defer { lock.lock(); active = nil; lock.unlock() }
 86 |         do { try txn.execute() }

/tmp/packet-proof-2hdhyswn/tree/Sources/GorAVPlaybackCore/CoreSeekDriver.swift:84:41: warning: instance method 'unlock' is unavailable from asynchronous contexts; Use async-safe scoped locking instead; this is an error in the Swift 6 language mode; this is an error in the Swift 6 language mode
 82 |         catch { return .admissionRefused(reason: .unsupported("\(error)")) }
 83 |         let adopted = txn.reservedRevision   // PINNED HANDSHAKE: adopt, never reserve separately
 84 |         lock.lock(); active = txn; lock.unlock()
    |                                         `- warning: instance method 'unlock' is unavailable from asynchronous contexts; Use async-safe scoped locking instead; this is an error in the Swift 6 language mode; this is an error in the Swift 6 language mode
 85 |         defer { lock.lock(); active = nil; lock.unlock() }
 86 |         do { try txn.execute() }

/tmp/packet-proof-2hdhyswn/tree/Sources/GorAVPlaybackCore/CoreSeekDriver.swift:85:22: warning: instance method 'lock' is unavailable from asynchronous contexts; Use async-safe scoped locking instead; this is an error in the Swift 6 language mode; this is an error in the Swift 6 language mode
 83 |         let adopted = txn.reservedRevision   // PINNED HANDSHAKE: adopt, never reserve separately
 84 |         lock.lock(); active = txn; lock.unlock()
 85 |         defer { lock.lock(); active = nil; lock.unlock() }
    |                      `- warning: instance method 'lock' is unavailable from asynchronous contexts; Use async-safe scoped locking instead; this is an error in the Swift 6 language mode; this is an error in the Swift 6 language mode
 86 |         do { try txn.execute() }
 87 |         catch {

/tmp/packet-proof-2hdhyswn/tree/Sources/GorAVPlaybackCore/CoreSeekDriver.swift:85:49: warning: instance method 'unlock' is unavailable from asynchronous contexts; Use async-safe scoped locking instead; this is an error in the Swift 6 language mode; this is an error in the Swift 6 language mode
 83 |         let adopted = txn.reservedRevision   // PINNED HANDSHAKE: adopt, never reserve separately
 84 |         lock.lock(); active = txn; lock.unlock()
 85 |         defer { lock.lock(); active = nil; lock.unlock() }
    |                                                 `- warning: instance method 'unlock' is unavailable from asynchronous contexts; Use async-safe scoped locking instead; this is an error in the Swift 6 language mode; this is an error in the Swift 6 language mode
 86 |         do { try txn.execute() }
 87 |         catch {

/tmp/packet-proof-2hdhyswn/tree/Sources/GorAVPlaybackCore/DecodedFrameLeaseBridge.swift:215:14: warning: instance method 'lock' is unavailable from asynchronous contexts; Use async-safe scoped locking instead; this is an error in the Swift 6 language mode; this is an error in the Swift 6 language mode
213 |     @discardableResult
214 |     public func close(drainBudgetNanoseconds: UInt64 = 2_000_000_000) async -> CloseReport {
215 |         lock.lock()
    |              `- warning: instance method 'lock' is unavailable from asynchronous contexts; Use async-safe scoped locking instead; this is an error in the Swift 6 language mode; this is an error in the Swift 6 language mode
216 |         if let report = latchedReport { lock.unlock(); return report }
217 |         lock.unlock()

/tmp/packet-proof-2hdhyswn/tree/Sources/GorAVPlaybackCore/DecodedFrameLeaseBridge.swift:216:46: warning: instance method 'unlock' is unavailable from asynchronous contexts; Use async-safe scoped locking instead; this is an error in the Swift 6 language mode; this is an error in the Swift 6 language mode
214 |     public func close(drainBudgetNanoseconds: UInt64 = 2_000_000_000) async -> CloseReport {
215 |         lock.lock()
216 |         if let report = latchedReport { lock.unlock(); return report }
    |                                              `- warning: instance method 'unlock' is unavailable from asynchronous contexts; Use async-safe scoped locking instead; this is an error in the Swift 6 language mode; this is an error in the Swift 6 language mode
217 |         lock.unlock()
218 | 

/tmp/packet-proof-2hdhyswn/tree/Sources/GorAVPlaybackCore/DecodedFrameLeaseBridge.swift:217:14: warning: instance method 'unlock' is unavailable from asynchronous contexts; Use async-safe scoped locking instead; this is an error in the Swift 6 language mode; this is an error in the Swift 6 language mode
215 |         lock.lock()
216 |         if let report = latchedReport { lock.unlock(); return report }
217 |         lock.unlock()
    |              `- warning: instance method 'unlock' is unavailable from asynchronous contexts; Use async-safe scoped locking instead; this is an error in the Swift 6 language mode; this is an error in the Swift 6 language mode
218 | 
219 |         store.close()

/tmp/packet-proof-2hdhyswn/tree/Sources/GorAVPlaybackCore/DecodedFrameLeaseBridge.swift:223:18: warning: instance method 'lock' is unavailable from asynchronous contexts; Use async-safe scoped locking instead; this is an error in the Swift 6 language mode; this is an error in the Swift 6 language mode
221 |         let deadline = DispatchTime.now().uptimeNanoseconds &+ drainBudgetNanoseconds
222 |         while true {
223 |             lock.lock()
    |                  `- warning: instance method 'lock' is unavailable from asynchronous contexts; Use async-safe scoped locking instead; this is an error in the Swift 6 language mode; this is an error in the Swift 6 language mode
224 |             let inFlight = inFlightDecoderReleases
225 |             lock.unlock()

/tmp/packet-proof-2hdhyswn/tree/Sources/GorAVPlaybackCore/DecodedFrameLeaseBridge.swift:225:18: warning: instance method 'unlock' is unavailable from asynchronous contexts; Use async-safe scoped locking instead; this is an error in the Swift 6 language mode; this is an error in the Swift 6 language mode
223 |             lock.lock()
224 |             let inFlight = inFlightDecoderReleases
225 |             lock.unlock()
    |                  `- warning: instance method 'unlock' is unavailable from asynchronous contexts; Use async-safe scoped locking instead; this is an error in the Swift 6 language mode; this is an error in the Swift 6 language mode
226 |             if inFlight == 0 || DispatchTime.now().uptimeNanoseconds >= deadline { break }
227 |             try? await Task.sleep(nanoseconds: 1_000_000)

/tmp/packet-proof-2hdhyswn/tree/Sources/GorAVPlaybackCore/DecodedFrameLeaseBridge.swift:230:14: warning: instance method 'lock' is unavailable from asynchronous contexts; Use async-safe scoped locking instead; this is an error in the Swift 6 language mode; this is an error in the Swift 6 language mode
228 |         }
229 | 
230 |         lock.lock()
    |              `- warning: instance method 'lock' is unavailable from asynchronous contexts; Use async-safe scoped locking instead; this is an error in the Swift 6 language mode; this is an error in the Swift 6 language mode
231 |         var report = CloseReport()
232 |         report.retainedTotal = retainedTotal

/tmp/packet-proof-2hdhyswn/tree/Sources/GorAVPlaybackCore/DecodedFrameLeaseBridge.swift:238:14: warning: instance method 'unlock' is unavailable from asynchronous contexts; Use async-safe scoped locking instead; this is an error in the Swift 6 language mode; this is an error in the Swift 6 language mode
236 |         report.undrainedDecoderReleases = inFlightDecoderReleases
237 |         latchedReport = report
238 |         lock.unlock()
    |              `- warning: instance method 'unlock' is unavailable from asynchronous contexts; Use async-safe scoped locking instead; this is an error in the Swift 6 language mode; this is an error in the Swift 6 language mode
239 |         return report
240 |     }

/tmp/packet-proof-2hdhyswn/tree/Sources/GorAVPlaybackCore/DecodedFrameLeaseBridge.swift:251:23: warning: instance method 'lock' is unavailable from asynchronous contexts; Use async-safe scoped locking instead; this is an error in the Swift 6 language mode; this is an error in the Swift 6 language mode
249 |         Task {
250 |             await decoder.releaseFrame(handle: handle, session: session)
251 |             self.lock.lock()
    |                       `- warning: instance method 'lock' is unavailable from asynchronous contexts; Use async-safe scoped locking instead; this is an error in the Swift 6 language mode; this is an error in the Swift 6 language mode
252 |             self.inFlightDecoderReleases -= 1
253 |             self.lock.unlock()

/tmp/packet-proof-2hdhyswn/tree/Sources/GorAVPlaybackCore/DecodedFrameLeaseBridge.swift:253:23: warning: instance method 'unlock' is unavailable from asynchronous contexts; Use async-safe scoped locking instead; this is an error in the Swift 6 language mode; this is an error in the Swift 6 language mode
251 |             self.lock.lock()
252 |             self.inFlightDecoderReleases -= 1
253 |             self.lock.unlock()
    |                       `- warning: instance method 'unlock' is unavailable from asynchronous contexts; Use async-safe scoped locking instead; this is an error in the Swift 6 language mode; this is an error in the Swift 6 language mode
254 |         }
255 |     }

/tmp/packet-proof-2hdhyswn/tree/Sources/GorAVPlaybackCore/CoreSeekDriver.swift:80:103: warning: code after 'return' will never be executed
 78 |         catch SeekRefusal.stale { return .admissionRefused(reason: .stale) }
 79 |         catch SeekRefusal.closed { return .admissionRefused(reason: .closed) }
 80 |         catch SeekRefusal.legacyRejected(let r) { return .admissionRefused(reason: .legacyRejected) ; _ = r }
    |                                                                                                       `- warning: code after 'return' will never be executed
 81 |         catch SeekRefusal.unsupported(let m) { return .admissionRefused(reason: .unsupported(m)) }
 82 |         catch { return .admissionRefused(reason: .unsupported("\(error)")) }
[46/72] Compiling GorAVPlaybackCore ColorStage.swift
/tmp/packet-proof-2hdhyswn/tree/Sources/GorAVPlaybackCore/CoreSeekDriver.swift:84:14: warning: instance method 'lock' is unavailable from asynchronous contexts; Use async-safe scoped locking instead; this is an error in the Swift 6 language mode; this is an error in the Swift 6 language mode
 82 |         catch { return .admissionRefused(reason: .unsupported("\(error)")) }
 83 |         let adopted = txn.reservedRevision   // PINNED HANDSHAKE: adopt, never reserve separately
 84 |         lock.lock(); active = txn; lock.unlock()
    |              `- warning: instance method 'lock' is unavailable from asynchronous contexts; Use async-safe scoped locking instead; this is an error in the Swift 6 language mode; this is an error in the Swift 6 language mode
 85 |         defer { lock.lock(); active = nil; lock.unlock() }
 86 |         do { try txn.execute() }

/tmp/packet-proof-2hdhyswn/tree/Sources/GorAVPlaybackCore/CoreSeekDriver.swift:84:41: warning: instance method 'unlock' is unavailable from asynchronous contexts; Use async-safe scoped locking instead; this is an error in the Swift 6 language mode; this is an error in the Swift 6 language mode
 82 |         catch { return .admissionRefused(reason: .unsupported("\(error)")) }
 83 |         let adopted = txn.reservedRevision   // PINNED HANDSHAKE: adopt, never reserve separately
 84 |         lock.lock(); active = txn; lock.unlock()
    |                                         `- warning: instance method 'unlock' is unavailable from asynchronous contexts; Use async-safe scoped locking instead; this is an error in the Swift 6 language mode; this is an error in the Swift 6 language mode
 85 |         defer { lock.lock(); active = nil; lock.unlock() }
 86 |         do { try txn.execute() }

/tmp/packet-proof-2hdhyswn/tree/Sources/GorAVPlaybackCore/CoreSeekDriver.swift:85:22: warning: instance method 'lock' is unavailable from asynchronous contexts; Use async-safe scoped locking instead; this is an error in the Swift 6 language mode; this is an error in the Swift 6 language mode
 83 |         let adopted = txn.reservedRevision   // PINNED HANDSHAKE: adopt, never reserve separately
 84 |         lock.lock(); active = txn; lock.unlock()
 85 |         defer { lock.lock(); active = nil; lock.unlock() }
    |                      `- warning: instance method 'lock' is unavailable from asynchronous contexts; Use async-safe scoped locking instead; this is an error in the Swift 6 language mode; this is an error in the Swift 6 language mode
 86 |         do { try txn.execute() }
 87 |         catch {

/tmp/packet-proof-2hdhyswn/tree/Sources/GorAVPlaybackCore/CoreSeekDriver.swift:85:49: warning: instance method 'unlock' is unavailable from asynchronous contexts; Use async-safe scoped locking instead; this is an error in the Swift 6 language mode; this is an error in the Swift 6 language mode
 83 |         let adopted = txn.reservedRevision   // PINNED HANDSHAKE: adopt, never reserve separately
 84 |         lock.lock(); active = txn; lock.unlock()
 85 |         defer { lock.lock(); active = nil; lock.unlock() }
    |                                                 `- warning: instance method 'unlock' is unavailable from asynchronous contexts; Use async-safe scoped locking instead; this is an error in the Swift 6 language mode; this is an error in the Swift 6 language mode
 86 |         do { try txn.execute() }
 87 |         catch {

/tmp/packet-proof-2hdhyswn/tree/Sources/GorAVPlaybackCore/DecodedFrameLeaseBridge.swift:215:14: warning: instance method 'lock' is unavailable from asynchronous contexts; Use async-safe scoped locking instead; this is an error in the Swift 6 language mode; this is an error in the Swift 6 language mode
213 |     @discardableResult
214 |     public func close(drainBudgetNanoseconds: UInt64 = 2_000_000_000) async -> CloseReport {
215 |         lock.lock()
    |              `- warning: instance method 'lock' is unavailable from asynchronous contexts; Use async-safe scoped locking instead; this is an error in the Swift 6 language mode; this is an error in the Swift 6 language mode
216 |         if let report = latchedReport { lock.unlock(); return report }
217 |         lock.unlock()

/tmp/packet-proof-2hdhyswn/tree/Sources/GorAVPlaybackCore/DecodedFrameLeaseBridge.swift:216:46: warning: instance method 'unlock' is unavailable from asynchronous contexts; Use async-safe scoped locking instead; this is an error in the Swift 6 language mode; this is an error in the Swift 6 language mode
214 |     public func close(drainBudgetNanoseconds: UInt64 = 2_000_000_000) async -> CloseReport {
215 |         lock.lock()
216 |         if let report = latchedReport { lock.unlock(); return report }
    |                                              `- warning: instance method 'unlock' is unavailable from asynchronous contexts; Use async-safe scoped locking instead; this is an error in the Swift 6 language mode; this is an error in the Swift 6 language mode
217 |         lock.unlock()
218 | 

/tmp/packet-proof-2hdhyswn/tree/Sources/GorAVPlaybackCore/DecodedFrameLeaseBridge.swift:217:14: warning: instance method 'unlock' is unavailable from asynchronous contexts; Use async-safe scoped locking instead; this is an error in the Swift 6 language mode; this is an error in the Swift 6 language mode
215 |         lock.lock()
216 |         if let report = latchedReport { lock.unlock(); return report }
217 |         lock.unlock()
    |              `- warning: instance method 'unlock' is unavailable from asynchronous contexts; Use async-safe scoped locking instead; this is an error in the Swift 6 language mode; this is an error in the Swift 6 language mode
218 | 
219 |         store.close()

/tmp/packet-proof-2hdhyswn/tree/Sources/GorAVPlaybackCore/DecodedFrameLeaseBridge.swift:223:18: warning: instance method 'lock' is unavailable from asynchronous contexts; Use async-safe scoped locking instead; this is an error in the Swift 6 language mode; this is an error in the Swift 6 language mode
221 |         let deadline = DispatchTime.now().uptimeNanoseconds &+ drainBudgetNanoseconds
222 |         while true {
223 |             lock.lock()
    |                  `- warning: instance method 'lock' is unavailable from asynchronous contexts; Use async-safe scoped locking instead; this is an error in the Swift 6 language mode; this is an error in the Swift 6 language mode
224 |             let inFlight = inFlightDecoderReleases
225 |             lock.unlock()

/tmp/packet-proof-2hdhyswn/tree/Sources/GorAVPlaybackCore/DecodedFrameLeaseBridge.swift:225:18: warning: instance method 'unlock' is unavailable from asynchronous contexts; Use async-safe scoped locking instead; this is an error in the Swift 6 language mode; this is an error in the Swift 6 language mode
223 |             lock.lock()
224 |             let inFlight = inFlightDecoderReleases
225 |             lock.unlock()
    |                  `- warning: instance method 'unlock' is unavailable from asynchronous contexts; Use async-safe scoped locking instead; this is an error in the Swift 6 language mode; this is an error in the Swift 6 language mode
226 |             if inFlight == 0 || DispatchTime.now().uptimeNanoseconds >= deadline { break }
227 |             try? await Task.sleep(nanoseconds: 1_000_000)

/tmp/packet-proof-2hdhyswn/tree/Sources/GorAVPlaybackCore/DecodedFrameLeaseBridge.swift:230:14: warning: instance method 'lock' is unavailable from asynchronous contexts; Use async-safe scoped locking instead; this is an error in the Swift 6 language mode; this is an error in the Swift 6 language mode
228 |         }
229 | 
230 |         lock.lock()
    |              `- warning: instance method 'lock' is unavailable from asynchronous contexts; Use async-safe scoped locking instead; this is an error in the Swift 6 language mode; this is an error in the Swift 6 language mode
231 |         var report = CloseReport()
232 |         report.retainedTotal = retainedTotal

/tmp/packet-proof-2hdhyswn/tree/Sources/GorAVPlaybackCore/DecodedFrameLeaseBridge.swift:238:14: warning: instance method 'unlock' is unavailable from asynchronous contexts; Use async-safe scoped locking instead; this is an error in the Swift 6 language mode; this is an error in the Swift 6 language mode
236 |         report.undrainedDecoderReleases = inFlightDecoderReleases
237 |         latchedReport = report
238 |         lock.unlock()
    |              `- warning: instance method 'unlock' is unavailable from asynchronous contexts; Use async-safe scoped locking instead; this is an error in the Swift 6 language mode; this is an error in the Swift 6 language mode
239 |         return report
240 |     }

/tmp/packet-proof-2hdhyswn/tree/Sources/GorAVPlaybackCore/DecodedFrameLeaseBridge.swift:251:23: warning: instance method 'lock' is unavailable from asynchronous contexts; Use async-safe scoped locking instead; this is an error in the Swift 6 language mode; this is an error in the Swift 6 language mode
249 |         Task {
250 |             await decoder.releaseFrame(handle: handle, session: session)
251 |             self.lock.lock()
    |                       `- warning: instance method 'lock' is unavailable from asynchronous contexts; Use async-safe scoped locking instead; this is an error in the Swift 6 language mode; this is an error in the Swift 6 language mode
252 |             self.inFlightDecoderReleases -= 1
253 |             self.lock.unlock()

/tmp/packet-proof-2hdhyswn/tree/Sources/GorAVPlaybackCore/DecodedFrameLeaseBridge.swift:253:23: warning: instance method 'unlock' is unavailable from asynchronous contexts; Use async-safe scoped locking instead; this is an error in the Swift 6 language mode; this is an error in the Swift 6 language mode
251 |             self.lock.lock()
252 |             self.inFlightDecoderReleases -= 1
253 |             self.lock.unlock()
    |                       `- warning: instance method 'unlock' is unavailable from asynchronous contexts; Use async-safe scoped locking instead; this is an error in the Swift 6 language mode; this is an error in the Swift 6 language mode
254 |         }
255 |     }

/tmp/packet-proof-2hdhyswn/tree/Sources/GorAVPlaybackCore/CoreSeekDriver.swift:80:103: warning: code after 'return' will never be executed
 78 |         catch SeekRefusal.stale { return .admissionRefused(reason: .stale) }
 79 |         catch SeekRefusal.closed { return .admissionRefused(reason: .closed) }
 80 |         catch SeekRefusal.legacyRejected(let r) { return .admissionRefused(reason: .legacyRejected) ; _ = r }
    |                                                                                                       `- warning: code after 'return' will never be executed
 81 |         catch SeekRefusal.unsupported(let m) { return .admissionRefused(reason: .unsupported(m)) }
 82 |         catch { return .admissionRefused(reason: .unsupported("\(error)")) }
[47/72] Compiling GorAVPlaybackCore ControlBus.swift
/tmp/packet-proof-2hdhyswn/tree/Sources/GorAVPlaybackCore/CoreSeekDriver.swift:84:14: warning: instance method 'lock' is unavailable from asynchronous contexts; Use async-safe scoped locking instead; this is an error in the Swift 6 language mode; this is an error in the Swift 6 language mode
 82 |         catch { return .admissionRefused(reason: .unsupported("\(error)")) }
 83 |         let adopted = txn.reservedRevision   // PINNED HANDSHAKE: adopt, never reserve separately
 84 |         lock.lock(); active = txn; lock.unlock()
    |              `- warning: instance method 'lock' is unavailable from asynchronous contexts; Use async-safe scoped locking instead; this is an error in the Swift 6 language mode; this is an error in the Swift 6 language mode
 85 |         defer { lock.lock(); active = nil; lock.unlock() }
 86 |         do { try txn.execute() }

/tmp/packet-proof-2hdhyswn/tree/Sources/GorAVPlaybackCore/CoreSeekDriver.swift:84:41: warning: instance method 'unlock' is unavailable from asynchronous contexts; Use async-safe scoped locking instead; this is an error in the Swift 6 language mode; this is an error in the Swift 6 language mode
 82 |         catch { return .admissionRefused(reason: .unsupported("\(error)")) }
 83 |         let adopted = txn.reservedRevision   // PINNED HANDSHAKE: adopt, never reserve separately
 84 |         lock.lock(); active = txn; lock.unlock()
    |                                         `- warning: instance method 'unlock' is unavailable from asynchronous contexts; Use async-safe scoped locking instead; this is an error in the Swift 6 language mode; this is an error in the Swift 6 language mode
 85 |         defer { lock.lock(); active = nil; lock.unlock() }
 86 |         do { try txn.execute() }

/tmp/packet-proof-2hdhyswn/tree/Sources/GorAVPlaybackCore/CoreSeekDriver.swift:85:22: warning: instance method 'lock' is unavailable from asynchronous contexts; Use async-safe scoped locking instead; this is an error in the Swift 6 language mode; this is an error in the Swift 6 language mode
 83 |         let adopted = txn.reservedRevision   // PINNED HANDSHAKE: adopt, never reserve separately
 84 |         lock.lock(); active = txn; lock.unlock()
 85 |         defer { lock.lock(); active = nil; lock.unlock() }
    |                      `- warning: instance method 'lock' is unavailable from asynchronous contexts; Use async-safe scoped locking instead; this is an error in the Swift 6 language mode; this is an error in the Swift 6 language mode
 86 |         do { try txn.execute() }
 87 |         catch {

/tmp/packet-proof-2hdhyswn/tree/Sources/GorAVPlaybackCore/CoreSeekDriver.swift:85:49: warning: instance method 'unlock' is unavailable from asynchronous contexts; Use async-safe scoped locking instead; this is an error in the Swift 6 language mode; this is an error in the Swift 6 language mode
 83 |         let adopted = txn.reservedRevision   // PINNED HANDSHAKE: adopt, never reserve separately
 84 |         lock.lock(); active = txn; lock.unlock()
 85 |         defer { lock.lock(); active = nil; lock.unlock() }
    |                                                 `- warning: instance method 'unlock' is unavailable from asynchronous contexts; Use async-safe scoped locking instead; this is an error in the Swift 6 language mode; this is an error in the Swift 6 language mode
 86 |         do { try txn.execute() }
 87 |         catch {

/tmp/packet-proof-2hdhyswn/tree/Sources/GorAVPlaybackCore/DecodedFrameLeaseBridge.swift:215:14: warning: instance method 'lock' is unavailable from asynchronous contexts; Use async-safe scoped locking instead; this is an error in the Swift 6 language mode; this is an error in the Swift 6 language mode
213 |     @discardableResult
214 |     public func close(drainBudgetNanoseconds: UInt64 = 2_000_000_000) async -> CloseReport {
215 |         lock.lock()
    |              `- warning: instance method 'lock' is unavailable from asynchronous contexts; Use async-safe scoped locking instead; this is an error in the Swift 6 language mode; this is an error in the Swift 6 language mode
216 |         if let report = latchedReport { lock.unlock(); return report }
217 |         lock.unlock()

/tmp/packet-proof-2hdhyswn/tree/Sources/GorAVPlaybackCore/DecodedFrameLeaseBridge.swift:216:46: warning: instance method 'unlock' is unavailable from asynchronous contexts; Use async-safe scoped locking instead; this is an error in the Swift 6 language mode; this is an error in the Swift 6 language mode
214 |     public func close(drainBudgetNanoseconds: UInt64 = 2_000_000_000) async -> CloseReport {
215 |         lock.lock()
216 |         if let report = latchedReport { lock.unlock(); return report }
    |                                              `- warning: instance method 'unlock' is unavailable from asynchronous contexts; Use async-safe scoped locking instead; this is an error in the Swift 6 language mode; this is an error in the Swift 6 language mode
217 |         lock.unlock()
218 | 

/tmp/packet-proof-2hdhyswn/tree/Sources/GorAVPlaybackCore/DecodedFrameLeaseBridge.swift:217:14: warning: instance method 'unlock' is unavailable from asynchronous contexts; Use async-safe scoped locking instead; this is an error in the Swift 6 language mode; this is an error in the Swift 6 language mode
215 |         lock.lock()
216 |         if let report = latchedReport { lock.unlock(); return report }
217 |         lock.unlock()
    |              `- warning: instance method 'unlock' is unavailable from asynchronous contexts; Use async-safe scoped locking instead; this is an error in the Swift 6 language mode; this is an error in the Swift 6 language mode
218 | 
219 |         store.close()

/tmp/packet-proof-2hdhyswn/tree/Sources/GorAVPlaybackCore/DecodedFrameLeaseBridge.swift:223:18: warning: instance method 'lock' is unavailable from asynchronous contexts; Use async-safe scoped locking instead; this is an error in the Swift 6 language mode; this is an error in the Swift 6 language mode
221 |         let deadline = DispatchTime.now().uptimeNanoseconds &+ drainBudgetNanoseconds
222 |         while true {
223 |             lock.lock()
    |                  `- warning: instance method 'lock' is unavailable from asynchronous contexts; Use async-safe scoped locking instead; this is an error in the Swift 6 language mode; this is an error in the Swift 6 language mode
224 |             let inFlight = inFlightDecoderReleases
225 |             lock.unlock()

/tmp/packet-proof-2hdhyswn/tree/Sources/GorAVPlaybackCore/DecodedFrameLeaseBridge.swift:225:18: warning: instance method 'unlock' is unavailable from asynchronous contexts; Use async-safe scoped locking instead; this is an error in the Swift 6 language mode; this is an error in the Swift 6 language mode
223 |             lock.lock()
224 |             let inFlight = inFlightDecoderReleases
225 |             lock.unlock()
    |                  `- warning: instance method 'unlock' is unavailable from asynchronous contexts; Use async-safe scoped locking instead; this is an error in the Swift 6 language mode; this is an error in the Swift 6 language mode
226 |             if inFlight == 0 || DispatchTime.now().uptimeNanoseconds >= deadline { break }
227 |             try? await Task.sleep(nanoseconds: 1_000_000)

/tmp/packet-proof-2hdhyswn/tree/Sources/GorAVPlaybackCore/DecodedFrameLeaseBridge.swift:230:14: warning: instance method 'lock' is unavailable from asynchronous contexts; Use async-safe scoped locking instead; this is an error in the Swift 6 language mode; this is an error in the Swift 6 language mode
228 |         }
229 | 
230 |         lock.lock()
    |              `- warning: instance method 'lock' is unavailable from asynchronous contexts; Use async-safe scoped locking instead; this is an error in the Swift 6 language mode; this is an error in the Swift 6 language mode
231 |         var report = CloseReport()
232 |         report.retainedTotal = retainedTotal

/tmp/packet-proof-2hdhyswn/tree/Sources/GorAVPlaybackCore/DecodedFrameLeaseBridge.swift:238:14: warning: instance method 'unlock' is unavailable from asynchronous contexts; Use async-safe scoped locking instead; this is an error in the Swift 6 language mode; this is an error in the Swift 6 language mode
236 |         report.undrainedDecoderReleases = inFlightDecoderReleases
237 |         latchedReport = report
238 |         lock.unlock()
    |              `- warning: instance method 'unlock' is unavailable from asynchronous contexts; Use async-safe scoped locking instead; this is an error in the Swift 6 language mode; this is an error in the Swift 6 language mode
239 |         return report
240 |     }

/tmp/packet-proof-2hdhyswn/tree/Sources/GorAVPlaybackCore/DecodedFrameLeaseBridge.swift:251:23: warning: instance method 'lock' is unavailable from asynchronous contexts; Use async-safe scoped locking instead; this is an error in the Swift 6 language mode; this is an error in the Swift 6 language mode
249 |         Task {
250 |             await decoder.releaseFrame(handle: handle, session: session)
251 |             self.lock.lock()
    |                       `- warning: instance method 'lock' is unavailable from asynchronous contexts; Use async-safe scoped locking instead; this is an error in the Swift 6 language mode; this is an error in the Swift 6 language mode
252 |             self.inFlightDecoderReleases -= 1
253 |             self.lock.unlock()

/tmp/packet-proof-2hdhyswn/tree/Sources/GorAVPlaybackCore/DecodedFrameLeaseBridge.swift:253:23: warning: instance method 'unlock' is unavailable from asynchronous contexts; Use async-safe scoped locking instead; this is an error in the Swift 6 language mode; this is an error in the Swift 6 language mode
251 |             self.lock.lock()
252 |             self.inFlightDecoderReleases -= 1
253 |             self.lock.unlock()
    |                       `- warning: instance method 'unlock' is unavailable from asynchronous contexts; Use async-safe scoped locking instead; this is an error in the Swift 6 language mode; this is an error in the Swift 6 language mode
254 |         }
255 |     }

/tmp/packet-proof-2hdhyswn/tree/Sources/GorAVPlaybackCore/CoreSeekDriver.swift:80:103: warning: code after 'return' will never be executed
 78 |         catch SeekRefusal.stale { return .admissionRefused(reason: .stale) }
 79 |         catch SeekRefusal.closed { return .admissionRefused(reason: .closed) }
 80 |         catch SeekRefusal.legacyRejected(let r) { return .admissionRefused(reason: .legacyRejected) ; _ = r }
    |                                                                                                       `- warning: code after 'return' will never be executed
 81 |         catch SeekRefusal.unsupported(let m) { return .admissionRefused(reason: .unsupported(m)) }
 82 |         catch { return .admissionRefused(reason: .unsupported("\(error)")) }
[48/72] Compiling GorAVPlaybackCore CoreSeekDriver.swift
/tmp/packet-proof-2hdhyswn/tree/Sources/GorAVPlaybackCore/CoreSeekDriver.swift:84:14: warning: instance method 'lock' is unavailable from asynchronous contexts; Use async-safe scoped locking instead; this is an error in the Swift 6 language mode; this is an error in the Swift 6 language mode
 82 |         catch { return .admissionRefused(reason: .unsupported("\(error)")) }
 83 |         let adopted = txn.reservedRevision   // PINNED HANDSHAKE: adopt, never reserve separately
 84 |         lock.lock(); active = txn; lock.unlock()
    |              `- warning: instance method 'lock' is unavailable from asynchronous contexts; Use async-safe scoped locking instead; this is an error in the Swift 6 language mode; this is an error in the Swift 6 language mode
 85 |         defer { lock.lock(); active = nil; lock.unlock() }
 86 |         do { try txn.execute() }

/tmp/packet-proof-2hdhyswn/tree/Sources/GorAVPlaybackCore/CoreSeekDriver.swift:84:41: warning: instance method 'unlock' is unavailable from asynchronous contexts; Use async-safe scoped locking instead; this is an error in the Swift 6 language mode; this is an error in the Swift 6 language mode
 82 |         catch { return .admissionRefused(reason: .unsupported("\(error)")) }
 83 |         let adopted = txn.reservedRevision   // PINNED HANDSHAKE: adopt, never reserve separately
 84 |         lock.lock(); active = txn; lock.unlock()
    |                                         `- warning: instance method 'unlock' is unavailable from asynchronous contexts; Use async-safe scoped locking instead; this is an error in the Swift 6 language mode; this is an error in the Swift 6 language mode
 85 |         defer { lock.lock(); active = nil; lock.unlock() }
 86 |         do { try txn.execute() }

/tmp/packet-proof-2hdhyswn/tree/Sources/GorAVPlaybackCore/CoreSeekDriver.swift:85:22: warning: instance method 'lock' is unavailable from asynchronous contexts; Use async-safe scoped locking instead; this is an error in the Swift 6 language mode; this is an error in the Swift 6 language mode
 83 |         let adopted = txn.reservedRevision   // PINNED HANDSHAKE: adopt, never reserve separately
 84 |         lock.lock(); active = txn; lock.unlock()
 85 |         defer { lock.lock(); active = nil; lock.unlock() }
    |                      `- warning: instance method 'lock' is unavailable from asynchronous contexts; Use async-safe scoped locking instead; this is an error in the Swift 6 language mode; this is an error in the Swift 6 language mode
 86 |         do { try txn.execute() }
 87 |         catch {

/tmp/packet-proof-2hdhyswn/tree/Sources/GorAVPlaybackCore/CoreSeekDriver.swift:85:49: warning: instance method 'unlock' is unavailable from asynchronous contexts; Use async-safe scoped locking instead; this is an error in the Swift 6 language mode; this is an error in the Swift 6 language mode
 83 |         let adopted = txn.reservedRevision   // PINNED HANDSHAKE: adopt, never reserve separately
 84 |         lock.lock(); active = txn; lock.unlock()
 85 |         defer { lock.lock(); active = nil; lock.unlock() }
    |                                                 `- warning: instance method 'unlock' is unavailable from asynchronous contexts; Use async-safe scoped locking instead; this is an error in the Swift 6 language mode; this is an error in the Swift 6 language mode
 86 |         do { try txn.execute() }
 87 |         catch {

/tmp/packet-proof-2hdhyswn/tree/Sources/GorAVPlaybackCore/DecodedFrameLeaseBridge.swift:215:14: warning: instance method 'lock' is unavailable from asynchronous contexts; Use async-safe scoped locking instead; this is an error in the Swift 6 language mode; this is an error in the Swift 6 language mode
213 |     @discardableResult
214 |     public func close(drainBudgetNanoseconds: UInt64 = 2_000_000_000) async -> CloseReport {
215 |         lock.lock()
    |              `- warning: instance method 'lock' is unavailable from asynchronous contexts; Use async-safe scoped locking instead; this is an error in the Swift 6 language mode; this is an error in the Swift 6 language mode
216 |         if let report = latchedReport { lock.unlock(); return report }
217 |         lock.unlock()

/tmp/packet-proof-2hdhyswn/tree/Sources/GorAVPlaybackCore/DecodedFrameLeaseBridge.swift:216:46: warning: instance method 'unlock' is unavailable from asynchronous contexts; Use async-safe scoped locking instead; this is an error in the Swift 6 language mode; this is an error in the Swift 6 language mode
214 |     public func close(drainBudgetNanoseconds: UInt64 = 2_000_000_000) async -> CloseReport {
215 |         lock.lock()
216 |         if let report = latchedReport { lock.unlock(); return report }
    |                                              `- warning: instance method 'unlock' is unavailable from asynchronous contexts; Use async-safe scoped locking instead; this is an error in the Swift 6 language mode; this is an error in the Swift 6 language mode
217 |         lock.unlock()
218 | 

/tmp/packet-proof-2hdhyswn/tree/Sources/GorAVPlaybackCore/DecodedFrameLeaseBridge.swift:217:14: warning: instance method 'unlock' is unavailable from asynchronous contexts; Use async-safe scoped locking instead; this is an error in the Swift 6 language mode; this is an error in the Swift 6 language mode
215 |         lock.lock()
216 |         if let report = latchedReport { lock.unlock(); return report }
217 |         lock.unlock()
    |              `- warning: instance method 'unlock' is unavailable from asynchronous contexts; Use async-safe scoped locking instead; this is an error in the Swift 6 language mode; this is an error in the Swift 6 language mode
218 | 
219 |         store.close()

/tmp/packet-proof-2hdhyswn/tree/Sources/GorAVPlaybackCore/DecodedFrameLeaseBridge.swift:223:18: warning: instance method 'lock' is unavailable from asynchronous contexts; Use async-safe scoped locking instead; this is an error in the Swift 6 language mode; this is an error in the Swift 6 language mode
221 |         let deadline = DispatchTime.now().uptimeNanoseconds &+ drainBudgetNanoseconds
222 |         while true {
223 |             lock.lock()
    |                  `- warning: instance method 'lock' is unavailable from asynchronous contexts; Use async-safe scoped locking instead; this is an error in the Swift 6 language mode; this is an error in the Swift 6 language mode
224 |             let inFlight = inFlightDecoderReleases
225 |             lock.unlock()

/tmp/packet-proof-2hdhyswn/tree/Sources/GorAVPlaybackCore/DecodedFrameLeaseBridge.swift:225:18: warning: instance method 'unlock' is unavailable from asynchronous contexts; Use async-safe scoped locking instead; this is an error in the Swift 6 language mode; this is an error in the Swift 6 language mode
223 |             lock.lock()
224 |             let inFlight = inFlightDecoderReleases
225 |             lock.unlock()
    |                  `- warning: instance method 'unlock' is unavailable from asynchronous contexts; Use async-safe scoped locking instead; this is an error in the Swift 6 language mode; this is an error in the Swift 6 language mode
226 |             if inFlight == 0 || DispatchTime.now().uptimeNanoseconds >= deadline { break }
227 |             try? await Task.sleep(nanoseconds: 1_000_000)

/tmp/packet-proof-2hdhyswn/tree/Sources/GorAVPlaybackCore/DecodedFrameLeaseBridge.swift:230:14: warning: instance method 'lock' is unavailable from asynchronous contexts; Use async-safe scoped locking instead; this is an error in the Swift 6 language mode; this is an error in the Swift 6 language mode
228 |         }
229 | 
230 |         lock.lock()
    |              `- warning: instance method 'lock' is unavailable from asynchronous contexts; Use async-safe scoped locking instead; this is an error in the Swift 6 language mode; this is an error in the Swift 6 language mode
231 |         var report = CloseReport()
232 |         report.retainedTotal = retainedTotal

/tmp/packet-proof-2hdhyswn/tree/Sources/GorAVPlaybackCore/DecodedFrameLeaseBridge.swift:238:14: warning: instance method 'unlock' is unavailable from asynchronous contexts; Use async-safe scoped locking instead; this is an error in the Swift 6 language mode; this is an error in the Swift 6 language mode
236 |         report.undrainedDecoderReleases = inFlightDecoderReleases
237 |         latchedReport = report
238 |         lock.unlock()
    |              `- warning: instance method 'unlock' is unavailable from asynchronous contexts; Use async-safe scoped locking instead; this is an error in the Swift 6 language mode; this is an error in the Swift 6 language mode
239 |         return report
240 |     }

/tmp/packet-proof-2hdhyswn/tree/Sources/GorAVPlaybackCore/DecodedFrameLeaseBridge.swift:251:23: warning: instance method 'lock' is unavailable from asynchronous contexts; Use async-safe scoped locking instead; this is an error in the Swift 6 language mode; this is an error in the Swift 6 language mode
249 |         Task {
250 |             await decoder.releaseFrame(handle: handle, session: session)
251 |             self.lock.lock()
    |                       `- warning: instance method 'lock' is unavailable from asynchronous contexts; Use async-safe scoped locking instead; this is an error in the Swift 6 language mode; this is an error in the Swift 6 language mode
252 |             self.inFlightDecoderReleases -= 1
253 |             self.lock.unlock()

/tmp/packet-proof-2hdhyswn/tree/Sources/GorAVPlaybackCore/DecodedFrameLeaseBridge.swift:253:23: warning: instance method 'unlock' is unavailable from asynchronous contexts; Use async-safe scoped locking instead; this is an error in the Swift 6 language mode; this is an error in the Swift 6 language mode
251 |             self.lock.lock()
252 |             self.inFlightDecoderReleases -= 1
253 |             self.lock.unlock()
    |                       `- warning: instance method 'unlock' is unavailable from asynchronous contexts; Use async-safe scoped locking instead; this is an error in the Swift 6 language mode; this is an error in the Swift 6 language mode
254 |         }
255 |     }

/tmp/packet-proof-2hdhyswn/tree/Sources/GorAVPlaybackCore/CoreSeekDriver.swift:80:103: warning: code after 'return' will never be executed
 78 |         catch SeekRefusal.stale { return .admissionRefused(reason: .stale) }
 79 |         catch SeekRefusal.closed { return .admissionRefused(reason: .closed) }
 80 |         catch SeekRefusal.legacyRejected(let r) { return .admissionRefused(reason: .legacyRejected) ; _ = r }
    |                                                                                                       `- warning: code after 'return' will never be executed
 81 |         catch SeekRefusal.unsupported(let m) { return .admissionRefused(reason: .unsupported(m)) }
 82 |         catch { return .admissionRefused(reason: .unsupported("\(error)")) }
[49/72] Compiling GorAVPlaybackCore CropStage.swift
/tmp/packet-proof-2hdhyswn/tree/Sources/GorAVPlaybackCore/CoreSeekDriver.swift:84:14: warning: instance method 'lock' is unavailable from asynchronous contexts; Use async-safe scoped locking instead; this is an error in the Swift 6 language mode; this is an error in the Swift 6 language mode
 82 |         catch { return .admissionRefused(reason: .unsupported("\(error)")) }
 83 |         let adopted = txn.reservedRevision   // PINNED HANDSHAKE: adopt, never reserve separately
 84 |         lock.lock(); active = txn; lock.unlock()
    |              `- warning: instance method 'lock' is unavailable from asynchronous contexts; Use async-safe scoped locking instead; this is an error in the Swift 6 language mode; this is an error in the Swift 6 language mode
 85 |         defer { lock.lock(); active = nil; lock.unlock() }
 86 |         do { try txn.execute() }

/tmp/packet-proof-2hdhyswn/tree/Sources/GorAVPlaybackCore/CoreSeekDriver.swift:84:41: warning: instance method 'unlock' is unavailable from asynchronous contexts; Use async-safe scoped locking instead; this is an error in the Swift 6 language mode; this is an error in the Swift 6 language mode
 82 |         catch { return .admissionRefused(reason: .unsupported("\(error)")) }
 83 |         let adopted = txn.reservedRevision   // PINNED HANDSHAKE: adopt, never reserve separately
 84 |         lock.lock(); active = txn; lock.unlock()
    |                                         `- warning: instance method 'unlock' is unavailable from asynchronous contexts; Use async-safe scoped locking instead; this is an error in the Swift 6 language mode; this is an error in the Swift 6 language mode
 85 |         defer { lock.lock(); active = nil; lock.unlock() }
 86 |         do { try txn.execute() }

/tmp/packet-proof-2hdhyswn/tree/Sources/GorAVPlaybackCore/CoreSeekDriver.swift:85:22: warning: instance method 'lock' is unavailable from asynchronous contexts; Use async-safe scoped locking instead; this is an error in the Swift 6 language mode; this is an error in the Swift 6 language mode
 83 |         let adopted = txn.reservedRevision   // PINNED HANDSHAKE: adopt, never reserve separately
 84 |         lock.lock(); active = txn; lock.unlock()
 85 |         defer { lock.lock(); active = nil; lock.unlock() }
    |                      `- warning: instance method 'lock' is unavailable from asynchronous contexts; Use async-safe scoped locking instead; this is an error in the Swift 6 language mode; this is an error in the Swift 6 language mode
 86 |         do { try txn.execute() }
 87 |         catch {

/tmp/packet-proof-2hdhyswn/tree/Sources/GorAVPlaybackCore/CoreSeekDriver.swift:85:49: warning: instance method 'unlock' is unavailable from asynchronous contexts; Use async-safe scoped locking instead; this is an error in the Swift 6 language mode; this is an error in the Swift 6 language mode
 83 |         let adopted = txn.reservedRevision   // PINNED HANDSHAKE: adopt, never reserve separately
 84 |         lock.lock(); active = txn; lock.unlock()
 85 |         defer { lock.lock(); active = nil; lock.unlock() }
    |                                                 `- warning: instance method 'unlock' is unavailable from asynchronous contexts; Use async-safe scoped locking instead; this is an error in the Swift 6 language mode; this is an error in the Swift 6 language mode
 86 |         do { try txn.execute() }
 87 |         catch {

/tmp/packet-proof-2hdhyswn/tree/Sources/GorAVPlaybackCore/DecodedFrameLeaseBridge.swift:215:14: warning: instance method 'lock' is unavailable from asynchronous contexts; Use async-safe scoped locking instead; this is an error in the Swift 6 language mode; this is an error in the Swift 6 language mode
213 |     @discardableResult
214 |     public func close(drainBudgetNanoseconds: UInt64 = 2_000_000_000) async -> CloseReport {
215 |         lock.lock()
    |              `- warning: instance method 'lock' is unavailable from asynchronous contexts; Use async-safe scoped locking instead; this is an error in the Swift 6 language mode; this is an error in the Swift 6 language mode
216 |         if let report = latchedReport { lock.unlock(); return report }
217 |         lock.unlock()

/tmp/packet-proof-2hdhyswn/tree/Sources/GorAVPlaybackCore/DecodedFrameLeaseBridge.swift:216:46: warning: instance method 'unlock' is unavailable from asynchronous contexts; Use async-safe scoped locking instead; this is an error in the Swift 6 language mode; this is an error in the Swift 6 language mode
214 |     public func close(drainBudgetNanoseconds: UInt64 = 2_000_000_000) async -> CloseReport {
215 |         lock.lock()
216 |         if let report = latchedReport { lock.unlock(); return report }
    |                                              `- warning: instance method 'unlock' is unavailable from asynchronous contexts; Use async-safe scoped locking instead; this is an error in the Swift 6 language mode; this is an error in the Swift 6 language mode
217 |         lock.unlock()
218 | 

/tmp/packet-proof-2hdhyswn/tree/Sources/GorAVPlaybackCore/DecodedFrameLeaseBridge.swift:217:14: warning: instance method 'unlock' is unavailable from asynchronous contexts; Use async-safe scoped locking instead; this is an error in the Swift 6 language mode; this is an error in the Swift 6 language mode
215 |         lock.lock()
216 |         if let report = latchedReport { lock.unlock(); return report }
217 |         lock.unlock()
    |              `- warning: instance method 'unlock' is unavailable from asynchronous contexts; Use async-safe scoped locking instead; this is an error in the Swift 6 language mode; this is an error in the Swift 6 language mode
218 | 
219 |         store.close()

/tmp/packet-proof-2hdhyswn/tree/Sources/GorAVPlaybackCore/DecodedFrameLeaseBridge.swift:223:18: warning: instance method 'lock' is unavailable from asynchronous contexts; Use async-safe scoped locking instead; this is an error in the Swift 6 language mode; this is an error in the Swift 6 language mode
221 |         let deadline = DispatchTime.now().uptimeNanoseconds &+ drainBudgetNanoseconds
222 |         while true {
223 |             lock.lock()
    |                  `- warning: instance method 'lock' is unavailable from asynchronous contexts; Use async-safe scoped locking instead; this is an error in the Swift 6 language mode; this is an error in the Swift 6 language mode
224 |             let inFlight = inFlightDecoderReleases
225 |             lock.unlock()

/tmp/packet-proof-2hdhyswn/tree/Sources/GorAVPlaybackCore/DecodedFrameLeaseBridge.swift:225:18: warning: instance method 'unlock' is unavailable from asynchronous contexts; Use async-safe scoped locking instead; this is an error in the Swift 6 language mode; this is an error in the Swift 6 language mode
223 |             lock.lock()
224 |             let inFlight = inFlightDecoderReleases
225 |             lock.unlock()
    |                  `- warning: instance method 'unlock' is unavailable from asynchronous contexts; Use async-safe scoped locking instead; this is an error in the Swift 6 language mode; this is an error in the Swift 6 language mode
226 |             if inFlight == 0 || DispatchTime.now().uptimeNanoseconds >= deadline { break }
227 |             try? await Task.sleep(nanoseconds: 1_000_000)

/tmp/packet-proof-2hdhyswn/tree/Sources/GorAVPlaybackCore/DecodedFrameLeaseBridge.swift:230:14: warning: instance method 'lock' is unavailable from asynchronous contexts; Use async-safe scoped locking instead; this is an error in the Swift 6 language mode; this is an error in the Swift 6 language mode
228 |         }
229 | 
230 |         lock.lock()
    |              `- warning: instance method 'lock' is unavailable from asynchronous contexts; Use async-safe scoped locking instead; this is an error in the Swift 6 language mode; this is an error in the Swift 6 language mode
231 |         var report = CloseReport()
232 |         report.retainedTotal = retainedTotal

/tmp/packet-proof-2hdhyswn/tree/Sources/GorAVPlaybackCore/DecodedFrameLeaseBridge.swift:238:14: warning: instance method 'unlock' is unavailable from asynchronous contexts; Use async-safe scoped locking instead; this is an error in the Swift 6 language mode; this is an error in the Swift 6 language mode
236 |         report.undrainedDecoderReleases = inFlightDecoderReleases
237 |         latchedReport = report
238 |         lock.unlock()
    |              `- warning: instance method 'unlock' is unavailable from asynchronous contexts; Use async-safe scoped locking instead; this is an error in the Swift 6 language mode; this is an error in the Swift 6 language mode
239 |         return report
240 |     }

/tmp/packet-proof-2hdhyswn/tree/Sources/GorAVPlaybackCore/DecodedFrameLeaseBridge.swift:251:23: warning: instance method 'lock' is unavailable from asynchronous contexts; Use async-safe scoped locking instead; this is an error in the Swift 6 language mode; this is an error in the Swift 6 language mode
249 |         Task {
250 |             await decoder.releaseFrame(handle: handle, session: session)
251 |             self.lock.lock()
    |                       `- warning: instance method 'lock' is unavailable from asynchronous contexts; Use async-safe scoped locking instead; this is an error in the Swift 6 language mode; this is an error in the Swift 6 language mode
252 |             self.inFlightDecoderReleases -= 1
253 |             self.lock.unlock()

/tmp/packet-proof-2hdhyswn/tree/Sources/GorAVPlaybackCore/DecodedFrameLeaseBridge.swift:253:23: warning: instance method 'unlock' is unavailable from asynchronous contexts; Use async-safe scoped locking instead; this is an error in the Swift 6 language mode; this is an error in the Swift 6 language mode
251 |             self.lock.lock()
252 |             self.inFlightDecoderReleases -= 1
253 |             self.lock.unlock()
    |                       `- warning: instance method 'unlock' is unavailable from asynchronous contexts; Use async-safe scoped locking instead; this is an error in the Swift 6 language mode; this is an error in the Swift 6 language mode
254 |         }
255 |     }

/tmp/packet-proof-2hdhyswn/tree/Sources/GorAVPlaybackCore/CoreSeekDriver.swift:80:103: warning: code after 'return' will never be executed
 78 |         catch SeekRefusal.stale { return .admissionRefused(reason: .stale) }
 79 |         catch SeekRefusal.closed { return .admissionRefused(reason: .closed) }
 80 |         catch SeekRefusal.legacyRejected(let r) { return .admissionRefused(reason: .legacyRejected) ; _ = r }
    |                                                                                                       `- warning: code after 'return' will never be executed
 81 |         catch SeekRefusal.unsupported(let m) { return .admissionRefused(reason: .unsupported(m)) }
 82 |         catch { return .admissionRefused(reason: .unsupported("\(error)")) }
[50/72] Compiling GorAVPlaybackCore DecodeHeartbeat.swift
/tmp/packet-proof-2hdhyswn/tree/Sources/GorAVPlaybackCore/CoreSeekDriver.swift:84:14: warning: instance method 'lock' is unavailable from asynchronous contexts; Use async-safe scoped locking instead; this is an error in the Swift 6 language mode; this is an error in the Swift 6 language mode
 82 |         catch { return .admissionRefused(reason: .unsupported("\(error)")) }
 83 |         let adopted = txn.reservedRevision   // PINNED HANDSHAKE: adopt, never reserve separately
 84 |         lock.lock(); active = txn; lock.unlock()
    |              `- warning: instance method 'lock' is unavailable from asynchronous contexts; Use async-safe scoped locking instead; this is an error in the Swift 6 language mode; this is an error in the Swift 6 language mode
 85 |         defer { lock.lock(); active = nil; lock.unlock() }
 86 |         do { try txn.execute() }

/tmp/packet-proof-2hdhyswn/tree/Sources/GorAVPlaybackCore/CoreSeekDriver.swift:84:41: warning: instance method 'unlock' is unavailable from asynchronous contexts; Use async-safe scoped locking instead; this is an error in the Swift 6 language mode; this is an error in the Swift 6 language mode
 82 |         catch { return .admissionRefused(reason: .unsupported("\(error)")) }
 83 |         let adopted = txn.reservedRevision   // PINNED HANDSHAKE: adopt, never reserve separately
 84 |         lock.lock(); active = txn; lock.unlock()
    |                                         `- warning: instance method 'unlock' is unavailable from asynchronous contexts; Use async-safe scoped locking instead; this is an error in the Swift 6 language mode; this is an error in the Swift 6 language mode
 85 |         defer { lock.lock(); active = nil; lock.unlock() }
 86 |         do { try txn.execute() }

/tmp/packet-proof-2hdhyswn/tree/Sources/GorAVPlaybackCore/CoreSeekDriver.swift:85:22: warning: instance method 'lock' is unavailable from asynchronous contexts; Use async-safe scoped locking instead; this is an error in the Swift 6 language mode; this is an error in the Swift 6 language mode
 83 |         let adopted = txn.reservedRevision   // PINNED HANDSHAKE: adopt, never reserve separately
 84 |         lock.lock(); active = txn; lock.unlock()
 85 |         defer { lock.lock(); active = nil; lock.unlock() }
    |                      `- warning: instance method 'lock' is unavailable from asynchronous contexts; Use async-safe scoped locking instead; this is an error in the Swift 6 language mode; this is an error in the Swift 6 language mode
 86 |         do { try txn.execute() }
 87 |         catch {

/tmp/packet-proof-2hdhyswn/tree/Sources/GorAVPlaybackCore/CoreSeekDriver.swift:85:49: warning: instance method 'unlock' is unavailable from asynchronous contexts; Use async-safe scoped locking instead; this is an error in the Swift 6 language mode; this is an error in the Swift 6 language mode
 83 |         let adopted = txn.reservedRevision   // PINNED HANDSHAKE: adopt, never reserve separately
 84 |         lock.lock(); active = txn; lock.unlock()
 85 |         defer { lock.lock(); active = nil; lock.unlock() }
    |                                                 `- warning: instance method 'unlock' is unavailable from asynchronous contexts; Use async-safe scoped locking instead; this is an error in the Swift 6 language mode; this is an error in the Swift 6 language mode
 86 |         do { try txn.execute() }
 87 |         catch {

/tmp/packet-proof-2hdhyswn/tree/Sources/GorAVPlaybackCore/DecodedFrameLeaseBridge.swift:215:14: warning: instance method 'lock' is unavailable from asynchronous contexts; Use async-safe scoped locking instead; this is an error in the Swift 6 language mode; this is an error in the Swift 6 language mode
213 |     @discardableResult
214 |     public func close(drainBudgetNanoseconds: UInt64 = 2_000_000_000) async -> CloseReport {
215 |         lock.lock()
    |              `- warning: instance method 'lock' is unavailable from asynchronous contexts; Use async-safe scoped locking instead; this is an error in the Swift 6 language mode; this is an error in the Swift 6 language mode
216 |         if let report = latchedReport { lock.unlock(); return report }
217 |         lock.unlock()

/tmp/packet-proof-2hdhyswn/tree/Sources/GorAVPlaybackCore/DecodedFrameLeaseBridge.swift:216:46: warning: instance method 'unlock' is unavailable from asynchronous contexts; Use async-safe scoped locking instead; this is an error in the Swift 6 language mode; this is an error in the Swift 6 language mode
214 |     public func close(drainBudgetNanoseconds: UInt64 = 2_000_000_000) async -> CloseReport {
215 |         lock.lock()
216 |         if let report = latchedReport { lock.unlock(); return report }
    |                                              `- warning: instance method 'unlock' is unavailable from asynchronous contexts; Use async-safe scoped locking instead; this is an error in the Swift 6 language mode; this is an error in the Swift 6 language mode
217 |         lock.unlock()
218 | 

/tmp/packet-proof-2hdhyswn/tree/Sources/GorAVPlaybackCore/DecodedFrameLeaseBridge.swift:217:14: warning: instance method 'unlock' is unavailable from asynchronous contexts; Use async-safe scoped locking instead; this is an error in the Swift 6 language mode; this is an error in the Swift 6 language mode
215 |         lock.lock()
216 |         if let report = latchedReport { lock.unlock(); return report }
217 |         lock.unlock()
    |              `- warning: instance method 'unlock' is unavailable from asynchronous contexts; Use async-safe scoped locking instead; this is an error in the Swift 6 language mode; this is an error in the Swift 6 language mode
218 | 
219 |         store.close()

/tmp/packet-proof-2hdhyswn/tree/Sources/GorAVPlaybackCore/DecodedFrameLeaseBridge.swift:223:18: warning: instance method 'lock' is unavailable from asynchronous contexts; Use async-safe scoped locking instead; this is an error in the Swift 6 language mode; this is an error in the Swift 6 language mode
221 |         let deadline = DispatchTime.now().uptimeNanoseconds &+ drainBudgetNanoseconds
222 |         while true {
223 |             lock.lock()
    |                  `- warning: instance method 'lock' is unavailable from asynchronous contexts; Use async-safe scoped locking instead; this is an error in the Swift 6 language mode; this is an error in the Swift 6 language mode
224 |             let inFlight = inFlightDecoderReleases
225 |             lock.unlock()

/tmp/packet-proof-2hdhyswn/tree/Sources/GorAVPlaybackCore/DecodedFrameLeaseBridge.swift:225:18: warning: instance method 'unlock' is unavailable from asynchronous contexts; Use async-safe scoped locking instead; this is an error in the Swift 6 language mode; this is an error in the Swift 6 language mode
223 |             lock.lock()
224 |             let inFlight = inFlightDecoderReleases
225 |             lock.unlock()
    |                  `- warning: instance method 'unlock' is unavailable from asynchronous contexts; Use async-safe scoped locking instead; this is an error in the Swift 6 language mode; this is an error in the Swift 6 language mode
226 |             if inFlight == 0 || DispatchTime.now().uptimeNanoseconds >= deadline { break }
227 |             try? await Task.sleep(nanoseconds: 1_000_000)

/tmp/packet-proof-2hdhyswn/tree/Sources/GorAVPlaybackCore/DecodedFrameLeaseBridge.swift:230:14: warning: instance method 'lock' is unavailable from asynchronous contexts; Use async-safe scoped locking instead; this is an error in the Swift 6 language mode; this is an error in the Swift 6 language mode
228 |         }
229 | 
230 |         lock.lock()
    |              `- warning: instance method 'lock' is unavailable from asynchronous contexts; Use async-safe scoped locking instead; this is an error in the Swift 6 language mode; this is an error in the Swift 6 language mode
231 |         var report = CloseReport()
232 |         report.retainedTotal = retainedTotal

/tmp/packet-proof-2hdhyswn/tree/Sources/GorAVPlaybackCore/DecodedFrameLeaseBridge.swift:238:14: warning: instance method 'unlock' is unavailable from asynchronous contexts; Use async-safe scoped locking instead; this is an error in the Swift 6 language mode; this is an error in the Swift 6 language mode
236 |         report.undrainedDecoderReleases = inFlightDecoderReleases
237 |         latchedReport = report
238 |         lock.unlock()
    |              `- warning: instance method 'unlock' is unavailable from asynchronous contexts; Use async-safe scoped locking instead; this is an error in the Swift 6 language mode; this is an error in the Swift 6 language mode
239 |         return report
240 |     }

/tmp/packet-proof-2hdhyswn/tree/Sources/GorAVPlaybackCore/DecodedFrameLeaseBridge.swift:251:23: warning: instance method 'lock' is unavailable from asynchronous contexts; Use async-safe scoped locking instead; this is an error in the Swift 6 language mode; this is an error in the Swift 6 language mode
249 |         Task {
250 |             await decoder.releaseFrame(handle: handle, session: session)
251 |             self.lock.lock()
    |                       `- warning: instance method 'lock' is unavailable from asynchronous contexts; Use async-safe scoped locking instead; this is an error in the Swift 6 language mode; this is an error in the Swift 6 language mode
252 |             self.inFlightDecoderReleases -= 1
253 |             self.lock.unlock()

/tmp/packet-proof-2hdhyswn/tree/Sources/GorAVPlaybackCore/DecodedFrameLeaseBridge.swift:253:23: warning: instance method 'unlock' is unavailable from asynchronous contexts; Use async-safe scoped locking instead; this is an error in the Swift 6 language mode; this is an error in the Swift 6 language mode
251 |             self.lock.lock()
252 |             self.inFlightDecoderReleases -= 1
253 |             self.lock.unlock()
    |                       `- warning: instance method 'unlock' is unavailable from asynchronous contexts; Use async-safe scoped locking instead; this is an error in the Swift 6 language mode; this is an error in the Swift 6 language mode
254 |         }
255 |     }

/tmp/packet-proof-2hdhyswn/tree/Sources/GorAVPlaybackCore/CoreSeekDriver.swift:80:103: warning: code after 'return' will never be executed
 78 |         catch SeekRefusal.stale { return .admissionRefused(reason: .stale) }
 79 |         catch SeekRefusal.closed { return .admissionRefused(reason: .closed) }
 80 |         catch SeekRefusal.legacyRejected(let r) { return .admissionRefused(reason: .legacyRejected) ; _ = r }
    |                                                                                                       `- warning: code after 'return' will never be executed
 81 |         catch SeekRefusal.unsupported(let m) { return .admissionRefused(reason: .unsupported(m)) }
 82 |         catch { return .admissionRefused(reason: .unsupported("\(error)")) }
[51/72] Compiling GorAVPlaybackCore DecodedFrameLeaseBridge.swift
/tmp/packet-proof-2hdhyswn/tree/Sources/GorAVPlaybackCore/CoreSeekDriver.swift:84:14: warning: instance method 'lock' is unavailable from asynchronous contexts; Use async-safe scoped locking instead; this is an error in the Swift 6 language mode; this is an error in the Swift 6 language mode
 82 |         catch { return .admissionRefused(reason: .unsupported("\(error)")) }
 83 |         let adopted = txn.reservedRevision   // PINNED HANDSHAKE: adopt, never reserve separately
 84 |         lock.lock(); active = txn; lock.unlock()
    |              `- warning: instance method 'lock' is unavailable from asynchronous contexts; Use async-safe scoped locking instead; this is an error in the Swift 6 language mode; this is an error in the Swift 6 language mode
 85 |         defer { lock.lock(); active = nil; lock.unlock() }
 86 |         do { try txn.execute() }

/tmp/packet-proof-2hdhyswn/tree/Sources/GorAVPlaybackCore/CoreSeekDriver.swift:84:41: warning: instance method 'unlock' is unavailable from asynchronous contexts; Use async-safe scoped locking instead; this is an error in the Swift 6 language mode; this is an error in the Swift 6 language mode
 82 |         catch { return .admissionRefused(reason: .unsupported("\(error)")) }
 83 |         let adopted = txn.reservedRevision   // PINNED HANDSHAKE: adopt, never reserve separately
 84 |         lock.lock(); active = txn; lock.unlock()
    |                                         `- warning: instance method 'unlock' is unavailable from asynchronous contexts; Use async-safe scoped locking instead; this is an error in the Swift 6 language mode; this is an error in the Swift 6 language mode
 85 |         defer { lock.lock(); active = nil; lock.unlock() }
 86 |         do { try txn.execute() }

/tmp/packet-proof-2hdhyswn/tree/Sources/GorAVPlaybackCore/CoreSeekDriver.swift:85:22: warning: instance method 'lock' is unavailable from asynchronous contexts; Use async-safe scoped locking instead; this is an error in the Swift 6 language mode; this is an error in the Swift 6 language mode
 83 |         let adopted = txn.reservedRevision   // PINNED HANDSHAKE: adopt, never reserve separately
 84 |         lock.lock(); active = txn; lock.unlock()
 85 |         defer { lock.lock(); active = nil; lock.unlock() }
    |                      `- warning: instance method 'lock' is unavailable from asynchronous contexts; Use async-safe scoped locking instead; this is an error in the Swift 6 language mode; this is an error in the Swift 6 language mode
 86 |         do { try txn.execute() }
 87 |         catch {

/tmp/packet-proof-2hdhyswn/tree/Sources/GorAVPlaybackCore/CoreSeekDriver.swift:85:49: warning: instance method 'unlock' is unavailable from asynchronous contexts; Use async-safe scoped locking instead; this is an error in the Swift 6 language mode; this is an error in the Swift 6 language mode
 83 |         let adopted = txn.reservedRevision   // PINNED HANDSHAKE: adopt, never reserve separately
 84 |         lock.lock(); active = txn; lock.unlock()
 85 |         defer { lock.lock(); active = nil; lock.unlock() }
    |                                                 `- warning: instance method 'unlock' is unavailable from asynchronous contexts; Use async-safe scoped locking instead; this is an error in the Swift 6 language mode; this is an error in the Swift 6 language mode
 86 |         do { try txn.execute() }
 87 |         catch {

/tmp/packet-proof-2hdhyswn/tree/Sources/GorAVPlaybackCore/DecodedFrameLeaseBridge.swift:215:14: warning: instance method 'lock' is unavailable from asynchronous contexts; Use async-safe scoped locking instead; this is an error in the Swift 6 language mode; this is an error in the Swift 6 language mode
213 |     @discardableResult
214 |     public func close(drainBudgetNanoseconds: UInt64 = 2_000_000_000) async -> CloseReport {
215 |         lock.lock()
    |              `- warning: instance method 'lock' is unavailable from asynchronous contexts; Use async-safe scoped locking instead; this is an error in the Swift 6 language mode; this is an error in the Swift 6 language mode
216 |         if let report = latchedReport { lock.unlock(); return report }
217 |         lock.unlock()

/tmp/packet-proof-2hdhyswn/tree/Sources/GorAVPlaybackCore/DecodedFrameLeaseBridge.swift:216:46: warning: instance method 'unlock' is unavailable from asynchronous contexts; Use async-safe scoped locking instead; this is an error in the Swift 6 language mode; this is an error in the Swift 6 language mode
214 |     public func close(drainBudgetNanoseconds: UInt64 = 2_000_000_000) async -> CloseReport {
215 |         lock.lock()
216 |         if let report = latchedReport { lock.unlock(); return report }
    |                                              `- warning: instance method 'unlock' is unavailable from asynchronous contexts; Use async-safe scoped locking instead; this is an error in the Swift 6 language mode; this is an error in the Swift 6 language mode
217 |         lock.unlock()
218 | 

/tmp/packet-proof-2hdhyswn/tree/Sources/GorAVPlaybackCore/DecodedFrameLeaseBridge.swift:217:14: warning: instance method 'unlock' is unavailable from asynchronous contexts; Use async-safe scoped locking instead; this is an error in the Swift 6 language mode; this is an error in the Swift 6 language mode
215 |         lock.lock()
216 |         if let report = latchedReport { lock.unlock(); return report }
217 |         lock.unlock()
    |              `- warning: instance method 'unlock' is unavailable from asynchronous contexts; Use async-safe scoped locking instead; this is an error in the Swift 6 language mode; this is an error in the Swift 6 language mode
218 | 
219 |         store.close()

/tmp/packet-proof-2hdhyswn/tree/Sources/GorAVPlaybackCore/DecodedFrameLeaseBridge.swift:223:18: warning: instance method 'lock' is unavailable from asynchronous contexts; Use async-safe scoped locking instead; this is an error in the Swift 6 language mode; this is an error in the Swift 6 language mode
221 |         let deadline = DispatchTime.now().uptimeNanoseconds &+ drainBudgetNanoseconds
222 |         while true {
223 |             lock.lock()
    |                  `- warning: instance method 'lock' is unavailable from asynchronous contexts; Use async-safe scoped locking instead; this is an error in the Swift 6 language mode; this is an error in the Swift 6 language mode
224 |             let inFlight = inFlightDecoderReleases
225 |             lock.unlock()

/tmp/packet-proof-2hdhyswn/tree/Sources/GorAVPlaybackCore/DecodedFrameLeaseBridge.swift:225:18: warning: instance method 'unlock' is unavailable from asynchronous contexts; Use async-safe scoped locking instead; this is an error in the Swift 6 language mode; this is an error in the Swift 6 language mode
223 |             lock.lock()
224 |             let inFlight = inFlightDecoderReleases
225 |             lock.unlock()
    |                  `- warning: instance method 'unlock' is unavailable from asynchronous contexts; Use async-safe scoped locking instead; this is an error in the Swift 6 language mode; this is an error in the Swift 6 language mode
226 |             if inFlight == 0 || DispatchTime.now().uptimeNanoseconds >= deadline { break }
227 |             try? await Task.sleep(nanoseconds: 1_000_000)

/tmp/packet-proof-2hdhyswn/tree/Sources/GorAVPlaybackCore/DecodedFrameLeaseBridge.swift:230:14: warning: instance method 'lock' is unavailable from asynchronous contexts; Use async-safe scoped locking instead; this is an error in the Swift 6 language mode; this is an error in the Swift 6 language mode
228 |         }
229 | 
230 |         lock.lock()
    |              `- warning: instance method 'lock' is unavailable from asynchronous contexts; Use async-safe scoped locking instead; this is an error in the Swift 6 language mode; this is an error in the Swift 6 language mode
231 |         var report = CloseReport()
232 |         report.retainedTotal = retainedTotal

/tmp/packet-proof-2hdhyswn/tree/Sources/GorAVPlaybackCore/DecodedFrameLeaseBridge.swift:238:14: warning: instance method 'unlock' is unavailable from asynchronous contexts; Use async-safe scoped locking instead; this is an error in the Swift 6 language mode; this is an error in the Swift 6 language mode
236 |         report.undrainedDecoderReleases = inFlightDecoderReleases
237 |         latchedReport = report
238 |         lock.unlock()
    |              `- warning: instance method 'unlock' is unavailable from asynchronous contexts; Use async-safe scoped locking instead; this is an error in the Swift 6 language mode; this is an error in the Swift 6 language mode
239 |         return report
240 |     }

/tmp/packet-proof-2hdhyswn/tree/Sources/GorAVPlaybackCore/DecodedFrameLeaseBridge.swift:251:23: warning: instance method 'lock' is unavailable from asynchronous contexts; Use async-safe scoped locking instead; this is an error in the Swift 6 language mode; this is an error in the Swift 6 language mode
249 |         Task {
250 |             await decoder.releaseFrame(handle: handle, session: session)
251 |             self.lock.lock()
    |                       `- warning: instance method 'lock' is unavailable from asynchronous contexts; Use async-safe scoped locking instead; this is an error in the Swift 6 language mode; this is an error in the Swift 6 language mode
252 |             self.inFlightDecoderReleases -= 1
253 |             self.lock.unlock()

/tmp/packet-proof-2hdhyswn/tree/Sources/GorAVPlaybackCore/DecodedFrameLeaseBridge.swift:253:23: warning: instance method 'unlock' is unavailable from asynchronous contexts; Use async-safe scoped locking instead; this is an error in the Swift 6 language mode; this is an error in the Swift 6 language mode
251 |             self.lock.lock()
252 |             self.inFlightDecoderReleases -= 1
253 |             self.lock.unlock()
    |                       `- warning: instance method 'unlock' is unavailable from asynchronous contexts; Use async-safe scoped locking instead; this is an error in the Swift 6 language mode; this is an error in the Swift 6 language mode
254 |         }
255 |     }

/tmp/packet-proof-2hdhyswn/tree/Sources/GorAVPlaybackCore/CoreSeekDriver.swift:80:103: warning: code after 'return' will never be executed
 78 |         catch SeekRefusal.stale { return .admissionRefused(reason: .stale) }
 79 |         catch SeekRefusal.closed { return .admissionRefused(reason: .closed) }
 80 |         catch SeekRefusal.legacyRejected(let r) { return .admissionRefused(reason: .legacyRejected) ; _ = r }
    |                                                                                                       `- warning: code after 'return' will never be executed
 81 |         catch SeekRefusal.unsupported(let m) { return .admissionRefused(reason: .unsupported(m)) }
 82 |         catch { return .admissionRefused(reason: .unsupported("\(error)")) }
[52/72] Compiling GorAVPlaybackCore DecodedFrameTap.swift
/tmp/packet-proof-2hdhyswn/tree/Sources/GorAVPlaybackCore/CoreSeekDriver.swift:84:14: warning: instance method 'lock' is unavailable from asynchronous contexts; Use async-safe scoped locking instead; this is an error in the Swift 6 language mode; this is an error in the Swift 6 language mode
 82 |         catch { return .admissionRefused(reason: .unsupported("\(error)")) }
 83 |         let adopted = txn.reservedRevision   // PINNED HANDSHAKE: adopt, never reserve separately
 84 |         lock.lock(); active = txn; lock.unlock()
    |              `- warning: instance method 'lock' is unavailable from asynchronous contexts; Use async-safe scoped locking instead; this is an error in the Swift 6 language mode; this is an error in the Swift 6 language mode
 85 |         defer { lock.lock(); active = nil; lock.unlock() }
 86 |         do { try txn.execute() }

/tmp/packet-proof-2hdhyswn/tree/Sources/GorAVPlaybackCore/CoreSeekDriver.swift:84:41: warning: instance method 'unlock' is unavailable from asynchronous contexts; Use async-safe scoped locking instead; this is an error in the Swift 6 language mode; this is an error in the Swift 6 language mode
 82 |         catch { return .admissionRefused(reason: .unsupported("\(error)")) }
 83 |         let adopted = txn.reservedRevision   // PINNED HANDSHAKE: adopt, never reserve separately
 84 |         lock.lock(); active = txn; lock.unlock()
    |                                         `- warning: instance method 'unlock' is unavailable from asynchronous contexts; Use async-safe scoped locking instead; this is an error in the Swift 6 language mode; this is an error in the Swift 6 language mode
 85 |         defer { lock.lock(); active = nil; lock.unlock() }
 86 |         do { try txn.execute() }

/tmp/packet-proof-2hdhyswn/tree/Sources/GorAVPlaybackCore/CoreSeekDriver.swift:85:22: warning: instance method 'lock' is unavailable from asynchronous contexts; Use async-safe scoped locking instead; this is an error in the Swift 6 language mode; this is an error in the Swift 6 language mode
 83 |         let adopted = txn.reservedRevision   // PINNED HANDSHAKE: adopt, never reserve separately
 84 |         lock.lock(); active = txn; lock.unlock()
 85 |         defer { lock.lock(); active = nil; lock.unlock() }
    |                      `- warning: instance method 'lock' is unavailable from asynchronous contexts; Use async-safe scoped locking instead; this is an error in the Swift 6 language mode; this is an error in the Swift 6 language mode
 86 |         do { try txn.execute() }
 87 |         catch {

/tmp/packet-proof-2hdhyswn/tree/Sources/GorAVPlaybackCore/CoreSeekDriver.swift:85:49: warning: instance method 'unlock' is unavailable from asynchronous contexts; Use async-safe scoped locking instead; this is an error in the Swift 6 language mode; this is an error in the Swift 6 language mode
 83 |         let adopted = txn.reservedRevision   // PINNED HANDSHAKE: adopt, never reserve separately
 84 |         lock.lock(); active = txn; lock.unlock()
 85 |         defer { lock.lock(); active = nil; lock.unlock() }
    |                                                 `- warning: instance method 'unlock' is unavailable from asynchronous contexts; Use async-safe scoped locking instead; this is an error in the Swift 6 language mode; this is an error in the Swift 6 language mode
 86 |         do { try txn.execute() }
 87 |         catch {

/tmp/packet-proof-2hdhyswn/tree/Sources/GorAVPlaybackCore/DecodedFrameLeaseBridge.swift:215:14: warning: instance method 'lock' is unavailable from asynchronous contexts; Use async-safe scoped locking instead; this is an error in the Swift 6 language mode; this is an error in the Swift 6 language mode
213 |     @discardableResult
214 |     public func close(drainBudgetNanoseconds: UInt64 = 2_000_000_000) async -> CloseReport {
215 |         lock.lock()
    |              `- warning: instance method 'lock' is unavailable from asynchronous contexts; Use async-safe scoped locking instead; this is an error in the Swift 6 language mode; this is an error in the Swift 6 language mode
216 |         if let report = latchedReport { lock.unlock(); return report }
217 |         lock.unlock()

/tmp/packet-proof-2hdhyswn/tree/Sources/GorAVPlaybackCore/DecodedFrameLeaseBridge.swift:216:46: warning: instance method 'unlock' is unavailable from asynchronous contexts; Use async-safe scoped locking instead; this is an error in the Swift 6 language mode; this is an error in the Swift 6 language mode
214 |     public func close(drainBudgetNanoseconds: UInt64 = 2_000_000_000) async -> CloseReport {
215 |         lock.lock()
216 |         if let report = latchedReport { lock.unlock(); return report }
    |                                              `- warning: instance method 'unlock' is unavailable from asynchronous contexts; Use async-safe scoped locking instead; this is an error in the Swift 6 language mode; this is an error in the Swift 6 language mode
217 |         lock.unlock()
218 | 

/tmp/packet-proof-2hdhyswn/tree/Sources/GorAVPlaybackCore/DecodedFrameLeaseBridge.swift:217:14: warning: instance method 'unlock' is unavailable from asynchronous contexts; Use async-safe scoped locking instead; this is an error in the Swift 6 language mode; this is an error in the Swift 6 language mode
215 |         lock.lock()
216 |         if let report = latchedReport { lock.unlock(); return report }
217 |         lock.unlock()
    |              `- warning: instance method 'unlock' is unavailable from asynchronous contexts; Use async-safe scoped locking instead; this is an error in the Swift 6 language mode; this is an error in the Swift 6 language mode
218 | 
219 |         store.close()

/tmp/packet-proof-2hdhyswn/tree/Sources/GorAVPlaybackCore/DecodedFrameLeaseBridge.swift:223:18: warning: instance method 'lock' is unavailable from asynchronous contexts; Use async-safe scoped locking instead; this is an error in the Swift 6 language mode; this is an error in the Swift 6 language mode
221 |         let deadline = DispatchTime.now().uptimeNanoseconds &+ drainBudgetNanoseconds
222 |         while true {
223 |             lock.lock()
    |                  `- warning: instance method 'lock' is unavailable from asynchronous contexts; Use async-safe scoped locking instead; this is an error in the Swift 6 language mode; this is an error in the Swift 6 language mode
224 |             let inFlight = inFlightDecoderReleases
225 |             lock.unlock()

/tmp/packet-proof-2hdhyswn/tree/Sources/GorAVPlaybackCore/DecodedFrameLeaseBridge.swift:225:18: warning: instance method 'unlock' is unavailable from asynchronous contexts; Use async-safe scoped locking instead; this is an error in the Swift 6 language mode; this is an error in the Swift 6 language mode
223 |             lock.lock()
224 |             let inFlight = inFlightDecoderReleases
225 |             lock.unlock()
    |                  `- warning: instance method 'unlock' is unavailable from asynchronous contexts; Use async-safe scoped locking instead; this is an error in the Swift 6 language mode; this is an error in the Swift 6 language mode
226 |             if inFlight == 0 || DispatchTime.now().uptimeNanoseconds >= deadline { break }
227 |             try? await Task.sleep(nanoseconds: 1_000_000)

/tmp/packet-proof-2hdhyswn/tree/Sources/GorAVPlaybackCore/DecodedFrameLeaseBridge.swift:230:14: warning: instance method 'lock' is unavailable from asynchronous contexts; Use async-safe scoped locking instead; this is an error in the Swift 6 language mode; this is an error in the Swift 6 language mode
228 |         }
229 | 
230 |         lock.lock()
    |              `- warning: instance method 'lock' is unavailable from asynchronous contexts; Use async-safe scoped locking instead; this is an error in the Swift 6 language mode; this is an error in the Swift 6 language mode
231 |         var report = CloseReport()
232 |         report.retainedTotal = retainedTotal

/tmp/packet-proof-2hdhyswn/tree/Sources/GorAVPlaybackCore/DecodedFrameLeaseBridge.swift:238:14: warning: instance method 'unlock' is unavailable from asynchronous contexts; Use async-safe scoped locking instead; this is an error in the Swift 6 language mode; this is an error in the Swift 6 language mode
236 |         report.undrainedDecoderReleases = inFlightDecoderReleases
237 |         latchedReport = report
238 |         lock.unlock()
    |              `- warning: instance method 'unlock' is unavailable from asynchronous contexts; Use async-safe scoped locking instead; this is an error in the Swift 6 language mode; this is an error in the Swift 6 language mode
239 |         return report
240 |     }

/tmp/packet-proof-2hdhyswn/tree/Sources/GorAVPlaybackCore/DecodedFrameLeaseBridge.swift:251:23: warning: instance method 'lock' is unavailable from asynchronous contexts; Use async-safe scoped locking instead; this is an error in the Swift 6 language mode; this is an error in the Swift 6 language mode
249 |         Task {
250 |             await decoder.releaseFrame(handle: handle, session: session)
251 |             self.lock.lock()
    |                       `- warning: instance method 'lock' is unavailable from asynchronous contexts; Use async-safe scoped locking instead; this is an error in the Swift 6 language mode; this is an error in the Swift 6 language mode
252 |             self.inFlightDecoderReleases -= 1
253 |             self.lock.unlock()

/tmp/packet-proof-2hdhyswn/tree/Sources/GorAVPlaybackCore/DecodedFrameLeaseBridge.swift:253:23: warning: instance method 'unlock' is unavailable from asynchronous contexts; Use async-safe scoped locking instead; this is an error in the Swift 6 language mode; this is an error in the Swift 6 language mode
251 |             self.lock.lock()
252 |             self.inFlightDecoderReleases -= 1
253 |             self.lock.unlock()
    |                       `- warning: instance method 'unlock' is unavailable from asynchronous contexts; Use async-safe scoped locking instead; this is an error in the Swift 6 language mode; this is an error in the Swift 6 language mode
254 |         }
255 |     }

/tmp/packet-proof-2hdhyswn/tree/Sources/GorAVPlaybackCore/CoreSeekDriver.swift:80:103: warning: code after 'return' will never be executed
 78 |         catch SeekRefusal.stale { return .admissionRefused(reason: .stale) }
 79 |         catch SeekRefusal.closed { return .admissionRefused(reason: .closed) }
 80 |         catch SeekRefusal.legacyRejected(let r) { return .admissionRefused(reason: .legacyRejected) ; _ = r }
    |                                                                                                       `- warning: code after 'return' will never be executed
 81 |         catch SeekRefusal.unsupported(let m) { return .admissionRefused(reason: .unsupported(m)) }
 82 |         catch { return .admissionRefused(reason: .unsupported("\(error)")) }
[53/72] Compiling GorAVPlaybackCore DecoderInventory.swift
/tmp/packet-proof-2hdhyswn/tree/Sources/GorAVPlaybackCore/CoreSeekDriver.swift:84:14: warning: instance method 'lock' is unavailable from asynchronous contexts; Use async-safe scoped locking instead; this is an error in the Swift 6 language mode; this is an error in the Swift 6 language mode
 82 |         catch { return .admissionRefused(reason: .unsupported("\(error)")) }
 83 |         let adopted = txn.reservedRevision   // PINNED HANDSHAKE: adopt, never reserve separately
 84 |         lock.lock(); active = txn; lock.unlock()
    |              `- warning: instance method 'lock' is unavailable from asynchronous contexts; Use async-safe scoped locking instead; this is an error in the Swift 6 language mode; this is an error in the Swift 6 language mode
 85 |         defer { lock.lock(); active = nil; lock.unlock() }
 86 |         do { try txn.execute() }

/tmp/packet-proof-2hdhyswn/tree/Sources/GorAVPlaybackCore/CoreSeekDriver.swift:84:41: warning: instance method 'unlock' is unavailable from asynchronous contexts; Use async-safe scoped locking instead; this is an error in the Swift 6 language mode; this is an error in the Swift 6 language mode
 82 |         catch { return .admissionRefused(reason: .unsupported("\(error)")) }
 83 |         let adopted = txn.reservedRevision   // PINNED HANDSHAKE: adopt, never reserve separately
 84 |         lock.lock(); active = txn; lock.unlock()
    |                                         `- warning: instance method 'unlock' is unavailable from asynchronous contexts; Use async-safe scoped locking instead; this is an error in the Swift 6 language mode; this is an error in the Swift 6 language mode
 85 |         defer { lock.lock(); active = nil; lock.unlock() }
 86 |         do { try txn.execute() }

/tmp/packet-proof-2hdhyswn/tree/Sources/GorAVPlaybackCore/CoreSeekDriver.swift:85:22: warning: instance method 'lock' is unavailable from asynchronous contexts; Use async-safe scoped locking instead; this is an error in the Swift 6 language mode; this is an error in the Swift 6 language mode
 83 |         let adopted = txn.reservedRevision   // PINNED HANDSHAKE: adopt, never reserve separately
 84 |         lock.lock(); active = txn; lock.unlock()
 85 |         defer { lock.lock(); active = nil; lock.unlock() }
    |                      `- warning: instance method 'lock' is unavailable from asynchronous contexts; Use async-safe scoped locking instead; this is an error in the Swift 6 language mode; this is an error in the Swift 6 language mode
 86 |         do { try txn.execute() }
 87 |         catch {

/tmp/packet-proof-2hdhyswn/tree/Sources/GorAVPlaybackCore/CoreSeekDriver.swift:85:49: warning: instance method 'unlock' is unavailable from asynchronous contexts; Use async-safe scoped locking instead; this is an error in the Swift 6 language mode; this is an error in the Swift 6 language mode
 83 |         let adopted = txn.reservedRevision   // PINNED HANDSHAKE: adopt, never reserve separately
 84 |         lock.lock(); active = txn; lock.unlock()
 85 |         defer { lock.lock(); active = nil; lock.unlock() }
    |                                                 `- warning: instance method 'unlock' is unavailable from asynchronous contexts; Use async-safe scoped locking instead; this is an error in the Swift 6 language mode; this is an error in the Swift 6 language mode
 86 |         do { try txn.execute() }
 87 |         catch {

/tmp/packet-proof-2hdhyswn/tree/Sources/GorAVPlaybackCore/DecodedFrameLeaseBridge.swift:215:14: warning: instance method 'lock' is unavailable from asynchronous contexts; Use async-safe scoped locking instead; this is an error in the Swift 6 language mode; this is an error in the Swift 6 language mode
213 |     @discardableResult
214 |     public func close(drainBudgetNanoseconds: UInt64 = 2_000_000_000) async -> CloseReport {
215 |         lock.lock()
    |              `- warning: instance method 'lock' is unavailable from asynchronous contexts; Use async-safe scoped locking instead; this is an error in the Swift 6 language mode; this is an error in the Swift 6 language mode
216 |         if let report = latchedReport { lock.unlock(); return report }
217 |         lock.unlock()

/tmp/packet-proof-2hdhyswn/tree/Sources/GorAVPlaybackCore/DecodedFrameLeaseBridge.swift:216:46: warning: instance method 'unlock' is unavailable from asynchronous contexts; Use async-safe scoped locking instead; this is an error in the Swift 6 language mode; this is an error in the Swift 6 language mode
214 |     public func close(drainBudgetNanoseconds: UInt64 = 2_000_000_000) async -> CloseReport {
215 |         lock.lock()
216 |         if let report = latchedReport { lock.unlock(); return report }
    |                                              `- warning: instance method 'unlock' is unavailable from asynchronous contexts; Use async-safe scoped locking instead; this is an error in the Swift 6 language mode; this is an error in the Swift 6 language mode
217 |         lock.unlock()
218 | 

/tmp/packet-proof-2hdhyswn/tree/Sources/GorAVPlaybackCore/DecodedFrameLeaseBridge.swift:217:14: warning: instance method 'unlock' is unavailable from asynchronous contexts; Use async-safe scoped locking instead; this is an error in the Swift 6 language mode; this is an error in the Swift 6 language mode
215 |         lock.lock()
216 |         if let report = latchedReport { lock.unlock(); return report }
217 |         lock.unlock()
    |              `- warning: instance method 'unlock' is unavailable from asynchronous contexts; Use async-safe scoped locking instead; this is an error in the Swift 6 language mode; this is an error in the Swift 6 language mode
218 | 
219 |         store.close()

/tmp/packet-proof-2hdhyswn/tree/Sources/GorAVPlaybackCore/DecodedFrameLeaseBridge.swift:223:18: warning: instance method 'lock' is unavailable from asynchronous contexts; Use async-safe scoped locking instead; this is an error in the Swift 6 language mode; this is an error in the Swift 6 language mode
221 |         let deadline = DispatchTime.now().uptimeNanoseconds &+ drainBudgetNanoseconds
222 |         while true {
223 |             lock.lock()
    |                  `- warning: instance method 'lock' is unavailable from asynchronous contexts; Use async-safe scoped locking instead; this is an error in the Swift 6 language mode; this is an error in the Swift 6 language mode
224 |             let inFlight = inFlightDecoderReleases
225 |             lock.unlock()

/tmp/packet-proof-2hdhyswn/tree/Sources/GorAVPlaybackCore/DecodedFrameLeaseBridge.swift:225:18: warning: instance method 'unlock' is unavailable from asynchronous contexts; Use async-safe scoped locking instead; this is an error in the Swift 6 language mode; this is an error in the Swift 6 language mode
223 |             lock.lock()
224 |             let inFlight = inFlightDecoderReleases
225 |             lock.unlock()
    |                  `- warning: instance method 'unlock' is unavailable from asynchronous contexts; Use async-safe scoped locking instead; this is an error in the Swift 6 language mode; this is an error in the Swift 6 language mode
226 |             if inFlight == 0 || DispatchTime.now().uptimeNanoseconds >= deadline { break }
227 |             try? await Task.sleep(nanoseconds: 1_000_000)

/tmp/packet-proof-2hdhyswn/tree/Sources/GorAVPlaybackCore/DecodedFrameLeaseBridge.swift:230:14: warning: instance method 'lock' is unavailable from asynchronous contexts; Use async-safe scoped locking instead; this is an error in the Swift 6 language mode; this is an error in the Swift 6 language mode
228 |         }
229 | 
230 |         lock.lock()
    |              `- warning: instance method 'lock' is unavailable from asynchronous contexts; Use async-safe scoped locking instead; this is an error in the Swift 6 language mode; this is an error in the Swift 6 language mode
231 |         var report = CloseReport()
232 |         report.retainedTotal = retainedTotal

/tmp/packet-proof-2hdhyswn/tree/Sources/GorAVPlaybackCore/DecodedFrameLeaseBridge.swift:238:14: warning: instance method 'unlock' is unavailable from asynchronous contexts; Use async-safe scoped locking instead; this is an error in the Swift 6 language mode; this is an error in the Swift 6 language mode
236 |         report.undrainedDecoderReleases = inFlightDecoderReleases
237 |         latchedReport = report
238 |         lock.unlock()
    |              `- warning: instance method 'unlock' is unavailable from asynchronous contexts; Use async-safe scoped locking instead; this is an error in the Swift 6 language mode; this is an error in the Swift 6 language mode
239 |         return report
240 |     }

/tmp/packet-proof-2hdhyswn/tree/Sources/GorAVPlaybackCore/DecodedFrameLeaseBridge.swift:251:23: warning: instance method 'lock' is unavailable from asynchronous contexts; Use async-safe scoped locking instead; this is an error in the Swift 6 language mode; this is an error in the Swift 6 language mode
249 |         Task {
250 |             await decoder.releaseFrame(handle: handle, session: session)
251 |             self.lock.lock()
    |                       `- warning: instance method 'lock' is unavailable from asynchronous contexts; Use async-safe scoped locking instead; this is an error in the Swift 6 language mode; this is an error in the Swift 6 language mode
252 |             self.inFlightDecoderReleases -= 1
253 |             self.lock.unlock()

/tmp/packet-proof-2hdhyswn/tree/Sources/GorAVPlaybackCore/DecodedFrameLeaseBridge.swift:253:23: warning: instance method 'unlock' is unavailable from asynchronous contexts; Use async-safe scoped locking instead; this is an error in the Swift 6 language mode; this is an error in the Swift 6 language mode
251 |             self.lock.lock()
252 |             self.inFlightDecoderReleases -= 1
253 |             self.lock.unlock()
    |                       `- warning: instance method 'unlock' is unavailable from asynchronous contexts; Use async-safe scoped locking instead; this is an error in the Swift 6 language mode; this is an error in the Swift 6 language mode
254 |         }
255 |     }

/tmp/packet-proof-2hdhyswn/tree/Sources/GorAVPlaybackCore/CoreSeekDriver.swift:80:103: warning: code after 'return' will never be executed
 78 |         catch SeekRefusal.stale { return .admissionRefused(reason: .stale) }
 79 |         catch SeekRefusal.closed { return .admissionRefused(reason: .closed) }
 80 |         catch SeekRefusal.legacyRejected(let r) { return .admissionRefused(reason: .legacyRejected) ; _ = r }
    |                                                                                                       `- warning: code after 'return' will never be executed
 81 |         catch SeekRefusal.unsupported(let m) { return .admissionRefused(reason: .unsupported(m)) }
 82 |         catch { return .admissionRefused(reason: .unsupported("\(error)")) }
[54/72] Compiling GorAVPlaybackCore FrameLeaseStore.swift
/tmp/packet-proof-2hdhyswn/tree/Sources/GorAVPlaybackCore/CoreSeekDriver.swift:84:14: warning: instance method 'lock' is unavailable from asynchronous contexts; Use async-safe scoped locking instead; this is an error in the Swift 6 language mode; this is an error in the Swift 6 language mode
 82 |         catch { return .admissionRefused(reason: .unsupported("\(error)")) }
 83 |         let adopted = txn.reservedRevision   // PINNED HANDSHAKE: adopt, never reserve separately
 84 |         lock.lock(); active = txn; lock.unlock()
    |              `- warning: instance method 'lock' is unavailable from asynchronous contexts; Use async-safe scoped locking instead; this is an error in the Swift 6 language mode; this is an error in the Swift 6 language mode
 85 |         defer { lock.lock(); active = nil; lock.unlock() }
 86 |         do { try txn.execute() }

/tmp/packet-proof-2hdhyswn/tree/Sources/GorAVPlaybackCore/CoreSeekDriver.swift:84:41: warning: instance method 'unlock' is unavailable from asynchronous contexts; Use async-safe scoped locking instead; this is an error in the Swift 6 language mode; this is an error in the Swift 6 language mode
 82 |         catch { return .admissionRefused(reason: .unsupported("\(error)")) }
 83 |         let adopted = txn.reservedRevision   // PINNED HANDSHAKE: adopt, never reserve separately
 84 |         lock.lock(); active = txn; lock.unlock()
    |                                         `- warning: instance method 'unlock' is unavailable from asynchronous contexts; Use async-safe scoped locking instead; this is an error in the Swift 6 language mode; this is an error in the Swift 6 language mode
 85 |         defer { lock.lock(); active = nil; lock.unlock() }
 86 |         do { try txn.execute() }

/tmp/packet-proof-2hdhyswn/tree/Sources/GorAVPlaybackCore/CoreSeekDriver.swift:85:22: warning: instance method 'lock' is unavailable from asynchronous contexts; Use async-safe scoped locking instead; this is an error in the Swift 6 language mode; this is an error in the Swift 6 language mode
 83 |         let adopted = txn.reservedRevision   // PINNED HANDSHAKE: adopt, never reserve separately
 84 |         lock.lock(); active = txn; lock.unlock()
 85 |         defer { lock.lock(); active = nil; lock.unlock() }
    |                      `- warning: instance method 'lock' is unavailable from asynchronous contexts; Use async-safe scoped locking instead; this is an error in the Swift 6 language mode; this is an error in the Swift 6 language mode
 86 |         do { try txn.execute() }
 87 |         catch {

/tmp/packet-proof-2hdhyswn/tree/Sources/GorAVPlaybackCore/CoreSeekDriver.swift:85:49: warning: instance method 'unlock' is unavailable from asynchronous contexts; Use async-safe scoped locking instead; this is an error in the Swift 6 language mode; this is an error in the Swift 6 language mode
 83 |         let adopted = txn.reservedRevision   // PINNED HANDSHAKE: adopt, never reserve separately
 84 |         lock.lock(); active = txn; lock.unlock()
 85 |         defer { lock.lock(); active = nil; lock.unlock() }
    |                                                 `- warning: instance method 'unlock' is unavailable from asynchronous contexts; Use async-safe scoped locking instead; this is an error in the Swift 6 language mode; this is an error in the Swift 6 language mode
 86 |         do { try txn.execute() }
 87 |         catch {

/tmp/packet-proof-2hdhyswn/tree/Sources/GorAVPlaybackCore/DecodedFrameLeaseBridge.swift:215:14: warning: instance method 'lock' is unavailable from asynchronous contexts; Use async-safe scoped locking instead; this is an error in the Swift 6 language mode; this is an error in the Swift 6 language mode
213 |     @discardableResult
214 |     public func close(drainBudgetNanoseconds: UInt64 = 2_000_000_000) async -> CloseReport {
215 |         lock.lock()
    |              `- warning: instance method 'lock' is unavailable from asynchronous contexts; Use async-safe scoped locking instead; this is an error in the Swift 6 language mode; this is an error in the Swift 6 language mode
216 |         if let report = latchedReport { lock.unlock(); return report }
217 |         lock.unlock()

/tmp/packet-proof-2hdhyswn/tree/Sources/GorAVPlaybackCore/DecodedFrameLeaseBridge.swift:216:46: warning: instance method 'unlock' is unavailable from asynchronous contexts; Use async-safe scoped locking instead; this is an error in the Swift 6 language mode; this is an error in the Swift 6 language mode
214 |     public func close(drainBudgetNanoseconds: UInt64 = 2_000_000_000) async -> CloseReport {
215 |         lock.lock()
216 |         if let report = latchedReport { lock.unlock(); return report }
    |                                              `- warning: instance method 'unlock' is unavailable from asynchronous contexts; Use async-safe scoped locking instead; this is an error in the Swift 6 language mode; this is an error in the Swift 6 language mode
217 |         lock.unlock()
218 | 

/tmp/packet-proof-2hdhyswn/tree/Sources/GorAVPlaybackCore/DecodedFrameLeaseBridge.swift:217:14: warning: instance method 'unlock' is unavailable from asynchronous contexts; Use async-safe scoped locking instead; this is an error in the Swift 6 language mode; this is an error in the Swift 6 language mode
215 |         lock.lock()
216 |         if let report = latchedReport { lock.unlock(); return report }
217 |         lock.unlock()
    |              `- warning: instance method 'unlock' is unavailable from asynchronous contexts; Use async-safe scoped locking instead; this is an error in the Swift 6 language mode; this is an error in the Swift 6 language mode
218 | 
219 |         store.close()

/tmp/packet-proof-2hdhyswn/tree/Sources/GorAVPlaybackCore/DecodedFrameLeaseBridge.swift:223:18: warning: instance method 'lock' is unavailable from asynchronous contexts; Use async-safe scoped locking instead; this is an error in the Swift 6 language mode; this is an error in the Swift 6 language mode
221 |         let deadline = DispatchTime.now().uptimeNanoseconds &+ drainBudgetNanoseconds
222 |         while true {
223 |             lock.lock()
    |                  `- warning: instance method 'lock' is unavailable from asynchronous contexts; Use async-safe scoped locking instead; this is an error in the Swift 6 language mode; this is an error in the Swift 6 language mode
224 |             let inFlight = inFlightDecoderReleases
225 |             lock.unlock()

/tmp/packet-proof-2hdhyswn/tree/Sources/GorAVPlaybackCore/DecodedFrameLeaseBridge.swift:225:18: warning: instance method 'unlock' is unavailable from asynchronous contexts; Use async-safe scoped locking instead; this is an error in the Swift 6 language mode; this is an error in the Swift 6 language mode
223 |             lock.lock()
224 |             let inFlight = inFlightDecoderReleases
225 |             lock.unlock()
    |                  `- warning: instance method 'unlock' is unavailable from asynchronous contexts; Use async-safe scoped locking instead; this is an error in the Swift 6 language mode; this is an error in the Swift 6 language mode
226 |             if inFlight == 0 || DispatchTime.now().uptimeNanoseconds >= deadline { break }
227 |             try? await Task.sleep(nanoseconds: 1_000_000)

/tmp/packet-proof-2hdhyswn/tree/Sources/GorAVPlaybackCore/DecodedFrameLeaseBridge.swift:230:14: warning: instance method 'lock' is unavailable from asynchronous contexts; Use async-safe scoped locking instead; this is an error in the Swift 6 language mode; this is an error in the Swift 6 language mode
228 |         }
229 | 
230 |         lock.lock()
    |              `- warning: instance method 'lock' is unavailable from asynchronous contexts; Use async-safe scoped locking instead; this is an error in the Swift 6 language mode; this is an error in the Swift 6 language mode
231 |         var report = CloseReport()
232 |         report.retainedTotal = retainedTotal

/tmp/packet-proof-2hdhyswn/tree/Sources/GorAVPlaybackCore/DecodedFrameLeaseBridge.swift:238:14: warning: instance method 'unlock' is unavailable from asynchronous contexts; Use async-safe scoped locking instead; this is an error in the Swift 6 language mode; this is an error in the Swift 6 language mode
236 |         report.undrainedDecoderReleases = inFlightDecoderReleases
237 |         latchedReport = report
238 |         lock.unlock()
    |              `- warning: instance method 'unlock' is unavailable from asynchronous contexts; Use async-safe scoped locking instead; this is an error in the Swift 6 language mode; this is an error in the Swift 6 language mode
239 |         return report
240 |     }

/tmp/packet-proof-2hdhyswn/tree/Sources/GorAVPlaybackCore/DecodedFrameLeaseBridge.swift:251:23: warning: instance method 'lock' is unavailable from asynchronous contexts; Use async-safe scoped locking instead; this is an error in the Swift 6 language mode; this is an error in the Swift 6 language mode
249 |         Task {
250 |             await decoder.releaseFrame(handle: handle, session: session)
251 |             self.lock.lock()
    |                       `- warning: instance method 'lock' is unavailable from asynchronous contexts; Use async-safe scoped locking instead; this is an error in the Swift 6 language mode; this is an error in the Swift 6 language mode
252 |             self.inFlightDecoderReleases -= 1
253 |             self.lock.unlock()

/tmp/packet-proof-2hdhyswn/tree/Sources/GorAVPlaybackCore/DecodedFrameLeaseBridge.swift:253:23: warning: instance method 'unlock' is unavailable from asynchronous contexts; Use async-safe scoped locking instead; this is an error in the Swift 6 language mode; this is an error in the Swift 6 language mode
251 |             self.lock.lock()
252 |             self.inFlightDecoderReleases -= 1
253 |             self.lock.unlock()
    |                       `- warning: instance method 'unlock' is unavailable from asynchronous contexts; Use async-safe scoped locking instead; this is an error in the Swift 6 language mode; this is an error in the Swift 6 language mode
254 |         }
255 |     }

/tmp/packet-proof-2hdhyswn/tree/Sources/GorAVPlaybackCore/CoreSeekDriver.swift:80:103: warning: code after 'return' will never be executed
 78 |         catch SeekRefusal.stale { return .admissionRefused(reason: .stale) }
 79 |         catch SeekRefusal.closed { return .admissionRefused(reason: .closed) }
 80 |         catch SeekRefusal.legacyRejected(let r) { return .admissionRefused(reason: .legacyRejected) ; _ = r }
    |                                                                                                       `- warning: code after 'return' will never be executed
 81 |         catch SeekRefusal.unsupported(let m) { return .admissionRefused(reason: .unsupported(m)) }
 82 |         catch { return .admissionRefused(reason: .unsupported("\(error)")) }
[55/72] Compiling GorAVPlaybackCore FrameUniformABI.swift
/tmp/packet-proof-2hdhyswn/tree/Sources/GorAVPlaybackCore/CoreSeekDriver.swift:84:14: warning: instance method 'lock' is unavailable from asynchronous contexts; Use async-safe scoped locking instead; this is an error in the Swift 6 language mode; this is an error in the Swift 6 language mode
 82 |         catch { return .admissionRefused(reason: .unsupported("\(error)")) }
 83 |         let adopted = txn.reservedRevision   // PINNED HANDSHAKE: adopt, never reserve separately
 84 |         lock.lock(); active = txn; lock.unlock()
    |              `- warning: instance method 'lock' is unavailable from asynchronous contexts; Use async-safe scoped locking instead; this is an error in the Swift 6 language mode; this is an error in the Swift 6 language mode
 85 |         defer { lock.lock(); active = nil; lock.unlock() }
 86 |         do { try txn.execute() }

/tmp/packet-proof-2hdhyswn/tree/Sources/GorAVPlaybackCore/CoreSeekDriver.swift:84:41: warning: instance method 'unlock' is unavailable from asynchronous contexts; Use async-safe scoped locking instead; this is an error in the Swift 6 language mode; this is an error in the Swift 6 language mode
 82 |         catch { return .admissionRefused(reason: .unsupported("\(error)")) }
 83 |         let adopted = txn.reservedRevision   // PINNED HANDSHAKE: adopt, never reserve separately
 84 |         lock.lock(); active = txn; lock.unlock()
    |                                         `- warning: instance method 'unlock' is unavailable from asynchronous contexts; Use async-safe scoped locking instead; this is an error in the Swift 6 language mode; this is an error in the Swift 6 language mode
 85 |         defer { lock.lock(); active = nil; lock.unlock() }
 86 |         do { try txn.execute() }

/tmp/packet-proof-2hdhyswn/tree/Sources/GorAVPlaybackCore/CoreSeekDriver.swift:85:22: warning: instance method 'lock' is unavailable from asynchronous contexts; Use async-safe scoped locking instead; this is an error in the Swift 6 language mode; this is an error in the Swift 6 language mode
 83 |         let adopted = txn.reservedRevision   // PINNED HANDSHAKE: adopt, never reserve separately
 84 |         lock.lock(); active = txn; lock.unlock()
 85 |         defer { lock.lock(); active = nil; lock.unlock() }
    |                      `- warning: instance method 'lock' is unavailable from asynchronous contexts; Use async-safe scoped locking instead; this is an error in the Swift 6 language mode; this is an error in the Swift 6 language mode
 86 |         do { try txn.execute() }
 87 |         catch {

/tmp/packet-proof-2hdhyswn/tree/Sources/GorAVPlaybackCore/CoreSeekDriver.swift:85:49: warning: instance method 'unlock' is unavailable from asynchronous contexts; Use async-safe scoped locking instead; this is an error in the Swift 6 language mode; this is an error in the Swift 6 language mode
 83 |         let adopted = txn.reservedRevision   // PINNED HANDSHAKE: adopt, never reserve separately
 84 |         lock.lock(); active = txn; lock.unlock()
 85 |         defer { lock.lock(); active = nil; lock.unlock() }
    |                                                 `- warning: instance method 'unlock' is unavailable from asynchronous contexts; Use async-safe scoped locking instead; this is an error in the Swift 6 language mode; this is an error in the Swift 6 language mode
 86 |         do { try txn.execute() }
 87 |         catch {

/tmp/packet-proof-2hdhyswn/tree/Sources/GorAVPlaybackCore/DecodedFrameLeaseBridge.swift:215:14: warning: instance method 'lock' is unavailable from asynchronous contexts; Use async-safe scoped locking instead; this is an error in the Swift 6 language mode; this is an error in the Swift 6 language mode
213 |     @discardableResult
214 |     public func close(drainBudgetNanoseconds: UInt64 = 2_000_000_000) async -> CloseReport {
215 |         lock.lock()
    |              `- warning: instance method 'lock' is unavailable from asynchronous contexts; Use async-safe scoped locking instead; this is an error in the Swift 6 language mode; this is an error in the Swift 6 language mode
216 |         if let report = latchedReport { lock.unlock(); return report }
217 |         lock.unlock()

/tmp/packet-proof-2hdhyswn/tree/Sources/GorAVPlaybackCore/DecodedFrameLeaseBridge.swift:216:46: warning: instance method 'unlock' is unavailable from asynchronous contexts; Use async-safe scoped locking instead; this is an error in the Swift 6 language mode; this is an error in the Swift 6 language mode
214 |     public func close(drainBudgetNanoseconds: UInt64 = 2_000_000_000) async -> CloseReport {
215 |         lock.lock()
216 |         if let report = latchedReport { lock.unlock(); return report }
    |                                              `- warning: instance method 'unlock' is unavailable from asynchronous contexts; Use async-safe scoped locking instead; this is an error in the Swift 6 language mode; this is an error in the Swift 6 language mode
217 |         lock.unlock()
218 | 

/tmp/packet-proof-2hdhyswn/tree/Sources/GorAVPlaybackCore/DecodedFrameLeaseBridge.swift:217:14: warning: instance method 'unlock' is unavailable from asynchronous contexts; Use async-safe scoped locking instead; this is an error in the Swift 6 language mode; this is an error in the Swift 6 language mode
215 |         lock.lock()
216 |         if let report = latchedReport { lock.unlock(); return report }
217 |         lock.unlock()
    |              `- warning: instance method 'unlock' is unavailable from asynchronous contexts; Use async-safe scoped locking instead; this is an error in the Swift 6 language mode; this is an error in the Swift 6 language mode
218 | 
219 |         store.close()

/tmp/packet-proof-2hdhyswn/tree/Sources/GorAVPlaybackCore/DecodedFrameLeaseBridge.swift:223:18: warning: instance method 'lock' is unavailable from asynchronous contexts; Use async-safe scoped locking instead; this is an error in the Swift 6 language mode; this is an error in the Swift 6 language mode
221 |         let deadline = DispatchTime.now().uptimeNanoseconds &+ drainBudgetNanoseconds
222 |         while true {
223 |             lock.lock()
    |                  `- warning: instance method 'lock' is unavailable from asynchronous contexts; Use async-safe scoped locking instead; this is an error in the Swift 6 language mode; this is an error in the Swift 6 language mode
224 |             let inFlight = inFlightDecoderReleases
225 |             lock.unlock()

/tmp/packet-proof-2hdhyswn/tree/Sources/GorAVPlaybackCore/DecodedFrameLeaseBridge.swift:225:18: warning: instance method 'unlock' is unavailable from asynchronous contexts; Use async-safe scoped locking instead; this is an error in the Swift 6 language mode; this is an error in the Swift 6 language mode
223 |             lock.lock()
224 |             let inFlight = inFlightDecoderReleases
225 |             lock.unlock()
    |                  `- warning: instance method 'unlock' is unavailable from asynchronous contexts; Use async-safe scoped locking instead; this is an error in the Swift 6 language mode; this is an error in the Swift 6 language mode
226 |             if inFlight == 0 || DispatchTime.now().uptimeNanoseconds >= deadline { break }
227 |             try? await Task.sleep(nanoseconds: 1_000_000)

/tmp/packet-proof-2hdhyswn/tree/Sources/GorAVPlaybackCore/DecodedFrameLeaseBridge.swift:230:14: warning: instance method 'lock' is unavailable from asynchronous contexts; Use async-safe scoped locking instead; this is an error in the Swift 6 language mode; this is an error in the Swift 6 language mode
228 |         }
229 | 
230 |         lock.lock()
    |              `- warning: instance method 'lock' is unavailable from asynchronous contexts; Use async-safe scoped locking instead; this is an error in the Swift 6 language mode; this is an error in the Swift 6 language mode
231 |         var report = CloseReport()
232 |         report.retainedTotal = retainedTotal

/tmp/packet-proof-2hdhyswn/tree/Sources/GorAVPlaybackCore/DecodedFrameLeaseBridge.swift:238:14: warning: instance method 'unlock' is unavailable from asynchronous contexts; Use async-safe scoped locking instead; this is an error in the Swift 6 language mode; this is an error in the Swift 6 language mode
236 |         report.undrainedDecoderReleases = inFlightDecoderReleases
237 |         latchedReport = report
238 |         lock.unlock()
    |              `- warning: instance method 'unlock' is unavailable from asynchronous contexts; Use async-safe scoped locking instead; this is an error in the Swift 6 language mode; this is an error in the Swift 6 language mode
239 |         return report
240 |     }

/tmp/packet-proof-2hdhyswn/tree/Sources/GorAVPlaybackCore/DecodedFrameLeaseBridge.swift:251:23: warning: instance method 'lock' is unavailable from asynchronous contexts; Use async-safe scoped locking instead; this is an error in the Swift 6 language mode; this is an error in the Swift 6 language mode
249 |         Task {
250 |             await decoder.releaseFrame(handle: handle, session: session)
251 |             self.lock.lock()
    |                       `- warning: instance method 'lock' is unavailable from asynchronous contexts; Use async-safe scoped locking instead; this is an error in the Swift 6 language mode; this is an error in the Swift 6 language mode
252 |             self.inFlightDecoderReleases -= 1
253 |             self.lock.unlock()

/tmp/packet-proof-2hdhyswn/tree/Sources/GorAVPlaybackCore/DecodedFrameLeaseBridge.swift:253:23: warning: instance method 'unlock' is unavailable from asynchronous contexts; Use async-safe scoped locking instead; this is an error in the Swift 6 language mode; this is an error in the Swift 6 language mode
251 |             self.lock.lock()
252 |             self.inFlightDecoderReleases -= 1
253 |             self.lock.unlock()
    |                       `- warning: instance method 'unlock' is unavailable from asynchronous contexts; Use async-safe scoped locking instead; this is an error in the Swift 6 language mode; this is an error in the Swift 6 language mode
254 |         }
255 |     }

/tmp/packet-proof-2hdhyswn/tree/Sources/GorAVPlaybackCore/CoreSeekDriver.swift:80:103: warning: code after 'return' will never be executed
 78 |         catch SeekRefusal.stale { return .admissionRefused(reason: .stale) }
 79 |         catch SeekRefusal.closed { return .admissionRefused(reason: .closed) }
 80 |         catch SeekRefusal.legacyRejected(let r) { return .admissionRefused(reason: .legacyRejected) ; _ = r }
    |                                                                                                       `- warning: code after 'return' will never be executed
 81 |         catch SeekRefusal.unsupported(let m) { return .admissionRefused(reason: .unsupported(m)) }
 82 |         catch { return .admissionRefused(reason: .unsupported("\(error)")) }
[56/72] Compiling GorAVPlaybackCore HostTransform.swift
/tmp/packet-proof-2hdhyswn/tree/Sources/GorAVPlaybackCore/CoreSeekDriver.swift:84:14: warning: instance method 'lock' is unavailable from asynchronous contexts; Use async-safe scoped locking instead; this is an error in the Swift 6 language mode; this is an error in the Swift 6 language mode
 82 |         catch { return .admissionRefused(reason: .unsupported("\(error)")) }
 83 |         let adopted = txn.reservedRevision   // PINNED HANDSHAKE: adopt, never reserve separately
 84 |         lock.lock(); active = txn; lock.unlock()
    |              `- warning: instance method 'lock' is unavailable from asynchronous contexts; Use async-safe scoped locking instead; this is an error in the Swift 6 language mode; this is an error in the Swift 6 language mode
 85 |         defer { lock.lock(); active = nil; lock.unlock() }
 86 |         do { try txn.execute() }

/tmp/packet-proof-2hdhyswn/tree/Sources/GorAVPlaybackCore/CoreSeekDriver.swift:84:41: warning: instance method 'unlock' is unavailable from asynchronous contexts; Use async-safe scoped locking instead; this is an error in the Swift 6 language mode; this is an error in the Swift 6 language mode
 82 |         catch { return .admissionRefused(reason: .unsupported("\(error)")) }
 83 |         let adopted = txn.reservedRevision   // PINNED HANDSHAKE: adopt, never reserve separately
 84 |         lock.lock(); active = txn; lock.unlock()
    |                                         `- warning: instance method 'unlock' is unavailable from asynchronous contexts; Use async-safe scoped locking instead; this is an error in the Swift 6 language mode; this is an error in the Swift 6 language mode
 85 |         defer { lock.lock(); active = nil; lock.unlock() }
 86 |         do { try txn.execute() }

/tmp/packet-proof-2hdhyswn/tree/Sources/GorAVPlaybackCore/CoreSeekDriver.swift:85:22: warning: instance method 'lock' is unavailable from asynchronous contexts; Use async-safe scoped locking instead; this is an error in the Swift 6 language mode; this is an error in the Swift 6 language mode
 83 |         let adopted = txn.reservedRevision   // PINNED HANDSHAKE: adopt, never reserve separately
 84 |         lock.lock(); active = txn; lock.unlock()
 85 |         defer { lock.lock(); active = nil; lock.unlock() }
    |                      `- warning: instance method 'lock' is unavailable from asynchronous contexts; Use async-safe scoped locking instead; this is an error in the Swift 6 language mode; this is an error in the Swift 6 language mode
 86 |         do { try txn.execute() }
 87 |         catch {

/tmp/packet-proof-2hdhyswn/tree/Sources/GorAVPlaybackCore/CoreSeekDriver.swift:85:49: warning: instance method 'unlock' is unavailable from asynchronous contexts; Use async-safe scoped locking instead; this is an error in the Swift 6 language mode; this is an error in the Swift 6 language mode
 83 |         let adopted = txn.reservedRevision   // PINNED HANDSHAKE: adopt, never reserve separately
 84 |         lock.lock(); active = txn; lock.unlock()
 85 |         defer { lock.lock(); active = nil; lock.unlock() }
    |                                                 `- warning: instance method 'unlock' is unavailable from asynchronous contexts; Use async-safe scoped locking instead; this is an error in the Swift 6 language mode; this is an error in the Swift 6 language mode
 86 |         do { try txn.execute() }
 87 |         catch {

/tmp/packet-proof-2hdhyswn/tree/Sources/GorAVPlaybackCore/DecodedFrameLeaseBridge.swift:215:14: warning: instance method 'lock' is unavailable from asynchronous contexts; Use async-safe scoped locking instead; this is an error in the Swift 6 language mode; this is an error in the Swift 6 language mode
213 |     @discardableResult
214 |     public func close(drainBudgetNanoseconds: UInt64 = 2_000_000_000) async -> CloseReport {
215 |         lock.lock()
    |              `- warning: instance method 'lock' is unavailable from asynchronous contexts; Use async-safe scoped locking instead; this is an error in the Swift 6 language mode; this is an error in the Swift 6 language mode
216 |         if let report = latchedReport { lock.unlock(); return report }
217 |         lock.unlock()

/tmp/packet-proof-2hdhyswn/tree/Sources/GorAVPlaybackCore/DecodedFrameLeaseBridge.swift:216:46: warning: instance method 'unlock' is unavailable from asynchronous contexts; Use async-safe scoped locking instead; this is an error in the Swift 6 language mode; this is an error in the Swift 6 language mode
214 |     public func close(drainBudgetNanoseconds: UInt64 = 2_000_000_000) async -> CloseReport {
215 |         lock.lock()
216 |         if let report = latchedReport { lock.unlock(); return report }
    |                                              `- warning: instance method 'unlock' is unavailable from asynchronous contexts; Use async-safe scoped locking instead; this is an error in the Swift 6 language mode; this is an error in the Swift 6 language mode
217 |         lock.unlock()
218 | 

/tmp/packet-proof-2hdhyswn/tree/Sources/GorAVPlaybackCore/DecodedFrameLeaseBridge.swift:217:14: warning: instance method 'unlock' is unavailable from asynchronous contexts; Use async-safe scoped locking instead; this is an error in the Swift 6 language mode; this is an error in the Swift 6 language mode
215 |         lock.lock()
216 |         if let report = latchedReport { lock.unlock(); return report }
217 |         lock.unlock()
    |              `- warning: instance method 'unlock' is unavailable from asynchronous contexts; Use async-safe scoped locking instead; this is an error in the Swift 6 language mode; this is an error in the Swift 6 language mode
218 | 
219 |         store.close()

/tmp/packet-proof-2hdhyswn/tree/Sources/GorAVPlaybackCore/DecodedFrameLeaseBridge.swift:223:18: warning: instance method 'lock' is unavailable from asynchronous contexts; Use async-safe scoped locking instead; this is an error in the Swift 6 language mode; this is an error in the Swift 6 language mode
221 |         let deadline = DispatchTime.now().uptimeNanoseconds &+ drainBudgetNanoseconds
222 |         while true {
223 |             lock.lock()
    |                  `- warning: instance method 'lock' is unavailable from asynchronous contexts; Use async-safe scoped locking instead; this is an error in the Swift 6 language mode; this is an error in the Swift 6 language mode
224 |             let inFlight = inFlightDecoderReleases
225 |             lock.unlock()

/tmp/packet-proof-2hdhyswn/tree/Sources/GorAVPlaybackCore/DecodedFrameLeaseBridge.swift:225:18: warning: instance method 'unlock' is unavailable from asynchronous contexts; Use async-safe scoped locking instead; this is an error in the Swift 6 language mode; this is an error in the Swift 6 language mode
223 |             lock.lock()
224 |             let inFlight = inFlightDecoderReleases
225 |             lock.unlock()
    |                  `- warning: instance method 'unlock' is unavailable from asynchronous contexts; Use async-safe scoped locking instead; this is an error in the Swift 6 language mode; this is an error in the Swift 6 language mode
226 |             if inFlight == 0 || DispatchTime.now().uptimeNanoseconds >= deadline { break }
227 |             try? await Task.sleep(nanoseconds: 1_000_000)

/tmp/packet-proof-2hdhyswn/tree/Sources/GorAVPlaybackCore/DecodedFrameLeaseBridge.swift:230:14: warning: instance method 'lock' is unavailable from asynchronous contexts; Use async-safe scoped locking instead; this is an error in the Swift 6 language mode; this is an error in the Swift 6 language mode
228 |         }
229 | 
230 |         lock.lock()
    |              `- warning: instance method 'lock' is unavailable from asynchronous contexts; Use async-safe scoped locking instead; this is an error in the Swift 6 language mode; this is an error in the Swift 6 language mode
231 |         var report = CloseReport()
232 |         report.retainedTotal = retainedTotal

/tmp/packet-proof-2hdhyswn/tree/Sources/GorAVPlaybackCore/DecodedFrameLeaseBridge.swift:238:14: warning: instance method 'unlock' is unavailable from asynchronous contexts; Use async-safe scoped locking instead; this is an error in the Swift 6 language mode; this is an error in the Swift 6 language mode
236 |         report.undrainedDecoderReleases = inFlightDecoderReleases
237 |         latchedReport = report
238 |         lock.unlock()
    |              `- warning: instance method 'unlock' is unavailable from asynchronous contexts; Use async-safe scoped locking instead; this is an error in the Swift 6 language mode; this is an error in the Swift 6 language mode
239 |         return report
240 |     }

/tmp/packet-proof-2hdhyswn/tree/Sources/GorAVPlaybackCore/DecodedFrameLeaseBridge.swift:251:23: warning: instance method 'lock' is unavailable from asynchronous contexts; Use async-safe scoped locking instead; this is an error in the Swift 6 language mode; this is an error in the Swift 6 language mode
249 |         Task {
250 |             await decoder.releaseFrame(handle: handle, session: session)
251 |             self.lock.lock()
    |                       `- warning: instance method 'lock' is unavailable from asynchronous contexts; Use async-safe scoped locking instead; this is an error in the Swift 6 language mode; this is an error in the Swift 6 language mode
252 |             self.inFlightDecoderReleases -= 1
253 |             self.lock.unlock()

/tmp/packet-proof-2hdhyswn/tree/Sources/GorAVPlaybackCore/DecodedFrameLeaseBridge.swift:253:23: warning: instance method 'unlock' is unavailable from asynchronous contexts; Use async-safe scoped locking instead; this is an error in the Swift 6 language mode; this is an error in the Swift 6 language mode
251 |             self.lock.lock()
252 |             self.inFlightDecoderReleases -= 1
253 |             self.lock.unlock()
    |                       `- warning: instance method 'unlock' is unavailable from asynchronous contexts; Use async-safe scoped locking instead; this is an error in the Swift 6 language mode; this is an error in the Swift 6 language mode
254 |         }
255 |     }

/tmp/packet-proof-2hdhyswn/tree/Sources/GorAVPlaybackCore/CoreSeekDriver.swift:80:103: warning: code after 'return' will never be executed
 78 |         catch SeekRefusal.stale { return .admissionRefused(reason: .stale) }
 79 |         catch SeekRefusal.closed { return .admissionRefused(reason: .closed) }
 80 |         catch SeekRefusal.legacyRejected(let r) { return .admissionRefused(reason: .legacyRejected) ; _ = r }
    |                                                                                                       `- warning: code after 'return' will never be executed
 81 |         catch SeekRefusal.unsupported(let m) { return .admissionRefused(reason: .unsupported(m)) }
 82 |         catch { return .admissionRefused(reason: .unsupported("\(error)")) }
[57/72] Compiling GorAVPlaybackCore LabColorCurves.swift
/tmp/packet-proof-2hdhyswn/tree/Sources/GorAVPlaybackCore/CoreSeekDriver.swift:84:14: warning: instance method 'lock' is unavailable from asynchronous contexts; Use async-safe scoped locking instead; this is an error in the Swift 6 language mode; this is an error in the Swift 6 language mode
 82 |         catch { return .admissionRefused(reason: .unsupported("\(error)")) }
 83 |         let adopted = txn.reservedRevision   // PINNED HANDSHAKE: adopt, never reserve separately
 84 |         lock.lock(); active = txn; lock.unlock()
    |              `- warning: instance method 'lock' is unavailable from asynchronous contexts; Use async-safe scoped locking instead; this is an error in the Swift 6 language mode; this is an error in the Swift 6 language mode
 85 |         defer { lock.lock(); active = nil; lock.unlock() }
 86 |         do { try txn.execute() }

/tmp/packet-proof-2hdhyswn/tree/Sources/GorAVPlaybackCore/CoreSeekDriver.swift:84:41: warning: instance method 'unlock' is unavailable from asynchronous contexts; Use async-safe scoped locking instead; this is an error in the Swift 6 language mode; this is an error in the Swift 6 language mode
 82 |         catch { return .admissionRefused(reason: .unsupported("\(error)")) }
 83 |         let adopted = txn.reservedRevision   // PINNED HANDSHAKE: adopt, never reserve separately
 84 |         lock.lock(); active = txn; lock.unlock()
    |                                         `- warning: instance method 'unlock' is unavailable from asynchronous contexts; Use async-safe scoped locking instead; this is an error in the Swift 6 language mode; this is an error in the Swift 6 language mode
 85 |         defer { lock.lock(); active = nil; lock.unlock() }
 86 |         do { try txn.execute() }

/tmp/packet-proof-2hdhyswn/tree/Sources/GorAVPlaybackCore/CoreSeekDriver.swift:85:22: warning: instance method 'lock' is unavailable from asynchronous contexts; Use async-safe scoped locking instead; this is an error in the Swift 6 language mode; this is an error in the Swift 6 language mode
 83 |         let adopted = txn.reservedRevision   // PINNED HANDSHAKE: adopt, never reserve separately
 84 |         lock.lock(); active = txn; lock.unlock()
 85 |         defer { lock.lock(); active = nil; lock.unlock() }
    |                      `- warning: instance method 'lock' is unavailable from asynchronous contexts; Use async-safe scoped locking instead; this is an error in the Swift 6 language mode; this is an error in the Swift 6 language mode
 86 |         do { try txn.execute() }
 87 |         catch {

/tmp/packet-proof-2hdhyswn/tree/Sources/GorAVPlaybackCore/CoreSeekDriver.swift:85:49: warning: instance method 'unlock' is unavailable from asynchronous contexts; Use async-safe scoped locking instead; this is an error in the Swift 6 language mode; this is an error in the Swift 6 language mode
 83 |         let adopted = txn.reservedRevision   // PINNED HANDSHAKE: adopt, never reserve separately
 84 |         lock.lock(); active = txn; lock.unlock()
 85 |         defer { lock.lock(); active = nil; lock.unlock() }
    |                                                 `- warning: instance method 'unlock' is unavailable from asynchronous contexts; Use async-safe scoped locking instead; this is an error in the Swift 6 language mode; this is an error in the Swift 6 language mode
 86 |         do { try txn.execute() }
 87 |         catch {

/tmp/packet-proof-2hdhyswn/tree/Sources/GorAVPlaybackCore/DecodedFrameLeaseBridge.swift:215:14: warning: instance method 'lock' is unavailable from asynchronous contexts; Use async-safe scoped locking instead; this is an error in the Swift 6 language mode; this is an error in the Swift 6 language mode
213 |     @discardableResult
214 |     public func close(drainBudgetNanoseconds: UInt64 = 2_000_000_000) async -> CloseReport {
215 |         lock.lock()
    |              `- warning: instance method 'lock' is unavailable from asynchronous contexts; Use async-safe scoped locking instead; this is an error in the Swift 6 language mode; this is an error in the Swift 6 language mode
216 |         if let report = latchedReport { lock.unlock(); return report }
217 |         lock.unlock()

/tmp/packet-proof-2hdhyswn/tree/Sources/GorAVPlaybackCore/DecodedFrameLeaseBridge.swift:216:46: warning: instance method 'unlock' is unavailable from asynchronous contexts; Use async-safe scoped locking instead; this is an error in the Swift 6 language mode; this is an error in the Swift 6 language mode
214 |     public func close(drainBudgetNanoseconds: UInt64 = 2_000_000_000) async -> CloseReport {
215 |         lock.lock()
216 |         if let report = latchedReport { lock.unlock(); return report }
    |                                              `- warning: instance method 'unlock' is unavailable from asynchronous contexts; Use async-safe scoped locking instead; this is an error in the Swift 6 language mode; this is an error in the Swift 6 language mode
217 |         lock.unlock()
218 | 

/tmp/packet-proof-2hdhyswn/tree/Sources/GorAVPlaybackCore/DecodedFrameLeaseBridge.swift:217:14: warning: instance method 'unlock' is unavailable from asynchronous contexts; Use async-safe scoped locking instead; this is an error in the Swift 6 language mode; this is an error in the Swift 6 language mode
215 |         lock.lock()
216 |         if let report = latchedReport { lock.unlock(); return report }
217 |         lock.unlock()
    |              `- warning: instance method 'unlock' is unavailable from asynchronous contexts; Use async-safe scoped locking instead; this is an error in the Swift 6 language mode; this is an error in the Swift 6 language mode
218 | 
219 |         store.close()

/tmp/packet-proof-2hdhyswn/tree/Sources/GorAVPlaybackCore/DecodedFrameLeaseBridge.swift:223:18: warning: instance method 'lock' is unavailable from asynchronous contexts; Use async-safe scoped locking instead; this is an error in the Swift 6 language mode; this is an error in the Swift 6 language mode
221 |         let deadline = DispatchTime.now().uptimeNanoseconds &+ drainBudgetNanoseconds
222 |         while true {
223 |             lock.lock()
    |                  `- warning: instance method 'lock' is unavailable from asynchronous contexts; Use async-safe scoped locking instead; this is an error in the Swift 6 language mode; this is an error in the Swift 6 language mode
224 |             let inFlight = inFlightDecoderReleases
225 |             lock.unlock()

/tmp/packet-proof-2hdhyswn/tree/Sources/GorAVPlaybackCore/DecodedFrameLeaseBridge.swift:225:18: warning: instance method 'unlock' is unavailable from asynchronous contexts; Use async-safe scoped locking instead; this is an error in the Swift 6 language mode; this is an error in the Swift 6 language mode
223 |             lock.lock()
224 |             let inFlight = inFlightDecoderReleases
225 |             lock.unlock()
    |                  `- warning: instance method 'unlock' is unavailable from asynchronous contexts; Use async-safe scoped locking instead; this is an error in the Swift 6 language mode; this is an error in the Swift 6 language mode
226 |             if inFlight == 0 || DispatchTime.now().uptimeNanoseconds >= deadline { break }
227 |             try? await Task.sleep(nanoseconds: 1_000_000)

/tmp/packet-proof-2hdhyswn/tree/Sources/GorAVPlaybackCore/DecodedFrameLeaseBridge.swift:230:14: warning: instance method 'lock' is unavailable from asynchronous contexts; Use async-safe scoped locking instead; this is an error in the Swift 6 language mode; this is an error in the Swift 6 language mode
228 |         }
229 | 
230 |         lock.lock()
    |              `- warning: instance method 'lock' is unavailable from asynchronous contexts; Use async-safe scoped locking instead; this is an error in the Swift 6 language mode; this is an error in the Swift 6 language mode
231 |         var report = CloseReport()
232 |         report.retainedTotal = retainedTotal

/tmp/packet-proof-2hdhyswn/tree/Sources/GorAVPlaybackCore/DecodedFrameLeaseBridge.swift:238:14: warning: instance method 'unlock' is unavailable from asynchronous contexts; Use async-safe scoped locking instead; this is an error in the Swift 6 language mode; this is an error in the Swift 6 language mode
236 |         report.undrainedDecoderReleases = inFlightDecoderReleases
237 |         latchedReport = report
238 |         lock.unlock()
    |              `- warning: instance method 'unlock' is unavailable from asynchronous contexts; Use async-safe scoped locking instead; this is an error in the Swift 6 language mode; this is an error in the Swift 6 language mode
239 |         return report
240 |     }

/tmp/packet-proof-2hdhyswn/tree/Sources/GorAVPlaybackCore/DecodedFrameLeaseBridge.swift:251:23: warning: instance method 'lock' is unavailable from asynchronous contexts; Use async-safe scoped locking instead; this is an error in the Swift 6 language mode; this is an error in the Swift 6 language mode
249 |         Task {
250 |             await decoder.releaseFrame(handle: handle, session: session)
251 |             self.lock.lock()
    |                       `- warning: instance method 'lock' is unavailable from asynchronous contexts; Use async-safe scoped locking instead; this is an error in the Swift 6 language mode; this is an error in the Swift 6 language mode
252 |             self.inFlightDecoderReleases -= 1
253 |             self.lock.unlock()

/tmp/packet-proof-2hdhyswn/tree/Sources/GorAVPlaybackCore/DecodedFrameLeaseBridge.swift:253:23: warning: instance method 'unlock' is unavailable from asynchronous contexts; Use async-safe scoped locking instead; this is an error in the Swift 6 language mode; this is an error in the Swift 6 language mode
251 |             self.lock.lock()
252 |             self.inFlightDecoderReleases -= 1
253 |             self.lock.unlock()
    |                       `- warning: instance method 'unlock' is unavailable from asynchronous contexts; Use async-safe scoped locking instead; this is an error in the Swift 6 language mode; this is an error in the Swift 6 language mode
254 |         }
255 |     }

/tmp/packet-proof-2hdhyswn/tree/Sources/GorAVPlaybackCore/CoreSeekDriver.swift:80:103: warning: code after 'return' will never be executed
 78 |         catch SeekRefusal.stale { return .admissionRefused(reason: .stale) }
 79 |         catch SeekRefusal.closed { return .admissionRefused(reason: .closed) }
 80 |         catch SeekRefusal.legacyRejected(let r) { return .admissionRefused(reason: .legacyRejected) ; _ = r }
    |                                                                                                       `- warning: code after 'return' will never be executed
 81 |         catch SeekRefusal.unsupported(let m) { return .admissionRefused(reason: .unsupported(m)) }
 82 |         catch { return .admissionRefused(reason: .unsupported("\(error)")) }
[58/72] Compiling GorAVPlaybackCore LabCropEngine.swift
/tmp/packet-proof-2hdhyswn/tree/Sources/GorAVPlaybackCore/CoreSeekDriver.swift:84:14: warning: instance method 'lock' is unavailable from asynchronous contexts; Use async-safe scoped locking instead; this is an error in the Swift 6 language mode; this is an error in the Swift 6 language mode
 82 |         catch { return .admissionRefused(reason: .unsupported("\(error)")) }
 83 |         let adopted = txn.reservedRevision   // PINNED HANDSHAKE: adopt, never reserve separately
 84 |         lock.lock(); active = txn; lock.unlock()
    |              `- warning: instance method 'lock' is unavailable from asynchronous contexts; Use async-safe scoped locking instead; this is an error in the Swift 6 language mode; this is an error in the Swift 6 language mode
 85 |         defer { lock.lock(); active = nil; lock.unlock() }
 86 |         do { try txn.execute() }

/tmp/packet-proof-2hdhyswn/tree/Sources/GorAVPlaybackCore/CoreSeekDriver.swift:84:41: warning: instance method 'unlock' is unavailable from asynchronous contexts; Use async-safe scoped locking instead; this is an error in the Swift 6 language mode; this is an error in the Swift 6 language mode
 82 |         catch { return .admissionRefused(reason: .unsupported("\(error)")) }
 83 |         let adopted = txn.reservedRevision   // PINNED HANDSHAKE: adopt, never reserve separately
 84 |         lock.lock(); active = txn; lock.unlock()
    |                                         `- warning: instance method 'unlock' is unavailable from asynchronous contexts; Use async-safe scoped locking instead; this is an error in the Swift 6 language mode; this is an error in the Swift 6 language mode
 85 |         defer { lock.lock(); active = nil; lock.unlock() }
 86 |         do { try txn.execute() }

/tmp/packet-proof-2hdhyswn/tree/Sources/GorAVPlaybackCore/CoreSeekDriver.swift:85:22: warning: instance method 'lock' is unavailable from asynchronous contexts; Use async-safe scoped locking instead; this is an error in the Swift 6 language mode; this is an error in the Swift 6 language mode
 83 |         let adopted = txn.reservedRevision   // PINNED HANDSHAKE: adopt, never reserve separately
 84 |         lock.lock(); active = txn; lock.unlock()
 85 |         defer { lock.lock(); active = nil; lock.unlock() }
    |                      `- warning: instance method 'lock' is unavailable from asynchronous contexts; Use async-safe scoped locking instead; this is an error in the Swift 6 language mode; this is an error in the Swift 6 language mode
 86 |         do { try txn.execute() }
 87 |         catch {

/tmp/packet-proof-2hdhyswn/tree/Sources/GorAVPlaybackCore/CoreSeekDriver.swift:85:49: warning: instance method 'unlock' is unavailable from asynchronous contexts; Use async-safe scoped locking instead; this is an error in the Swift 6 language mode; this is an error in the Swift 6 language mode
 83 |         let adopted = txn.reservedRevision   // PINNED HANDSHAKE: adopt, never reserve separately
 84 |         lock.lock(); active = txn; lock.unlock()
 85 |         defer { lock.lock(); active = nil; lock.unlock() }
    |                                                 `- warning: instance method 'unlock' is unavailable from asynchronous contexts; Use async-safe scoped locking instead; this is an error in the Swift 6 language mode; this is an error in the Swift 6 language mode
 86 |         do { try txn.execute() }
 87 |         catch {

/tmp/packet-proof-2hdhyswn/tree/Sources/GorAVPlaybackCore/DecodedFrameLeaseBridge.swift:215:14: warning: instance method 'lock' is unavailable from asynchronous contexts; Use async-safe scoped locking instead; this is an error in the Swift 6 language mode; this is an error in the Swift 6 language mode
213 |     @discardableResult
214 |     public func close(drainBudgetNanoseconds: UInt64 = 2_000_000_000) async -> CloseReport {
215 |         lock.lock()
    |              `- warning: instance method 'lock' is unavailable from asynchronous contexts; Use async-safe scoped locking instead; this is an error in the Swift 6 language mode; this is an error in the Swift 6 language mode
216 |         if let report = latchedReport { lock.unlock(); return report }
217 |         lock.unlock()

/tmp/packet-proof-2hdhyswn/tree/Sources/GorAVPlaybackCore/DecodedFrameLeaseBridge.swift:216:46: warning: instance method 'unlock' is unavailable from asynchronous contexts; Use async-safe scoped locking instead; this is an error in the Swift 6 language mode; this is an error in the Swift 6 language mode
214 |     public func close(drainBudgetNanoseconds: UInt64 = 2_000_000_000) async -> CloseReport {
215 |         lock.lock()
216 |         if let report = latchedReport { lock.unlock(); return report }
    |                                              `- warning: instance method 'unlock' is unavailable from asynchronous contexts; Use async-safe scoped locking instead; this is an error in the Swift 6 language mode; this is an error in the Swift 6 language mode
217 |         lock.unlock()
218 | 

/tmp/packet-proof-2hdhyswn/tree/Sources/GorAVPlaybackCore/DecodedFrameLeaseBridge.swift:217:14: warning: instance method 'unlock' is unavailable from asynchronous contexts; Use async-safe scoped locking instead; this is an error in the Swift 6 language mode; this is an error in the Swift 6 language mode
215 |         lock.lock()
216 |         if let report = latchedReport { lock.unlock(); return report }
217 |         lock.unlock()
    |              `- warning: instance method 'unlock' is unavailable from asynchronous contexts; Use async-safe scoped locking instead; this is an error in the Swift 6 language mode; this is an error in the Swift 6 language mode
218 | 
219 |         store.close()

/tmp/packet-proof-2hdhyswn/tree/Sources/GorAVPlaybackCore/DecodedFrameLeaseBridge.swift:223:18: warning: instance method 'lock' is unavailable from asynchronous contexts; Use async-safe scoped locking instead; this is an error in the Swift 6 language mode; this is an error in the Swift 6 language mode
221 |         let deadline = DispatchTime.now().uptimeNanoseconds &+ drainBudgetNanoseconds
222 |         while true {
223 |             lock.lock()
    |                  `- warning: instance method 'lock' is unavailable from asynchronous contexts; Use async-safe scoped locking instead; this is an error in the Swift 6 language mode; this is an error in the Swift 6 language mode
224 |             let inFlight = inFlightDecoderReleases
225 |             lock.unlock()

/tmp/packet-proof-2hdhyswn/tree/Sources/GorAVPlaybackCore/DecodedFrameLeaseBridge.swift:225:18: warning: instance method 'unlock' is unavailable from asynchronous contexts; Use async-safe scoped locking instead; this is an error in the Swift 6 language mode; this is an error in the Swift 6 language mode
223 |             lock.lock()
224 |             let inFlight = inFlightDecoderReleases
225 |             lock.unlock()
    |                  `- warning: instance method 'unlock' is unavailable from asynchronous contexts; Use async-safe scoped locking instead; this is an error in the Swift 6 language mode; this is an error in the Swift 6 language mode
226 |             if inFlight == 0 || DispatchTime.now().uptimeNanoseconds >= deadline { break }
227 |             try? await Task.sleep(nanoseconds: 1_000_000)

/tmp/packet-proof-2hdhyswn/tree/Sources/GorAVPlaybackCore/DecodedFrameLeaseBridge.swift:230:14: warning: instance method 'lock' is unavailable from asynchronous contexts; Use async-safe scoped locking instead; this is an error in the Swift 6 language mode; this is an error in the Swift 6 language mode
228 |         }
229 | 
230 |         lock.lock()
    |              `- warning: instance method 'lock' is unavailable from asynchronous contexts; Use async-safe scoped locking instead; this is an error in the Swift 6 language mode; this is an error in the Swift 6 language mode
231 |         var report = CloseReport()
232 |         report.retainedTotal = retainedTotal

/tmp/packet-proof-2hdhyswn/tree/Sources/GorAVPlaybackCore/DecodedFrameLeaseBridge.swift:238:14: warning: instance method 'unlock' is unavailable from asynchronous contexts; Use async-safe scoped locking instead; this is an error in the Swift 6 language mode; this is an error in the Swift 6 language mode
236 |         report.undrainedDecoderReleases = inFlightDecoderReleases
237 |         latchedReport = report
238 |         lock.unlock()
    |              `- warning: instance method 'unlock' is unavailable from asynchronous contexts; Use async-safe scoped locking instead; this is an error in the Swift 6 language mode; this is an error in the Swift 6 language mode
239 |         return report
240 |     }

/tmp/packet-proof-2hdhyswn/tree/Sources/GorAVPlaybackCore/DecodedFrameLeaseBridge.swift:251:23: warning: instance method 'lock' is unavailable from asynchronous contexts; Use async-safe scoped locking instead; this is an error in the Swift 6 language mode; this is an error in the Swift 6 language mode
249 |         Task {
250 |             await decoder.releaseFrame(handle: handle, session: session)
251 |             self.lock.lock()
    |                       `- warning: instance method 'lock' is unavailable from asynchronous contexts; Use async-safe scoped locking instead; this is an error in the Swift 6 language mode; this is an error in the Swift 6 language mode
252 |             self.inFlightDecoderReleases -= 1
253 |             self.lock.unlock()

/tmp/packet-proof-2hdhyswn/tree/Sources/GorAVPlaybackCore/DecodedFrameLeaseBridge.swift:253:23: warning: instance method 'unlock' is unavailable from asynchronous contexts; Use async-safe scoped locking instead; this is an error in the Swift 6 language mode; this is an error in the Swift 6 language mode
251 |             self.lock.lock()
252 |             self.inFlightDecoderReleases -= 1
253 |             self.lock.unlock()
    |                       `- warning: instance method 'unlock' is unavailable from asynchronous contexts; Use async-safe scoped locking instead; this is an error in the Swift 6 language mode; this is an error in the Swift 6 language mode
254 |         }
255 |     }

/tmp/packet-proof-2hdhyswn/tree/Sources/GorAVPlaybackCore/CoreSeekDriver.swift:80:103: warning: code after 'return' will never be executed
 78 |         catch SeekRefusal.stale { return .admissionRefused(reason: .stale) }
 79 |         catch SeekRefusal.closed { return .admissionRefused(reason: .closed) }
 80 |         catch SeekRefusal.legacyRejected(let r) { return .admissionRefused(reason: .legacyRejected) ; _ = r }
    |                                                                                                       `- warning: code after 'return' will never be executed
 81 |         catch SeekRefusal.unsupported(let m) { return .admissionRefused(reason: .unsupported(m)) }
 82 |         catch { return .admissionRefused(reason: .unsupported("\(error)")) }
[59/72] Compiling GorAVPlaybackCore LabHLSPlaylist.swift
/tmp/packet-proof-2hdhyswn/tree/Sources/GorAVPlaybackCore/CoreSeekDriver.swift:84:14: warning: instance method 'lock' is unavailable from asynchronous contexts; Use async-safe scoped locking instead; this is an error in the Swift 6 language mode; this is an error in the Swift 6 language mode
 82 |         catch { return .admissionRefused(reason: .unsupported("\(error)")) }
 83 |         let adopted = txn.reservedRevision   // PINNED HANDSHAKE: adopt, never reserve separately
 84 |         lock.lock(); active = txn; lock.unlock()
    |              `- warning: instance method 'lock' is unavailable from asynchronous contexts; Use async-safe scoped locking instead; this is an error in the Swift 6 language mode; this is an error in the Swift 6 language mode
 85 |         defer { lock.lock(); active = nil; lock.unlock() }
 86 |         do { try txn.execute() }

/tmp/packet-proof-2hdhyswn/tree/Sources/GorAVPlaybackCore/CoreSeekDriver.swift:84:41: warning: instance method 'unlock' is unavailable from asynchronous contexts; Use async-safe scoped locking instead; this is an error in the Swift 6 language mode; this is an error in the Swift 6 language mode
 82 |         catch { return .admissionRefused(reason: .unsupported("\(error)")) }
 83 |         let adopted = txn.reservedRevision   // PINNED HANDSHAKE: adopt, never reserve separately
 84 |         lock.lock(); active = txn; lock.unlock()
    |                                         `- warning: instance method 'unlock' is unavailable from asynchronous contexts; Use async-safe scoped locking instead; this is an error in the Swift 6 language mode; this is an error in the Swift 6 language mode
 85 |         defer { lock.lock(); active = nil; lock.unlock() }
 86 |         do { try txn.execute() }

/tmp/packet-proof-2hdhyswn/tree/Sources/GorAVPlaybackCore/CoreSeekDriver.swift:85:22: warning: instance method 'lock' is unavailable from asynchronous contexts; Use async-safe scoped locking instead; this is an error in the Swift 6 language mode; this is an error in the Swift 6 language mode
 83 |         let adopted = txn.reservedRevision   // PINNED HANDSHAKE: adopt, never reserve separately
 84 |         lock.lock(); active = txn; lock.unlock()
 85 |         defer { lock.lock(); active = nil; lock.unlock() }
    |                      `- warning: instance method 'lock' is unavailable from asynchronous contexts; Use async-safe scoped locking instead; this is an error in the Swift 6 language mode; this is an error in the Swift 6 language mode
 86 |         do { try txn.execute() }
 87 |         catch {

/tmp/packet-proof-2hdhyswn/tree/Sources/GorAVPlaybackCore/CoreSeekDriver.swift:85:49: warning: instance method 'unlock' is unavailable from asynchronous contexts; Use async-safe scoped locking instead; this is an error in the Swift 6 language mode; this is an error in the Swift 6 language mode
 83 |         let adopted = txn.reservedRevision   // PINNED HANDSHAKE: adopt, never reserve separately
 84 |         lock.lock(); active = txn; lock.unlock()
 85 |         defer { lock.lock(); active = nil; lock.unlock() }
    |                                                 `- warning: instance method 'unlock' is unavailable from asynchronous contexts; Use async-safe scoped locking instead; this is an error in the Swift 6 language mode; this is an error in the Swift 6 language mode
 86 |         do { try txn.execute() }
 87 |         catch {

/tmp/packet-proof-2hdhyswn/tree/Sources/GorAVPlaybackCore/DecodedFrameLeaseBridge.swift:215:14: warning: instance method 'lock' is unavailable from asynchronous contexts; Use async-safe scoped locking instead; this is an error in the Swift 6 language mode; this is an error in the Swift 6 language mode
213 |     @discardableResult
214 |     public func close(drainBudgetNanoseconds: UInt64 = 2_000_000_000) async -> CloseReport {
215 |         lock.lock()
    |              `- warning: instance method 'lock' is unavailable from asynchronous contexts; Use async-safe scoped locking instead; this is an error in the Swift 6 language mode; this is an error in the Swift 6 language mode
216 |         if let report = latchedReport { lock.unlock(); return report }
217 |         lock.unlock()

/tmp/packet-proof-2hdhyswn/tree/Sources/GorAVPlaybackCore/DecodedFrameLeaseBridge.swift:216:46: warning: instance method 'unlock' is unavailable from asynchronous contexts; Use async-safe scoped locking instead; this is an error in the Swift 6 language mode; this is an error in the Swift 6 language mode
214 |     public func close(drainBudgetNanoseconds: UInt64 = 2_000_000_000) async -> CloseReport {
215 |         lock.lock()
216 |         if let report = latchedReport { lock.unlock(); return report }
    |                                              `- warning: instance method 'unlock' is unavailable from asynchronous contexts; Use async-safe scoped locking instead; this is an error in the Swift 6 language mode; this is an error in the Swift 6 language mode
217 |         lock.unlock()
218 | 

/tmp/packet-proof-2hdhyswn/tree/Sources/GorAVPlaybackCore/DecodedFrameLeaseBridge.swift:217:14: warning: instance method 'unlock' is unavailable from asynchronous contexts; Use async-safe scoped locking instead; this is an error in the Swift 6 language mode; this is an error in the Swift 6 language mode
215 |         lock.lock()
216 |         if let report = latchedReport { lock.unlock(); return report }
217 |         lock.unlock()
    |              `- warning: instance method 'unlock' is unavailable from asynchronous contexts; Use async-safe scoped locking instead; this is an error in the Swift 6 language mode; this is an error in the Swift 6 language mode
218 | 
219 |         store.close()

/tmp/packet-proof-2hdhyswn/tree/Sources/GorAVPlaybackCore/DecodedFrameLeaseBridge.swift:223:18: warning: instance method 'lock' is unavailable from asynchronous contexts; Use async-safe scoped locking instead; this is an error in the Swift 6 language mode; this is an error in the Swift 6 language mode
221 |         let deadline = DispatchTime.now().uptimeNanoseconds &+ drainBudgetNanoseconds
222 |         while true {
223 |             lock.lock()
    |                  `- warning: instance method 'lock' is unavailable from asynchronous contexts; Use async-safe scoped locking instead; this is an error in the Swift 6 language mode; this is an error in the Swift 6 language mode
224 |             let inFlight = inFlightDecoderReleases
225 |             lock.unlock()

/tmp/packet-proof-2hdhyswn/tree/Sources/GorAVPlaybackCore/DecodedFrameLeaseBridge.swift:225:18: warning: instance method 'unlock' is unavailable from asynchronous contexts; Use async-safe scoped locking instead; this is an error in the Swift 6 language mode; this is an error in the Swift 6 language mode
223 |             lock.lock()
224 |             let inFlight = inFlightDecoderReleases
225 |             lock.unlock()
    |                  `- warning: instance method 'unlock' is unavailable from asynchronous contexts; Use async-safe scoped locking instead; this is an error in the Swift 6 language mode; this is an error in the Swift 6 language mode
226 |             if inFlight == 0 || DispatchTime.now().uptimeNanoseconds >= deadline { break }
227 |             try? await Task.sleep(nanoseconds: 1_000_000)

/tmp/packet-proof-2hdhyswn/tree/Sources/GorAVPlaybackCore/DecodedFrameLeaseBridge.swift:230:14: warning: instance method 'lock' is unavailable from asynchronous contexts; Use async-safe scoped locking instead; this is an error in the Swift 6 language mode; this is an error in the Swift 6 language mode
228 |         }
229 | 
230 |         lock.lock()
    |              `- warning: instance method 'lock' is unavailable from asynchronous contexts; Use async-safe scoped locking instead; this is an error in the Swift 6 language mode; this is an error in the Swift 6 language mode
231 |         var report = CloseReport()
232 |         report.retainedTotal = retainedTotal

/tmp/packet-proof-2hdhyswn/tree/Sources/GorAVPlaybackCore/DecodedFrameLeaseBridge.swift:238:14: warning: instance method 'unlock' is unavailable from asynchronous contexts; Use async-safe scoped locking instead; this is an error in the Swift 6 language mode; this is an error in the Swift 6 language mode
236 |         report.undrainedDecoderReleases = inFlightDecoderReleases
237 |         latchedReport = report
238 |         lock.unlock()
    |              `- warning: instance method 'unlock' is unavailable from asynchronous contexts; Use async-safe scoped locking instead; this is an error in the Swift 6 language mode; this is an error in the Swift 6 language mode
239 |         return report
240 |     }

/tmp/packet-proof-2hdhyswn/tree/Sources/GorAVPlaybackCore/DecodedFrameLeaseBridge.swift:251:23: warning: instance method 'lock' is unavailable from asynchronous contexts; Use async-safe scoped locking instead; this is an error in the Swift 6 language mode; this is an error in the Swift 6 language mode
249 |         Task {
250 |             await decoder.releaseFrame(handle: handle, session: session)
251 |             self.lock.lock()
    |                       `- warning: instance method 'lock' is unavailable from asynchronous contexts; Use async-safe scoped locking instead; this is an error in the Swift 6 language mode; this is an error in the Swift 6 language mode
252 |             self.inFlightDecoderReleases -= 1
253 |             self.lock.unlock()

/tmp/packet-proof-2hdhyswn/tree/Sources/GorAVPlaybackCore/DecodedFrameLeaseBridge.swift:253:23: warning: instance method 'unlock' is unavailable from asynchronous contexts; Use async-safe scoped locking instead; this is an error in the Swift 6 language mode; this is an error in the Swift 6 language mode
251 |             self.lock.lock()
252 |             self.inFlightDecoderReleases -= 1
253 |             self.lock.unlock()
    |                       `- warning: instance method 'unlock' is unavailable from asynchronous contexts; Use async-safe scoped locking instead; this is an error in the Swift 6 language mode; this is an error in the Swift 6 language mode
254 |         }
255 |     }

/tmp/packet-proof-2hdhyswn/tree/Sources/GorAVPlaybackCore/CoreSeekDriver.swift:80:103: warning: code after 'return' will never be executed
 78 |         catch SeekRefusal.stale { return .admissionRefused(reason: .stale) }
 79 |         catch SeekRefusal.closed { return .admissionRefused(reason: .closed) }
 80 |         catch SeekRefusal.legacyRejected(let r) { return .admissionRefused(reason: .legacyRejected) ; _ = r }
    |                                                                                                       `- warning: code after 'return' will never be executed
 81 |         catch SeekRefusal.unsupported(let m) { return .admissionRefused(reason: .unsupported(m)) }
 82 |         catch { return .admissionRefused(reason: .unsupported("\(error)")) }
[60/72] Compiling GorAVPlaybackCore LabMarginOracle.swift
/tmp/packet-proof-2hdhyswn/tree/Sources/GorAVPlaybackCore/CoreSeekDriver.swift:84:14: warning: instance method 'lock' is unavailable from asynchronous contexts; Use async-safe scoped locking instead; this is an error in the Swift 6 language mode; this is an error in the Swift 6 language mode
 82 |         catch { return .admissionRefused(reason: .unsupported("\(error)")) }
 83 |         let adopted = txn.reservedRevision   // PINNED HANDSHAKE: adopt, never reserve separately
 84 |         lock.lock(); active = txn; lock.unlock()
    |              `- warning: instance method 'lock' is unavailable from asynchronous contexts; Use async-safe scoped locking instead; this is an error in the Swift 6 language mode; this is an error in the Swift 6 language mode
 85 |         defer { lock.lock(); active = nil; lock.unlock() }
 86 |         do { try txn.execute() }

/tmp/packet-proof-2hdhyswn/tree/Sources/GorAVPlaybackCore/CoreSeekDriver.swift:84:41: warning: instance method 'unlock' is unavailable from asynchronous contexts; Use async-safe scoped locking instead; this is an error in the Swift 6 language mode; this is an error in the Swift 6 language mode
 82 |         catch { return .admissionRefused(reason: .unsupported("\(error)")) }
 83 |         let adopted = txn.reservedRevision   // PINNED HANDSHAKE: adopt, never reserve separately
 84 |         lock.lock(); active = txn; lock.unlock()
    |                                         `- warning: instance method 'unlock' is unavailable from asynchronous contexts; Use async-safe scoped locking instead; this is an error in the Swift 6 language mode; this is an error in the Swift 6 language mode
 85 |         defer { lock.lock(); active = nil; lock.unlock() }
 86 |         do { try txn.execute() }

/tmp/packet-proof-2hdhyswn/tree/Sources/GorAVPlaybackCore/CoreSeekDriver.swift:85:22: warning: instance method 'lock' is unavailable from asynchronous contexts; Use async-safe scoped locking instead; this is an error in the Swift 6 language mode; this is an error in the Swift 6 language mode
 83 |         let adopted = txn.reservedRevision   // PINNED HANDSHAKE: adopt, never reserve separately
 84 |         lock.lock(); active = txn; lock.unlock()
 85 |         defer { lock.lock(); active = nil; lock.unlock() }
    |                      `- warning: instance method 'lock' is unavailable from asynchronous contexts; Use async-safe scoped locking instead; this is an error in the Swift 6 language mode; this is an error in the Swift 6 language mode
 86 |         do { try txn.execute() }
 87 |         catch {

/tmp/packet-proof-2hdhyswn/tree/Sources/GorAVPlaybackCore/CoreSeekDriver.swift:85:49: warning: instance method 'unlock' is unavailable from asynchronous contexts; Use async-safe scoped locking instead; this is an error in the Swift 6 language mode; this is an error in the Swift 6 language mode
 83 |         let adopted = txn.reservedRevision   // PINNED HANDSHAKE: adopt, never reserve separately
 84 |         lock.lock(); active = txn; lock.unlock()
 85 |         defer { lock.lock(); active = nil; lock.unlock() }
    |                                                 `- warning: instance method 'unlock' is unavailable from asynchronous contexts; Use async-safe scoped locking instead; this is an error in the Swift 6 language mode; this is an error in the Swift 6 language mode
 86 |         do { try txn.execute() }
 87 |         catch {

/tmp/packet-proof-2hdhyswn/tree/Sources/GorAVPlaybackCore/DecodedFrameLeaseBridge.swift:215:14: warning: instance method 'lock' is unavailable from asynchronous contexts; Use async-safe scoped locking instead; this is an error in the Swift 6 language mode; this is an error in the Swift 6 language mode
213 |     @discardableResult
214 |     public func close(drainBudgetNanoseconds: UInt64 = 2_000_000_000) async -> CloseReport {
215 |         lock.lock()
    |              `- warning: instance method 'lock' is unavailable from asynchronous contexts; Use async-safe scoped locking instead; this is an error in the Swift 6 language mode; this is an error in the Swift 6 language mode
216 |         if let report = latchedReport { lock.unlock(); return report }
217 |         lock.unlock()

/tmp/packet-proof-2hdhyswn/tree/Sources/GorAVPlaybackCore/DecodedFrameLeaseBridge.swift:216:46: warning: instance method 'unlock' is unavailable from asynchronous contexts; Use async-safe scoped locking instead; this is an error in the Swift 6 language mode; this is an error in the Swift 6 language mode
214 |     public func close(drainBudgetNanoseconds: UInt64 = 2_000_000_000) async -> CloseReport {
215 |         lock.lock()
216 |         if let report = latchedReport { lock.unlock(); return report }
    |                                              `- warning: instance method 'unlock' is unavailable from asynchronous contexts; Use async-safe scoped locking instead; this is an error in the Swift 6 language mode; this is an error in the Swift 6 language mode
217 |         lock.unlock()
218 | 

/tmp/packet-proof-2hdhyswn/tree/Sources/GorAVPlaybackCore/DecodedFrameLeaseBridge.swift:217:14: warning: instance method 'unlock' is unavailable from asynchronous contexts; Use async-safe scoped locking instead; this is an error in the Swift 6 language mode; this is an error in the Swift 6 language mode
215 |         lock.lock()
216 |         if let report = latchedReport { lock.unlock(); return report }
217 |         lock.unlock()
    |              `- warning: instance method 'unlock' is unavailable from asynchronous contexts; Use async-safe scoped locking instead; this is an error in the Swift 6 language mode; this is an error in the Swift 6 language mode
218 | 
219 |         store.close()

/tmp/packet-proof-2hdhyswn/tree/Sources/GorAVPlaybackCore/DecodedFrameLeaseBridge.swift:223:18: warning: instance method 'lock' is unavailable from asynchronous contexts; Use async-safe scoped locking instead; this is an error in the Swift 6 language mode; this is an error in the Swift 6 language mode
221 |         let deadline = DispatchTime.now().uptimeNanoseconds &+ drainBudgetNanoseconds
222 |         while true {
223 |             lock.lock()
    |                  `- warning: instance method 'lock' is unavailable from asynchronous contexts; Use async-safe scoped locking instead; this is an error in the Swift 6 language mode; this is an error in the Swift 6 language mode
224 |             let inFlight = inFlightDecoderReleases
225 |             lock.unlock()

/tmp/packet-proof-2hdhyswn/tree/Sources/GorAVPlaybackCore/DecodedFrameLeaseBridge.swift:225:18: warning: instance method 'unlock' is unavailable from asynchronous contexts; Use async-safe scoped locking instead; this is an error in the Swift 6 language mode; this is an error in the Swift 6 language mode
223 |             lock.lock()
224 |             let inFlight = inFlightDecoderReleases
225 |             lock.unlock()
    |                  `- warning: instance method 'unlock' is unavailable from asynchronous contexts; Use async-safe scoped locking instead; this is an error in the Swift 6 language mode; this is an error in the Swift 6 language mode
226 |             if inFlight == 0 || DispatchTime.now().uptimeNanoseconds >= deadline { break }
227 |             try? await Task.sleep(nanoseconds: 1_000_000)

/tmp/packet-proof-2hdhyswn/tree/Sources/GorAVPlaybackCore/DecodedFrameLeaseBridge.swift:230:14: warning: instance method 'lock' is unavailable from asynchronous contexts; Use async-safe scoped locking instead; this is an error in the Swift 6 language mode; this is an error in the Swift 6 language mode
228 |         }
229 | 
230 |         lock.lock()
    |              `- warning: instance method 'lock' is unavailable from asynchronous contexts; Use async-safe scoped locking instead; this is an error in the Swift 6 language mode; this is an error in the Swift 6 language mode
231 |         var report = CloseReport()
232 |         report.retainedTotal = retainedTotal

/tmp/packet-proof-2hdhyswn/tree/Sources/GorAVPlaybackCore/DecodedFrameLeaseBridge.swift:238:14: warning: instance method 'unlock' is unavailable from asynchronous contexts; Use async-safe scoped locking instead; this is an error in the Swift 6 language mode; this is an error in the Swift 6 language mode
236 |         report.undrainedDecoderReleases = inFlightDecoderReleases
237 |         latchedReport = report
238 |         lock.unlock()
    |              `- warning: instance method 'unlock' is unavailable from asynchronous contexts; Use async-safe scoped locking instead; this is an error in the Swift 6 language mode; this is an error in the Swift 6 language mode
239 |         return report
240 |     }

/tmp/packet-proof-2hdhyswn/tree/Sources/GorAVPlaybackCore/DecodedFrameLeaseBridge.swift:251:23: warning: instance method 'lock' is unavailable from asynchronous contexts; Use async-safe scoped locking instead; this is an error in the Swift 6 language mode; this is an error in the Swift 6 language mode
249 |         Task {
250 |             await decoder.releaseFrame(handle: handle, session: session)
251 |             self.lock.lock()
    |                       `- warning: instance method 'lock' is unavailable from asynchronous contexts; Use async-safe scoped locking instead; this is an error in the Swift 6 language mode; this is an error in the Swift 6 language mode
252 |             self.inFlightDecoderReleases -= 1
253 |             self.lock.unlock()

/tmp/packet-proof-2hdhyswn/tree/Sources/GorAVPlaybackCore/DecodedFrameLeaseBridge.swift:253:23: warning: instance method 'unlock' is unavailable from asynchronous contexts; Use async-safe scoped locking instead; this is an error in the Swift 6 language mode; this is an error in the Swift 6 language mode
251 |             self.lock.lock()
252 |             self.inFlightDecoderReleases -= 1
253 |             self.lock.unlock()
    |                       `- warning: instance method 'unlock' is unavailable from asynchronous contexts; Use async-safe scoped locking instead; this is an error in the Swift 6 language mode; this is an error in the Swift 6 language mode
254 |         }
255 |     }

/tmp/packet-proof-2hdhyswn/tree/Sources/GorAVPlaybackCore/CoreSeekDriver.swift:80:103: warning: code after 'return' will never be executed
 78 |         catch SeekRefusal.stale { return .admissionRefused(reason: .stale) }
 79 |         catch SeekRefusal.closed { return .admissionRefused(reason: .closed) }
 80 |         catch SeekRefusal.legacyRejected(let r) { return .admissionRefused(reason: .legacyRejected) ; _ = r }
    |                                                                                                       `- warning: code after 'return' will never be executed
 81 |         catch SeekRefusal.unsupported(let m) { return .admissionRefused(reason: .unsupported(m)) }
 82 |         catch { return .admissionRefused(reason: .unsupported("\(error)")) }
[61/72] Compiling GorAVPlaybackCore LabMusicMode.swift
/tmp/packet-proof-2hdhyswn/tree/Sources/GorAVPlaybackCore/CoreSeekDriver.swift:84:14: warning: instance method 'lock' is unavailable from asynchronous contexts; Use async-safe scoped locking instead; this is an error in the Swift 6 language mode; this is an error in the Swift 6 language mode
 82 |         catch { return .admissionRefused(reason: .unsupported("\(error)")) }
 83 |         let adopted = txn.reservedRevision   // PINNED HANDSHAKE: adopt, never reserve separately
 84 |         lock.lock(); active = txn; lock.unlock()
    |              `- warning: instance method 'lock' is unavailable from asynchronous contexts; Use async-safe scoped locking instead; this is an error in the Swift 6 language mode; this is an error in the Swift 6 language mode
 85 |         defer { lock.lock(); active = nil; lock.unlock() }
 86 |         do { try txn.execute() }

/tmp/packet-proof-2hdhyswn/tree/Sources/GorAVPlaybackCore/CoreSeekDriver.swift:84:41: warning: instance method 'unlock' is unavailable from asynchronous contexts; Use async-safe scoped locking instead; this is an error in the Swift 6 language mode; this is an error in the Swift 6 language mode
 82 |         catch { return .admissionRefused(reason: .unsupported("\(error)")) }
 83 |         let adopted = txn.reservedRevision   // PINNED HANDSHAKE: adopt, never reserve separately
 84 |         lock.lock(); active = txn; lock.unlock()
    |                                         `- warning: instance method 'unlock' is unavailable from asynchronous contexts; Use async-safe scoped locking instead; this is an error in the Swift 6 language mode; this is an error in the Swift 6 language mode
 85 |         defer { lock.lock(); active = nil; lock.unlock() }
 86 |         do { try txn.execute() }

/tmp/packet-proof-2hdhyswn/tree/Sources/GorAVPlaybackCore/CoreSeekDriver.swift:85:22: warning: instance method 'lock' is unavailable from asynchronous contexts; Use async-safe scoped locking instead; this is an error in the Swift 6 language mode; this is an error in the Swift 6 language mode
 83 |         let adopted = txn.reservedRevision   // PINNED HANDSHAKE: adopt, never reserve separately
 84 |         lock.lock(); active = txn; lock.unlock()
 85 |         defer { lock.lock(); active = nil; lock.unlock() }
    |                      `- warning: instance method 'lock' is unavailable from asynchronous contexts; Use async-safe scoped locking instead; this is an error in the Swift 6 language mode; this is an error in the Swift 6 language mode
 86 |         do { try txn.execute() }
 87 |         catch {

/tmp/packet-proof-2hdhyswn/tree/Sources/GorAVPlaybackCore/CoreSeekDriver.swift:85:49: warning: instance method 'unlock' is unavailable from asynchronous contexts; Use async-safe scoped locking instead; this is an error in the Swift 6 language mode; this is an error in the Swift 6 language mode
 83 |         let adopted = txn.reservedRevision   // PINNED HANDSHAKE: adopt, never reserve separately
 84 |         lock.lock(); active = txn; lock.unlock()
 85 |         defer { lock.lock(); active = nil; lock.unlock() }
    |                                                 `- warning: instance method 'unlock' is unavailable from asynchronous contexts; Use async-safe scoped locking instead; this is an error in the Swift 6 language mode; this is an error in the Swift 6 language mode
 86 |         do { try txn.execute() }
 87 |         catch {

/tmp/packet-proof-2hdhyswn/tree/Sources/GorAVPlaybackCore/DecodedFrameLeaseBridge.swift:215:14: warning: instance method 'lock' is unavailable from asynchronous contexts; Use async-safe scoped locking instead; this is an error in the Swift 6 language mode; this is an error in the Swift 6 language mode
213 |     @discardableResult
214 |     public func close(drainBudgetNanoseconds: UInt64 = 2_000_000_000) async -> CloseReport {
215 |         lock.lock()
    |              `- warning: instance method 'lock' is unavailable from asynchronous contexts; Use async-safe scoped locking instead; this is an error in the Swift 6 language mode; this is an error in the Swift 6 language mode
216 |         if let report = latchedReport { lock.unlock(); return report }
217 |         lock.unlock()

/tmp/packet-proof-2hdhyswn/tree/Sources/GorAVPlaybackCore/DecodedFrameLeaseBridge.swift:216:46: warning: instance method 'unlock' is unavailable from asynchronous contexts; Use async-safe scoped locking instead; this is an error in the Swift 6 language mode; this is an error in the Swift 6 language mode
214 |     public func close(drainBudgetNanoseconds: UInt64 = 2_000_000_000) async -> CloseReport {
215 |         lock.lock()
216 |         if let report = latchedReport { lock.unlock(); return report }
    |                                              `- warning: instance method 'unlock' is unavailable from asynchronous contexts; Use async-safe scoped locking instead; this is an error in the Swift 6 language mode; this is an error in the Swift 6 language mode
217 |         lock.unlock()
218 | 

/tmp/packet-proof-2hdhyswn/tree/Sources/GorAVPlaybackCore/DecodedFrameLeaseBridge.swift:217:14: warning: instance method 'unlock' is unavailable from asynchronous contexts; Use async-safe scoped locking instead; this is an error in the Swift 6 language mode; this is an error in the Swift 6 language mode
215 |         lock.lock()
216 |         if let report = latchedReport { lock.unlock(); return report }
217 |         lock.unlock()
    |              `- warning: instance method 'unlock' is unavailable from asynchronous contexts; Use async-safe scoped locking instead; this is an error in the Swift 6 language mode; this is an error in the Swift 6 language mode
218 | 
219 |         store.close()

/tmp/packet-proof-2hdhyswn/tree/Sources/GorAVPlaybackCore/DecodedFrameLeaseBridge.swift:223:18: warning: instance method 'lock' is unavailable from asynchronous contexts; Use async-safe scoped locking instead; this is an error in the Swift 6 language mode; this is an error in the Swift 6 language mode
221 |         let deadline = DispatchTime.now().uptimeNanoseconds &+ drainBudgetNanoseconds
222 |         while true {
223 |             lock.lock()
    |                  `- warning: instance method 'lock' is unavailable from asynchronous contexts; Use async-safe scoped locking instead; this is an error in the Swift 6 language mode; this is an error in the Swift 6 language mode
224 |             let inFlight = inFlightDecoderReleases
225 |             lock.unlock()

/tmp/packet-proof-2hdhyswn/tree/Sources/GorAVPlaybackCore/DecodedFrameLeaseBridge.swift:225:18: warning: instance method 'unlock' is unavailable from asynchronous contexts; Use async-safe scoped locking instead; this is an error in the Swift 6 language mode; this is an error in the Swift 6 language mode
223 |             lock.lock()
224 |             let inFlight = inFlightDecoderReleases
225 |             lock.unlock()
    |                  `- warning: instance method 'unlock' is unavailable from asynchronous contexts; Use async-safe scoped locking instead; this is an error in the Swift 6 language mode; this is an error in the Swift 6 language mode
226 |             if inFlight == 0 || DispatchTime.now().uptimeNanoseconds >= deadline { break }
227 |             try? await Task.sleep(nanoseconds: 1_000_000)

/tmp/packet-proof-2hdhyswn/tree/Sources/GorAVPlaybackCore/DecodedFrameLeaseBridge.swift:230:14: warning: instance method 'lock' is unavailable from asynchronous contexts; Use async-safe scoped locking instead; this is an error in the Swift 6 language mode; this is an error in the Swift 6 language mode
228 |         }
229 | 
230 |         lock.lock()
    |              `- warning: instance method 'lock' is unavailable from asynchronous contexts; Use async-safe scoped locking instead; this is an error in the Swift 6 language mode; this is an error in the Swift 6 language mode
231 |         var report = CloseReport()
232 |         report.retainedTotal = retainedTotal

/tmp/packet-proof-2hdhyswn/tree/Sources/GorAVPlaybackCore/DecodedFrameLeaseBridge.swift:238:14: warning: instance method 'unlock' is unavailable from asynchronous contexts; Use async-safe scoped locking instead; this is an error in the Swift 6 language mode; this is an error in the Swift 6 language mode
236 |         report.undrainedDecoderReleases = inFlightDecoderReleases
237 |         latchedReport = report
238 |         lock.unlock()
    |              `- warning: instance method 'unlock' is unavailable from asynchronous contexts; Use async-safe scoped locking instead; this is an error in the Swift 6 language mode; this is an error in the Swift 6 language mode
239 |         return report
240 |     }

/tmp/packet-proof-2hdhyswn/tree/Sources/GorAVPlaybackCore/DecodedFrameLeaseBridge.swift:251:23: warning: instance method 'lock' is unavailable from asynchronous contexts; Use async-safe scoped locking instead; this is an error in the Swift 6 language mode; this is an error in the Swift 6 language mode
249 |         Task {
250 |             await decoder.releaseFrame(handle: handle, session: session)
251 |             self.lock.lock()
    |                       `- warning: instance method 'lock' is unavailable from asynchronous contexts; Use async-safe scoped locking instead; this is an error in the Swift 6 language mode; this is an error in the Swift 6 language mode
252 |             self.inFlightDecoderReleases -= 1
253 |             self.lock.unlock()

/tmp/packet-proof-2hdhyswn/tree/Sources/GorAVPlaybackCore/DecodedFrameLeaseBridge.swift:253:23: warning: instance method 'unlock' is unavailable from asynchronous contexts; Use async-safe scoped locking instead; this is an error in the Swift 6 language mode; this is an error in the Swift 6 language mode
251 |             self.lock.lock()
252 |             self.inFlightDecoderReleases -= 1
253 |             self.lock.unlock()
    |                       `- warning: instance method 'unlock' is unavailable from asynchronous contexts; Use async-safe scoped locking instead; this is an error in the Swift 6 language mode; this is an error in the Swift 6 language mode
254 |         }
255 |     }

/tmp/packet-proof-2hdhyswn/tree/Sources/GorAVPlaybackCore/CoreSeekDriver.swift:80:103: warning: code after 'return' will never be executed
 78 |         catch SeekRefusal.stale { return .admissionRefused(reason: .stale) }
 79 |         catch SeekRefusal.closed { return .admissionRefused(reason: .closed) }
 80 |         catch SeekRefusal.legacyRejected(let r) { return .admissionRefused(reason: .legacyRejected) ; _ = r }
    |                                                                                                       `- warning: code after 'return' will never be executed
 81 |         catch SeekRefusal.unsupported(let m) { return .admissionRefused(reason: .unsupported(m)) }
 82 |         catch { return .admissionRefused(reason: .unsupported("\(error)")) }
[62/72] Compiling GorAVPlaybackCore LabPGSDecoder.swift
/tmp/packet-proof-2hdhyswn/tree/Sources/GorAVPlaybackCore/CoreSeekDriver.swift:84:14: warning: instance method 'lock' is unavailable from asynchronous contexts; Use async-safe scoped locking instead; this is an error in the Swift 6 language mode; this is an error in the Swift 6 language mode
 82 |         catch { return .admissionRefused(reason: .unsupported("\(error)")) }
 83 |         let adopted = txn.reservedRevision   // PINNED HANDSHAKE: adopt, never reserve separately
 84 |         lock.lock(); active = txn; lock.unlock()
    |              `- warning: instance method 'lock' is unavailable from asynchronous contexts; Use async-safe scoped locking instead; this is an error in the Swift 6 language mode; this is an error in the Swift 6 language mode
 85 |         defer { lock.lock(); active = nil; lock.unlock() }
 86 |         do { try txn.execute() }

/tmp/packet-proof-2hdhyswn/tree/Sources/GorAVPlaybackCore/CoreSeekDriver.swift:84:41: warning: instance method 'unlock' is unavailable from asynchronous contexts; Use async-safe scoped locking instead; this is an error in the Swift 6 language mode; this is an error in the Swift 6 language mode
 82 |         catch { return .admissionRefused(reason: .unsupported("\(error)")) }
 83 |         let adopted = txn.reservedRevision   // PINNED HANDSHAKE: adopt, never reserve separately
 84 |         lock.lock(); active = txn; lock.unlock()
    |                                         `- warning: instance method 'unlock' is unavailable from asynchronous contexts; Use async-safe scoped locking instead; this is an error in the Swift 6 language mode; this is an error in the Swift 6 language mode
 85 |         defer { lock.lock(); active = nil; lock.unlock() }
 86 |         do { try txn.execute() }

/tmp/packet-proof-2hdhyswn/tree/Sources/GorAVPlaybackCore/CoreSeekDriver.swift:85:22: warning: instance method 'lock' is unavailable from asynchronous contexts; Use async-safe scoped locking instead; this is an error in the Swift 6 language mode; this is an error in the Swift 6 language mode
 83 |         let adopted = txn.reservedRevision   // PINNED HANDSHAKE: adopt, never reserve separately
 84 |         lock.lock(); active = txn; lock.unlock()
 85 |         defer { lock.lock(); active = nil; lock.unlock() }
    |                      `- warning: instance method 'lock' is unavailable from asynchronous contexts; Use async-safe scoped locking instead; this is an error in the Swift 6 language mode; this is an error in the Swift 6 language mode
 86 |         do { try txn.execute() }
 87 |         catch {

/tmp/packet-proof-2hdhyswn/tree/Sources/GorAVPlaybackCore/CoreSeekDriver.swift:85:49: warning: instance method 'unlock' is unavailable from asynchronous contexts; Use async-safe scoped locking instead; this is an error in the Swift 6 language mode; this is an error in the Swift 6 language mode
 83 |         let adopted = txn.reservedRevision   // PINNED HANDSHAKE: adopt, never reserve separately
 84 |         lock.lock(); active = txn; lock.unlock()
 85 |         defer { lock.lock(); active = nil; lock.unlock() }
    |                                                 `- warning: instance method 'unlock' is unavailable from asynchronous contexts; Use async-safe scoped locking instead; this is an error in the Swift 6 language mode; this is an error in the Swift 6 language mode
 86 |         do { try txn.execute() }
 87 |         catch {

/tmp/packet-proof-2hdhyswn/tree/Sources/GorAVPlaybackCore/DecodedFrameLeaseBridge.swift:215:14: warning: instance method 'lock' is unavailable from asynchronous contexts; Use async-safe scoped locking instead; this is an error in the Swift 6 language mode; this is an error in the Swift 6 language mode
213 |     @discardableResult
214 |     public func close(drainBudgetNanoseconds: UInt64 = 2_000_000_000) async -> CloseReport {
215 |         lock.lock()
    |              `- warning: instance method 'lock' is unavailable from asynchronous contexts; Use async-safe scoped locking instead; this is an error in the Swift 6 language mode; this is an error in the Swift 6 language mode
216 |         if let report = latchedReport { lock.unlock(); return report }
217 |         lock.unlock()

/tmp/packet-proof-2hdhyswn/tree/Sources/GorAVPlaybackCore/DecodedFrameLeaseBridge.swift:216:46: warning: instance method 'unlock' is unavailable from asynchronous contexts; Use async-safe scoped locking instead; this is an error in the Swift 6 language mode; this is an error in the Swift 6 language mode
214 |     public func close(drainBudgetNanoseconds: UInt64 = 2_000_000_000) async -> CloseReport {
215 |         lock.lock()
216 |         if let report = latchedReport { lock.unlock(); return report }
    |                                              `- warning: instance method 'unlock' is unavailable from asynchronous contexts; Use async-safe scoped locking instead; this is an error in the Swift 6 language mode; this is an error in the Swift 6 language mode
217 |         lock.unlock()
218 | 

/tmp/packet-proof-2hdhyswn/tree/Sources/GorAVPlaybackCore/DecodedFrameLeaseBridge.swift:217:14: warning: instance method 'unlock' is unavailable from asynchronous contexts; Use async-safe scoped locking instead; this is an error in the Swift 6 language mode; this is an error in the Swift 6 language mode
215 |         lock.lock()
216 |         if let report = latchedReport { lock.unlock(); return report }
217 |         lock.unlock()
    |              `- warning: instance method 'unlock' is unavailable from asynchronous contexts; Use async-safe scoped locking instead; this is an error in the Swift 6 language mode; this is an error in the Swift 6 language mode
218 | 
219 |         store.close()

/tmp/packet-proof-2hdhyswn/tree/Sources/GorAVPlaybackCore/DecodedFrameLeaseBridge.swift:223:18: warning: instance method 'lock' is unavailable from asynchronous contexts; Use async-safe scoped locking instead; this is an error in the Swift 6 language mode; this is an error in the Swift 6 language mode
221 |         let deadline = DispatchTime.now().uptimeNanoseconds &+ drainBudgetNanoseconds
222 |         while true {
223 |             lock.lock()
    |                  `- warning: instance method 'lock' is unavailable from asynchronous contexts; Use async-safe scoped locking instead; this is an error in the Swift 6 language mode; this is an error in the Swift 6 language mode
224 |             let inFlight = inFlightDecoderReleases
225 |             lock.unlock()

/tmp/packet-proof-2hdhyswn/tree/Sources/GorAVPlaybackCore/DecodedFrameLeaseBridge.swift:225:18: warning: instance method 'unlock' is unavailable from asynchronous contexts; Use async-safe scoped locking instead; this is an error in the Swift 6 language mode; this is an error in the Swift 6 language mode
223 |             lock.lock()
224 |             let inFlight = inFlightDecoderReleases
225 |             lock.unlock()
    |                  `- warning: instance method 'unlock' is unavailable from asynchronous contexts; Use async-safe scoped locking instead; this is an error in the Swift 6 language mode; this is an error in the Swift 6 language mode
226 |             if inFlight == 0 || DispatchTime.now().uptimeNanoseconds >= deadline { break }
227 |             try? await Task.sleep(nanoseconds: 1_000_000)

/tmp/packet-proof-2hdhyswn/tree/Sources/GorAVPlaybackCore/DecodedFrameLeaseBridge.swift:230:14: warning: instance method 'lock' is unavailable from asynchronous contexts; Use async-safe scoped locking instead; this is an error in the Swift 6 language mode; this is an error in the Swift 6 language mode
228 |         }
229 | 
230 |         lock.lock()
    |              `- warning: instance method 'lock' is unavailable from asynchronous contexts; Use async-safe scoped locking instead; this is an error in the Swift 6 language mode; this is an error in the Swift 6 language mode
231 |         var report = CloseReport()
232 |         report.retainedTotal = retainedTotal

/tmp/packet-proof-2hdhyswn/tree/Sources/GorAVPlaybackCore/DecodedFrameLeaseBridge.swift:238:14: warning: instance method 'unlock' is unavailable from asynchronous contexts; Use async-safe scoped locking instead; this is an error in the Swift 6 language mode; this is an error in the Swift 6 language mode
236 |         report.undrainedDecoderReleases = inFlightDecoderReleases
237 |         latchedReport = report
238 |         lock.unlock()
    |              `- warning: instance method 'unlock' is unavailable from asynchronous contexts; Use async-safe scoped locking instead; this is an error in the Swift 6 language mode; this is an error in the Swift 6 language mode
239 |         return report
240 |     }

/tmp/packet-proof-2hdhyswn/tree/Sources/GorAVPlaybackCore/DecodedFrameLeaseBridge.swift:251:23: warning: instance method 'lock' is unavailable from asynchronous contexts; Use async-safe scoped locking instead; this is an error in the Swift 6 language mode; this is an error in the Swift 6 language mode
249 |         Task {
250 |             await decoder.releaseFrame(handle: handle, session: session)
251 |             self.lock.lock()
    |                       `- warning: instance method 'lock' is unavailable from asynchronous contexts; Use async-safe scoped locking instead; this is an error in the Swift 6 language mode; this is an error in the Swift 6 language mode
252 |             self.inFlightDecoderReleases -= 1
253 |             self.lock.unlock()

/tmp/packet-proof-2hdhyswn/tree/Sources/GorAVPlaybackCore/DecodedFrameLeaseBridge.swift:253:23: warning: instance method 'unlock' is unavailable from asynchronous contexts; Use async-safe scoped locking instead; this is an error in the Swift 6 language mode; this is an error in the Swift 6 language mode
251 |             self.lock.lock()
252 |             self.inFlightDecoderReleases -= 1
253 |             self.lock.unlock()
    |                       `- warning: instance method 'unlock' is unavailable from asynchronous contexts; Use async-safe scoped locking instead; this is an error in the Swift 6 language mode; this is an error in the Swift 6 language mode
254 |         }
255 |     }

/tmp/packet-proof-2hdhyswn/tree/Sources/GorAVPlaybackCore/CoreSeekDriver.swift:80:103: warning: code after 'return' will never be executed
 78 |         catch SeekRefusal.stale { return .admissionRefused(reason: .stale) }
 79 |         catch SeekRefusal.closed { return .admissionRefused(reason: .closed) }
 80 |         catch SeekRefusal.legacyRejected(let r) { return .admissionRefused(reason: .legacyRejected) ; _ = r }
    |                                                                                                       `- warning: code after 'return' will never be executed
 81 |         catch SeekRefusal.unsupported(let m) { return .admissionRefused(reason: .unsupported(m)) }
 82 |         catch { return .admissionRefused(reason: .unsupported("\(error)")) }
[63/72] Compiling GorAVPlaybackCore LabPTSDuration.swift
/tmp/packet-proof-2hdhyswn/tree/Sources/GorAVPlaybackCore/CoreSeekDriver.swift:84:14: warning: instance method 'lock' is unavailable from asynchronous contexts; Use async-safe scoped locking instead; this is an error in the Swift 6 language mode; this is an error in the Swift 6 language mode
 82 |         catch { return .admissionRefused(reason: .unsupported("\(error)")) }
 83 |         let adopted = txn.reservedRevision   // PINNED HANDSHAKE: adopt, never reserve separately
 84 |         lock.lock(); active = txn; lock.unlock()
    |              `- warning: instance method 'lock' is unavailable from asynchronous contexts; Use async-safe scoped locking instead; this is an error in the Swift 6 language mode; this is an error in the Swift 6 language mode
 85 |         defer { lock.lock(); active = nil; lock.unlock() }
 86 |         do { try txn.execute() }

/tmp/packet-proof-2hdhyswn/tree/Sources/GorAVPlaybackCore/CoreSeekDriver.swift:84:41: warning: instance method 'unlock' is unavailable from asynchronous contexts; Use async-safe scoped locking instead; this is an error in the Swift 6 language mode; this is an error in the Swift 6 language mode
 82 |         catch { return .admissionRefused(reason: .unsupported("\(error)")) }
 83 |         let adopted = txn.reservedRevision   // PINNED HANDSHAKE: adopt, never reserve separately
 84 |         lock.lock(); active = txn; lock.unlock()
    |                                         `- warning: instance method 'unlock' is unavailable from asynchronous contexts; Use async-safe scoped locking instead; this is an error in the Swift 6 language mode; this is an error in the Swift 6 language mode
 85 |         defer { lock.lock(); active = nil; lock.unlock() }
 86 |         do { try txn.execute() }

/tmp/packet-proof-2hdhyswn/tree/Sources/GorAVPlaybackCore/CoreSeekDriver.swift:85:22: warning: instance method 'lock' is unavailable from asynchronous contexts; Use async-safe scoped locking instead; this is an error in the Swift 6 language mode; this is an error in the Swift 6 language mode
 83 |         let adopted = txn.reservedRevision   // PINNED HANDSHAKE: adopt, never reserve separately
 84 |         lock.lock(); active = txn; lock.unlock()
 85 |         defer { lock.lock(); active = nil; lock.unlock() }
    |                      `- warning: instance method 'lock' is unavailable from asynchronous contexts; Use async-safe scoped locking instead; this is an error in the Swift 6 language mode; this is an error in the Swift 6 language mode
 86 |         do { try txn.execute() }
 87 |         catch {

/tmp/packet-proof-2hdhyswn/tree/Sources/GorAVPlaybackCore/CoreSeekDriver.swift:85:49: warning: instance method 'unlock' is unavailable from asynchronous contexts; Use async-safe scoped locking instead; this is an error in the Swift 6 language mode; this is an error in the Swift 6 language mode
 83 |         let adopted = txn.reservedRevision   // PINNED HANDSHAKE: adopt, never reserve separately
 84 |         lock.lock(); active = txn; lock.unlock()
 85 |         defer { lock.lock(); active = nil; lock.unlock() }
    |                                                 `- warning: instance method 'unlock' is unavailable from asynchronous contexts; Use async-safe scoped locking instead; this is an error in the Swift 6 language mode; this is an error in the Swift 6 language mode
 86 |         do { try txn.execute() }
 87 |         catch {

/tmp/packet-proof-2hdhyswn/tree/Sources/GorAVPlaybackCore/DecodedFrameLeaseBridge.swift:215:14: warning: instance method 'lock' is unavailable from asynchronous contexts; Use async-safe scoped locking instead; this is an error in the Swift 6 language mode; this is an error in the Swift 6 language mode
213 |     @discardableResult
214 |     public func close(drainBudgetNanoseconds: UInt64 = 2_000_000_000) async -> CloseReport {
215 |         lock.lock()
    |              `- warning: instance method 'lock' is unavailable from asynchronous contexts; Use async-safe scoped locking instead; this is an error in the Swift 6 language mode; this is an error in the Swift 6 language mode
216 |         if let report = latchedReport { lock.unlock(); return report }
217 |         lock.unlock()

/tmp/packet-proof-2hdhyswn/tree/Sources/GorAVPlaybackCore/DecodedFrameLeaseBridge.swift:216:46: warning: instance method 'unlock' is unavailable from asynchronous contexts; Use async-safe scoped locking instead; this is an error in the Swift 6 language mode; this is an error in the Swift 6 language mode
214 |     public func close(drainBudgetNanoseconds: UInt64 = 2_000_000_000) async -> CloseReport {
215 |         lock.lock()
216 |         if let report = latchedReport { lock.unlock(); return report }
    |                                              `- warning: instance method 'unlock' is unavailable from asynchronous contexts; Use async-safe scoped locking instead; this is an error in the Swift 6 language mode; this is an error in the Swift 6 language mode
217 |         lock.unlock()
218 | 

/tmp/packet-proof-2hdhyswn/tree/Sources/GorAVPlaybackCore/DecodedFrameLeaseBridge.swift:217:14: warning: instance method 'unlock' is unavailable from asynchronous contexts; Use async-safe scoped locking instead; this is an error in the Swift 6 language mode; this is an error in the Swift 6 language mode
215 |         lock.lock()
216 |         if let report = latchedReport { lock.unlock(); return report }
217 |         lock.unlock()
    |              `- warning: instance method 'unlock' is unavailable from asynchronous contexts; Use async-safe scoped locking instead; this is an error in the Swift 6 language mode; this is an error in the Swift 6 language mode
218 | 
219 |         store.close()

/tmp/packet-proof-2hdhyswn/tree/Sources/GorAVPlaybackCore/DecodedFrameLeaseBridge.swift:223:18: warning: instance method 'lock' is unavailable from asynchronous contexts; Use async-safe scoped locking instead; this is an error in the Swift 6 language mode; this is an error in the Swift 6 language mode
221 |         let deadline = DispatchTime.now().uptimeNanoseconds &+ drainBudgetNanoseconds
222 |         while true {
223 |             lock.lock()
    |                  `- warning: instance method 'lock' is unavailable from asynchronous contexts; Use async-safe scoped locking instead; this is an error in the Swift 6 language mode; this is an error in the Swift 6 language mode
224 |             let inFlight = inFlightDecoderReleases
225 |             lock.unlock()

/tmp/packet-proof-2hdhyswn/tree/Sources/GorAVPlaybackCore/DecodedFrameLeaseBridge.swift:225:18: warning: instance method 'unlock' is unavailable from asynchronous contexts; Use async-safe scoped locking instead; this is an error in the Swift 6 language mode; this is an error in the Swift 6 language mode
223 |             lock.lock()
224 |             let inFlight = inFlightDecoderReleases
225 |             lock.unlock()
    |                  `- warning: instance method 'unlock' is unavailable from asynchronous contexts; Use async-safe scoped locking instead; this is an error in the Swift 6 language mode; this is an error in the Swift 6 language mode
226 |             if inFlight == 0 || DispatchTime.now().uptimeNanoseconds >= deadline { break }
227 |             try? await Task.sleep(nanoseconds: 1_000_000)

/tmp/packet-proof-2hdhyswn/tree/Sources/GorAVPlaybackCore/DecodedFrameLeaseBridge.swift:230:14: warning: instance method 'lock' is unavailable from asynchronous contexts; Use async-safe scoped locking instead; this is an error in the Swift 6 language mode; this is an error in the Swift 6 language mode
228 |         }
229 | 
230 |         lock.lock()
    |              `- warning: instance method 'lock' is unavailable from asynchronous contexts; Use async-safe scoped locking instead; this is an error in the Swift 6 language mode; this is an error in the Swift 6 language mode
231 |         var report = CloseReport()
232 |         report.retainedTotal = retainedTotal

/tmp/packet-proof-2hdhyswn/tree/Sources/GorAVPlaybackCore/DecodedFrameLeaseBridge.swift:238:14: warning: instance method 'unlock' is unavailable from asynchronous contexts; Use async-safe scoped locking instead; this is an error in the Swift 6 language mode; this is an error in the Swift 6 language mode
236 |         report.undrainedDecoderReleases = inFlightDecoderReleases
237 |         latchedReport = report
238 |         lock.unlock()
    |              `- warning: instance method 'unlock' is unavailable from asynchronous contexts; Use async-safe scoped locking instead; this is an error in the Swift 6 language mode; this is an error in the Swift 6 language mode
239 |         return report
240 |     }

/tmp/packet-proof-2hdhyswn/tree/Sources/GorAVPlaybackCore/DecodedFrameLeaseBridge.swift:251:23: warning: instance method 'lock' is unavailable from asynchronous contexts; Use async-safe scoped locking instead; this is an error in the Swift 6 language mode; this is an error in the Swift 6 language mode
249 |         Task {
250 |             await decoder.releaseFrame(handle: handle, session: session)
251 |             self.lock.lock()
    |                       `- warning: instance method 'lock' is unavailable from asynchronous contexts; Use async-safe scoped locking instead; this is an error in the Swift 6 language mode; this is an error in the Swift 6 language mode
252 |             self.inFlightDecoderReleases -= 1
253 |             self.lock.unlock()

/tmp/packet-proof-2hdhyswn/tree/Sources/GorAVPlaybackCore/DecodedFrameLeaseBridge.swift:253:23: warning: instance method 'unlock' is unavailable from asynchronous contexts; Use async-safe scoped locking instead; this is an error in the Swift 6 language mode; this is an error in the Swift 6 language mode
251 |             self.lock.lock()
252 |             self.inFlightDecoderReleases -= 1
253 |             self.lock.unlock()
    |                       `- warning: instance method 'unlock' is unavailable from asynchronous contexts; Use async-safe scoped locking instead; this is an error in the Swift 6 language mode; this is an error in the Swift 6 language mode
254 |         }
255 |     }

/tmp/packet-proof-2hdhyswn/tree/Sources/GorAVPlaybackCore/CoreSeekDriver.swift:80:103: warning: code after 'return' will never be executed
 78 |         catch SeekRefusal.stale { return .admissionRefused(reason: .stale) }
 79 |         catch SeekRefusal.closed { return .admissionRefused(reason: .closed) }
 80 |         catch SeekRefusal.legacyRejected(let r) { return .admissionRefused(reason: .legacyRejected) ; _ = r }
    |                                                                                                       `- warning: code after 'return' will never be executed
 81 |         catch SeekRefusal.unsupported(let m) { return .admissionRefused(reason: .unsupported(m)) }
 82 |         catch { return .admissionRefused(reason: .unsupported("\(error)")) }
[64/72] Compiling GorAVPlaybackCore LabStereoResolver.swift
/tmp/packet-proof-2hdhyswn/tree/Sources/GorAVPlaybackCore/CoreSeekDriver.swift:84:14: warning: instance method 'lock' is unavailable from asynchronous contexts; Use async-safe scoped locking instead; this is an error in the Swift 6 language mode; this is an error in the Swift 6 language mode
 82 |         catch { return .admissionRefused(reason: .unsupported("\(error)")) }
 83 |         let adopted = txn.reservedRevision   // PINNED HANDSHAKE: adopt, never reserve separately
 84 |         lock.lock(); active = txn; lock.unlock()
    |              `- warning: instance method 'lock' is unavailable from asynchronous contexts; Use async-safe scoped locking instead; this is an error in the Swift 6 language mode; this is an error in the Swift 6 language mode
 85 |         defer { lock.lock(); active = nil; lock.unlock() }
 86 |         do { try txn.execute() }

/tmp/packet-proof-2hdhyswn/tree/Sources/GorAVPlaybackCore/CoreSeekDriver.swift:84:41: warning: instance method 'unlock' is unavailable from asynchronous contexts; Use async-safe scoped locking instead; this is an error in the Swift 6 language mode; this is an error in the Swift 6 language mode
 82 |         catch { return .admissionRefused(reason: .unsupported("\(error)")) }
 83 |         let adopted = txn.reservedRevision   // PINNED HANDSHAKE: adopt, never reserve separately
 84 |         lock.lock(); active = txn; lock.unlock()
    |                                         `- warning: instance method 'unlock' is unavailable from asynchronous contexts; Use async-safe scoped locking instead; this is an error in the Swift 6 language mode; this is an error in the Swift 6 language mode
 85 |         defer { lock.lock(); active = nil; lock.unlock() }
 86 |         do { try txn.execute() }

/tmp/packet-proof-2hdhyswn/tree/Sources/GorAVPlaybackCore/CoreSeekDriver.swift:85:22: warning: instance method 'lock' is unavailable from asynchronous contexts; Use async-safe scoped locking instead; this is an error in the Swift 6 language mode; this is an error in the Swift 6 language mode
 83 |         let adopted = txn.reservedRevision   // PINNED HANDSHAKE: adopt, never reserve separately
 84 |         lock.lock(); active = txn; lock.unlock()
 85 |         defer { lock.lock(); active = nil; lock.unlock() }
    |                      `- warning: instance method 'lock' is unavailable from asynchronous contexts; Use async-safe scoped locking instead; this is an error in the Swift 6 language mode; this is an error in the Swift 6 language mode
 86 |         do { try txn.execute() }
 87 |         catch {

/tmp/packet-proof-2hdhyswn/tree/Sources/GorAVPlaybackCore/CoreSeekDriver.swift:85:49: warning: instance method 'unlock' is unavailable from asynchronous contexts; Use async-safe scoped locking instead; this is an error in the Swift 6 language mode; this is an error in the Swift 6 language mode
 83 |         let adopted = txn.reservedRevision   // PINNED HANDSHAKE: adopt, never reserve separately
 84 |         lock.lock(); active = txn; lock.unlock()
 85 |         defer { lock.lock(); active = nil; lock.unlock() }
    |                                                 `- warning: instance method 'unlock' is unavailable from asynchronous contexts; Use async-safe scoped locking instead; this is an error in the Swift 6 language mode; this is an error in the Swift 6 language mode
 86 |         do { try txn.execute() }
 87 |         catch {

/tmp/packet-proof-2hdhyswn/tree/Sources/GorAVPlaybackCore/DecodedFrameLeaseBridge.swift:215:14: warning: instance method 'lock' is unavailable from asynchronous contexts; Use async-safe scoped locking instead; this is an error in the Swift 6 language mode; this is an error in the Swift 6 language mode
213 |     @discardableResult
214 |     public func close(drainBudgetNanoseconds: UInt64 = 2_000_000_000) async -> CloseReport {
215 |         lock.lock()
    |              `- warning: instance method 'lock' is unavailable from asynchronous contexts; Use async-safe scoped locking instead; this is an error in the Swift 6 language mode; this is an error in the Swift 6 language mode
216 |         if let report = latchedReport { lock.unlock(); return report }
217 |         lock.unlock()

/tmp/packet-proof-2hdhyswn/tree/Sources/GorAVPlaybackCore/DecodedFrameLeaseBridge.swift:216:46: warning: instance method 'unlock' is unavailable from asynchronous contexts; Use async-safe scoped locking instead; this is an error in the Swift 6 language mode; this is an error in the Swift 6 language mode
214 |     public func close(drainBudgetNanoseconds: UInt64 = 2_000_000_000) async -> CloseReport {
215 |         lock.lock()
216 |         if let report = latchedReport { lock.unlock(); return report }
    |                                              `- warning: instance method 'unlock' is unavailable from asynchronous contexts; Use async-safe scoped locking instead; this is an error in the Swift 6 language mode; this is an error in the Swift 6 language mode
217 |         lock.unlock()
218 | 

/tmp/packet-proof-2hdhyswn/tree/Sources/GorAVPlaybackCore/DecodedFrameLeaseBridge.swift:217:14: warning: instance method 'unlock' is unavailable from asynchronous contexts; Use async-safe scoped locking instead; this is an error in the Swift 6 language mode; this is an error in the Swift 6 language mode
215 |         lock.lock()
216 |         if let report = latchedReport { lock.unlock(); return report }
217 |         lock.unlock()
    |              `- warning: instance method 'unlock' is unavailable from asynchronous contexts; Use async-safe scoped locking instead; this is an error in the Swift 6 language mode; this is an error in the Swift 6 language mode
218 | 
219 |         store.close()

/tmp/packet-proof-2hdhyswn/tree/Sources/GorAVPlaybackCore/DecodedFrameLeaseBridge.swift:223:18: warning: instance method 'lock' is unavailable from asynchronous contexts; Use async-safe scoped locking instead; this is an error in the Swift 6 language mode; this is an error in the Swift 6 language mode
221 |         let deadline = DispatchTime.now().uptimeNanoseconds &+ drainBudgetNanoseconds
222 |         while true {
223 |             lock.lock()
    |                  `- warning: instance method 'lock' is unavailable from asynchronous contexts; Use async-safe scoped locking instead; this is an error in the Swift 6 language mode; this is an error in the Swift 6 language mode
224 |             let inFlight = inFlightDecoderReleases
225 |             lock.unlock()

/tmp/packet-proof-2hdhyswn/tree/Sources/GorAVPlaybackCore/DecodedFrameLeaseBridge.swift:225:18: warning: instance method 'unlock' is unavailable from asynchronous contexts; Use async-safe scoped locking instead; this is an error in the Swift 6 language mode; this is an error in the Swift 6 language mode
223 |             lock.lock()
224 |             let inFlight = inFlightDecoderReleases
225 |             lock.unlock()
    |                  `- warning: instance method 'unlock' is unavailable from asynchronous contexts; Use async-safe scoped locking instead; this is an error in the Swift 6 language mode; this is an error in the Swift 6 language mode
226 |             if inFlight == 0 || DispatchTime.now().uptimeNanoseconds >= deadline { break }
227 |             try? await Task.sleep(nanoseconds: 1_000_000)

/tmp/packet-proof-2hdhyswn/tree/Sources/GorAVPlaybackCore/DecodedFrameLeaseBridge.swift:230:14: warning: instance method 'lock' is unavailable from asynchronous contexts; Use async-safe scoped locking instead; this is an error in the Swift 6 language mode; this is an error in the Swift 6 language mode
228 |         }
229 | 
230 |         lock.lock()
    |              `- warning: instance method 'lock' is unavailable from asynchronous contexts; Use async-safe scoped locking instead; this is an error in the Swift 6 language mode; this is an error in the Swift 6 language mode
231 |         var report = CloseReport()
232 |         report.retainedTotal = retainedTotal

/tmp/packet-proof-2hdhyswn/tree/Sources/GorAVPlaybackCore/DecodedFrameLeaseBridge.swift:238:14: warning: instance method 'unlock' is unavailable from asynchronous contexts; Use async-safe scoped locking instead; this is an error in the Swift 6 language mode; this is an error in the Swift 6 language mode
236 |         report.undrainedDecoderReleases = inFlightDecoderReleases
237 |         latchedReport = report
238 |         lock.unlock()
    |              `- warning: instance method 'unlock' is unavailable from asynchronous contexts; Use async-safe scoped locking instead; this is an error in the Swift 6 language mode; this is an error in the Swift 6 language mode
239 |         return report
240 |     }

/tmp/packet-proof-2hdhyswn/tree/Sources/GorAVPlaybackCore/DecodedFrameLeaseBridge.swift:251:23: warning: instance method 'lock' is unavailable from asynchronous contexts; Use async-safe scoped locking instead; this is an error in the Swift 6 language mode; this is an error in the Swift 6 language mode
249 |         Task {
250 |             await decoder.releaseFrame(handle: handle, session: session)
251 |             self.lock.lock()
    |                       `- warning: instance method 'lock' is unavailable from asynchronous contexts; Use async-safe scoped locking instead; this is an error in the Swift 6 language mode; this is an error in the Swift 6 language mode
252 |             self.inFlightDecoderReleases -= 1
253 |             self.lock.unlock()

/tmp/packet-proof-2hdhyswn/tree/Sources/GorAVPlaybackCore/DecodedFrameLeaseBridge.swift:253:23: warning: instance method 'unlock' is unavailable from asynchronous contexts; Use async-safe scoped locking instead; this is an error in the Swift 6 language mode; this is an error in the Swift 6 language mode
251 |             self.lock.lock()
252 |             self.inFlightDecoderReleases -= 1
253 |             self.lock.unlock()
    |                       `- warning: instance method 'unlock' is unavailable from asynchronous contexts; Use async-safe scoped locking instead; this is an error in the Swift 6 language mode; this is an error in the Swift 6 language mode
254 |         }
255 |     }

/tmp/packet-proof-2hdhyswn/tree/Sources/GorAVPlaybackCore/CoreSeekDriver.swift:80:103: warning: code after 'return' will never be executed
 78 |         catch SeekRefusal.stale { return .admissionRefused(reason: .stale) }
 79 |         catch SeekRefusal.closed { return .admissionRefused(reason: .closed) }
 80 |         catch SeekRefusal.legacyRejected(let r) { return .admissionRefused(reason: .legacyRejected) ; _ = r }
    |                                                                                                       `- warning: code after 'return' will never be executed
 81 |         catch SeekRefusal.unsupported(let m) { return .admissionRefused(reason: .unsupported(m)) }
 82 |         catch { return .admissionRefused(reason: .unsupported("\(error)")) }
[65/72] Compiling GorAVPlaybackCore LabSwrConverter.swift
/tmp/packet-proof-2hdhyswn/tree/Sources/GorAVPlaybackCore/CoreSeekDriver.swift:84:14: warning: instance method 'lock' is unavailable from asynchronous contexts; Use async-safe scoped locking instead; this is an error in the Swift 6 language mode; this is an error in the Swift 6 language mode
 82 |         catch { return .admissionRefused(reason: .unsupported("\(error)")) }
 83 |         let adopted = txn.reservedRevision   // PINNED HANDSHAKE: adopt, never reserve separately
 84 |         lock.lock(); active = txn; lock.unlock()
    |              `- warning: instance method 'lock' is unavailable from asynchronous contexts; Use async-safe scoped locking instead; this is an error in the Swift 6 language mode; this is an error in the Swift 6 language mode
 85 |         defer { lock.lock(); active = nil; lock.unlock() }
 86 |         do { try txn.execute() }

/tmp/packet-proof-2hdhyswn/tree/Sources/GorAVPlaybackCore/CoreSeekDriver.swift:84:41: warning: instance method 'unlock' is unavailable from asynchronous contexts; Use async-safe scoped locking instead; this is an error in the Swift 6 language mode; this is an error in the Swift 6 language mode
 82 |         catch { return .admissionRefused(reason: .unsupported("\(error)")) }
 83 |         let adopted = txn.reservedRevision   // PINNED HANDSHAKE: adopt, never reserve separately
 84 |         lock.lock(); active = txn; lock.unlock()
    |                                         `- warning: instance method 'unlock' is unavailable from asynchronous contexts; Use async-safe scoped locking instead; this is an error in the Swift 6 language mode; this is an error in the Swift 6 language mode
 85 |         defer { lock.lock(); active = nil; lock.unlock() }
 86 |         do { try txn.execute() }

/tmp/packet-proof-2hdhyswn/tree/Sources/GorAVPlaybackCore/CoreSeekDriver.swift:85:22: warning: instance method 'lock' is unavailable from asynchronous contexts; Use async-safe scoped locking instead; this is an error in the Swift 6 language mode; this is an error in the Swift 6 language mode
 83 |         let adopted = txn.reservedRevision   // PINNED HANDSHAKE: adopt, never reserve separately
 84 |         lock.lock(); active = txn; lock.unlock()
 85 |         defer { lock.lock(); active = nil; lock.unlock() }
    |                      `- warning: instance method 'lock' is unavailable from asynchronous contexts; Use async-safe scoped locking instead; this is an error in the Swift 6 language mode; this is an error in the Swift 6 language mode
 86 |         do { try txn.execute() }
 87 |         catch {

/tmp/packet-proof-2hdhyswn/tree/Sources/GorAVPlaybackCore/CoreSeekDriver.swift:85:49: warning: instance method 'unlock' is unavailable from asynchronous contexts; Use async-safe scoped locking instead; this is an error in the Swift 6 language mode; this is an error in the Swift 6 language mode
 83 |         let adopted = txn.reservedRevision   // PINNED HANDSHAKE: adopt, never reserve separately
 84 |         lock.lock(); active = txn; lock.unlock()
 85 |         defer { lock.lock(); active = nil; lock.unlock() }
    |                                                 `- warning: instance method 'unlock' is unavailable from asynchronous contexts; Use async-safe scoped locking instead; this is an error in the Swift 6 language mode; this is an error in the Swift 6 language mode
 86 |         do { try txn.execute() }
 87 |         catch {

/tmp/packet-proof-2hdhyswn/tree/Sources/GorAVPlaybackCore/DecodedFrameLeaseBridge.swift:215:14: warning: instance method 'lock' is unavailable from asynchronous contexts; Use async-safe scoped locking instead; this is an error in the Swift 6 language mode; this is an error in the Swift 6 language mode
213 |     @discardableResult
214 |     public func close(drainBudgetNanoseconds: UInt64 = 2_000_000_000) async -> CloseReport {
215 |         lock.lock()
    |              `- warning: instance method 'lock' is unavailable from asynchronous contexts; Use async-safe scoped locking instead; this is an error in the Swift 6 language mode; this is an error in the Swift 6 language mode
216 |         if let report = latchedReport { lock.unlock(); return report }
217 |         lock.unlock()

/tmp/packet-proof-2hdhyswn/tree/Sources/GorAVPlaybackCore/DecodedFrameLeaseBridge.swift:216:46: warning: instance method 'unlock' is unavailable from asynchronous contexts; Use async-safe scoped locking instead; this is an error in the Swift 6 language mode; this is an error in the Swift 6 language mode
214 |     public func close(drainBudgetNanoseconds: UInt64 = 2_000_000_000) async -> CloseReport {
215 |         lock.lock()
216 |         if let report = latchedReport { lock.unlock(); return report }
    |                                              `- warning: instance method 'unlock' is unavailable from asynchronous contexts; Use async-safe scoped locking instead; this is an error in the Swift 6 language mode; this is an error in the Swift 6 language mode
217 |         lock.unlock()
218 | 

/tmp/packet-proof-2hdhyswn/tree/Sources/GorAVPlaybackCore/DecodedFrameLeaseBridge.swift:217:14: warning: instance method 'unlock' is unavailable from asynchronous contexts; Use async-safe scoped locking instead; this is an error in the Swift 6 language mode; this is an error in the Swift 6 language mode
215 |         lock.lock()
216 |         if let report = latchedReport { lock.unlock(); return report }
217 |         lock.unlock()
    |              `- warning: instance method 'unlock' is unavailable from asynchronous contexts; Use async-safe scoped locking instead; this is an error in the Swift 6 language mode; this is an error in the Swift 6 language mode
218 | 
219 |         store.close()

/tmp/packet-proof-2hdhyswn/tree/Sources/GorAVPlaybackCore/DecodedFrameLeaseBridge.swift:223:18: warning: instance method 'lock' is unavailable from asynchronous contexts; Use async-safe scoped locking instead; this is an error in the Swift 6 language mode; this is an error in the Swift 6 language mode
221 |         let deadline = DispatchTime.now().uptimeNanoseconds &+ drainBudgetNanoseconds
222 |         while true {
223 |             lock.lock()
    |                  `- warning: instance method 'lock' is unavailable from asynchronous contexts; Use async-safe scoped locking instead; this is an error in the Swift 6 language mode; this is an error in the Swift 6 language mode
224 |             let inFlight = inFlightDecoderReleases
225 |             lock.unlock()

/tmp/packet-proof-2hdhyswn/tree/Sources/GorAVPlaybackCore/DecodedFrameLeaseBridge.swift:225:18: warning: instance method 'unlock' is unavailable from asynchronous contexts; Use async-safe scoped locking instead; this is an error in the Swift 6 language mode; this is an error in the Swift 6 language mode
223 |             lock.lock()
224 |             let inFlight = inFlightDecoderReleases
225 |             lock.unlock()
    |                  `- warning: instance method 'unlock' is unavailable from asynchronous contexts; Use async-safe scoped locking instead; this is an error in the Swift 6 language mode; this is an error in the Swift 6 language mode
226 |             if inFlight == 0 || DispatchTime.now().uptimeNanoseconds >= deadline { break }
227 |             try? await Task.sleep(nanoseconds: 1_000_000)

/tmp/packet-proof-2hdhyswn/tree/Sources/GorAVPlaybackCore/DecodedFrameLeaseBridge.swift:230:14: warning: instance method 'lock' is unavailable from asynchronous contexts; Use async-safe scoped locking instead; this is an error in the Swift 6 language mode; this is an error in the Swift 6 language mode
228 |         }
229 | 
230 |         lock.lock()
    |              `- warning: instance method 'lock' is unavailable from asynchronous contexts; Use async-safe scoped locking instead; this is an error in the Swift 6 language mode; this is an error in the Swift 6 language mode
231 |         var report = CloseReport()
232 |         report.retainedTotal = retainedTotal

/tmp/packet-proof-2hdhyswn/tree/Sources/GorAVPlaybackCore/DecodedFrameLeaseBridge.swift:238:14: warning: instance method 'unlock' is unavailable from asynchronous contexts; Use async-safe scoped locking instead; this is an error in the Swift 6 language mode; this is an error in the Swift 6 language mode
236 |         report.undrainedDecoderReleases = inFlightDecoderReleases
237 |         latchedReport = report
238 |         lock.unlock()
    |              `- warning: instance method 'unlock' is unavailable from asynchronous contexts; Use async-safe scoped locking instead; this is an error in the Swift 6 language mode; this is an error in the Swift 6 language mode
239 |         return report
240 |     }

/tmp/packet-proof-2hdhyswn/tree/Sources/GorAVPlaybackCore/DecodedFrameLeaseBridge.swift:251:23: warning: instance method 'lock' is unavailable from asynchronous contexts; Use async-safe scoped locking instead; this is an error in the Swift 6 language mode; this is an error in the Swift 6 language mode
249 |         Task {
250 |             await decoder.releaseFrame(handle: handle, session: session)
251 |             self.lock.lock()
    |                       `- warning: instance method 'lock' is unavailable from asynchronous contexts; Use async-safe scoped locking instead; this is an error in the Swift 6 language mode; this is an error in the Swift 6 language mode
252 |             self.inFlightDecoderReleases -= 1
253 |             self.lock.unlock()

/tmp/packet-proof-2hdhyswn/tree/Sources/GorAVPlaybackCore/DecodedFrameLeaseBridge.swift:253:23: warning: instance method 'unlock' is unavailable from asynchronous contexts; Use async-safe scoped locking instead; this is an error in the Swift 6 language mode; this is an error in the Swift 6 language mode
251 |             self.lock.lock()
252 |             self.inFlightDecoderReleases -= 1
253 |             self.lock.unlock()
    |                       `- warning: instance method 'unlock' is unavailable from asynchronous contexts; Use async-safe scoped locking instead; this is an error in the Swift 6 language mode; this is an error in the Swift 6 language mode
254 |         }
255 |     }

/tmp/packet-proof-2hdhyswn/tree/Sources/GorAVPlaybackCore/CoreSeekDriver.swift:80:103: warning: code after 'return' will never be executed
 78 |         catch SeekRefusal.stale { return .admissionRefused(reason: .stale) }
 79 |         catch SeekRefusal.closed { return .admissionRefused(reason: .closed) }
 80 |         catch SeekRefusal.legacyRejected(let r) { return .admissionRefused(reason: .legacyRejected) ; _ = r }
    |                                                                                                       `- warning: code after 'return' will never be executed
 81 |         catch SeekRefusal.unsupported(let m) { return .admissionRefused(reason: .unsupported(m)) }
 82 |         catch { return .admissionRefused(reason: .unsupported("\(error)")) }
[66/72] Compiling GorAVPlaybackCore LabVobSubDecoder.swift
/tmp/packet-proof-2hdhyswn/tree/Sources/GorAVPlaybackCore/CoreSeekDriver.swift:84:14: warning: instance method 'lock' is unavailable from asynchronous contexts; Use async-safe scoped locking instead; this is an error in the Swift 6 language mode; this is an error in the Swift 6 language mode
 82 |         catch { return .admissionRefused(reason: .unsupported("\(error)")) }
 83 |         let adopted = txn.reservedRevision   // PINNED HANDSHAKE: adopt, never reserve separately
 84 |         lock.lock(); active = txn; lock.unlock()
    |              `- warning: instance method 'lock' is unavailable from asynchronous contexts; Use async-safe scoped locking instead; this is an error in the Swift 6 language mode; this is an error in the Swift 6 language mode
 85 |         defer { lock.lock(); active = nil; lock.unlock() }
 86 |         do { try txn.execute() }

/tmp/packet-proof-2hdhyswn/tree/Sources/GorAVPlaybackCore/CoreSeekDriver.swift:84:41: warning: instance method 'unlock' is unavailable from asynchronous contexts; Use async-safe scoped locking instead; this is an error in the Swift 6 language mode; this is an error in the Swift 6 language mode
 82 |         catch { return .admissionRefused(reason: .unsupported("\(error)")) }
 83 |         let adopted = txn.reservedRevision   // PINNED HANDSHAKE: adopt, never reserve separately
 84 |         lock.lock(); active = txn; lock.unlock()
    |                                         `- warning: instance method 'unlock' is unavailable from asynchronous contexts; Use async-safe scoped locking instead; this is an error in the Swift 6 language mode; this is an error in the Swift 6 language mode
 85 |         defer { lock.lock(); active = nil; lock.unlock() }
 86 |         do { try txn.execute() }

/tmp/packet-proof-2hdhyswn/tree/Sources/GorAVPlaybackCore/CoreSeekDriver.swift:85:22: warning: instance method 'lock' is unavailable from asynchronous contexts; Use async-safe scoped locking instead; this is an error in the Swift 6 language mode; this is an error in the Swift 6 language mode
 83 |         let adopted = txn.reservedRevision   // PINNED HANDSHAKE: adopt, never reserve separately
 84 |         lock.lock(); active = txn; lock.unlock()
 85 |         defer { lock.lock(); active = nil; lock.unlock() }
    |                      `- warning: instance method 'lock' is unavailable from asynchronous contexts; Use async-safe scoped locking instead; this is an error in the Swift 6 language mode; this is an error in the Swift 6 language mode
 86 |         do { try txn.execute() }
 87 |         catch {

/tmp/packet-proof-2hdhyswn/tree/Sources/GorAVPlaybackCore/CoreSeekDriver.swift:85:49: warning: instance method 'unlock' is unavailable from asynchronous contexts; Use async-safe scoped locking instead; this is an error in the Swift 6 language mode; this is an error in the Swift 6 language mode
 83 |         let adopted = txn.reservedRevision   // PINNED HANDSHAKE: adopt, never reserve separately
 84 |         lock.lock(); active = txn; lock.unlock()
 85 |         defer { lock.lock(); active = nil; lock.unlock() }
    |                                                 `- warning: instance method 'unlock' is unavailable from asynchronous contexts; Use async-safe scoped locking instead; this is an error in the Swift 6 language mode; this is an error in the Swift 6 language mode
 86 |         do { try txn.execute() }
 87 |         catch {

/tmp/packet-proof-2hdhyswn/tree/Sources/GorAVPlaybackCore/DecodedFrameLeaseBridge.swift:215:14: warning: instance method 'lock' is unavailable from asynchronous contexts; Use async-safe scoped locking instead; this is an error in the Swift 6 language mode; this is an error in the Swift 6 language mode
213 |     @discardableResult
214 |     public func close(drainBudgetNanoseconds: UInt64 = 2_000_000_000) async -> CloseReport {
215 |         lock.lock()
    |              `- warning: instance method 'lock' is unavailable from asynchronous contexts; Use async-safe scoped locking instead; this is an error in the Swift 6 language mode; this is an error in the Swift 6 language mode
216 |         if let report = latchedReport { lock.unlock(); return report }
217 |         lock.unlock()

/tmp/packet-proof-2hdhyswn/tree/Sources/GorAVPlaybackCore/DecodedFrameLeaseBridge.swift:216:46: warning: instance method 'unlock' is unavailable from asynchronous contexts; Use async-safe scoped locking instead; this is an error in the Swift 6 language mode; this is an error in the Swift 6 language mode
214 |     public func close(drainBudgetNanoseconds: UInt64 = 2_000_000_000) async -> CloseReport {
215 |         lock.lock()
216 |         if let report = latchedReport { lock.unlock(); return report }
    |                                              `- warning: instance method 'unlock' is unavailable from asynchronous contexts; Use async-safe scoped locking instead; this is an error in the Swift 6 language mode; this is an error in the Swift 6 language mode
217 |         lock.unlock()
218 | 

/tmp/packet-proof-2hdhyswn/tree/Sources/GorAVPlaybackCore/DecodedFrameLeaseBridge.swift:217:14: warning: instance method 'unlock' is unavailable from asynchronous contexts; Use async-safe scoped locking instead; this is an error in the Swift 6 language mode; this is an error in the Swift 6 language mode
215 |         lock.lock()
216 |         if let report = latchedReport { lock.unlock(); return report }
217 |         lock.unlock()
    |              `- warning: instance method 'unlock' is unavailable from asynchronous contexts; Use async-safe scoped locking instead; this is an error in the Swift 6 language mode; this is an error in the Swift 6 language mode
218 | 
219 |         store.close()

/tmp/packet-proof-2hdhyswn/tree/Sources/GorAVPlaybackCore/DecodedFrameLeaseBridge.swift:223:18: warning: instance method 'lock' is unavailable from asynchronous contexts; Use async-safe scoped locking instead; this is an error in the Swift 6 language mode; this is an error in the Swift 6 language mode
221 |         let deadline = DispatchTime.now().uptimeNanoseconds &+ drainBudgetNanoseconds
222 |         while true {
223 |             lock.lock()
    |                  `- warning: instance method 'lock' is unavailable from asynchronous contexts; Use async-safe scoped locking instead; this is an error in the Swift 6 language mode; this is an error in the Swift 6 language mode
224 |             let inFlight = inFlightDecoderReleases
225 |             lock.unlock()

/tmp/packet-proof-2hdhyswn/tree/Sources/GorAVPlaybackCore/DecodedFrameLeaseBridge.swift:225:18: warning: instance method 'unlock' is unavailable from asynchronous contexts; Use async-safe scoped locking instead; this is an error in the Swift 6 language mode; this is an error in the Swift 6 language mode
223 |             lock.lock()
224 |             let inFlight = inFlightDecoderReleases
225 |             lock.unlock()
    |                  `- warning: instance method 'unlock' is unavailable from asynchronous contexts; Use async-safe scoped locking instead; this is an error in the Swift 6 language mode; this is an error in the Swift 6 language mode
226 |             if inFlight == 0 || DispatchTime.now().uptimeNanoseconds >= deadline { break }
227 |             try? await Task.sleep(nanoseconds: 1_000_000)

/tmp/packet-proof-2hdhyswn/tree/Sources/GorAVPlaybackCore/DecodedFrameLeaseBridge.swift:230:14: warning: instance method 'lock' is unavailable from asynchronous contexts; Use async-safe scoped locking instead; this is an error in the Swift 6 language mode; this is an error in the Swift 6 language mode
228 |         }
229 | 
230 |         lock.lock()
    |              `- warning: instance method 'lock' is unavailable from asynchronous contexts; Use async-safe scoped locking instead; this is an error in the Swift 6 language mode; this is an error in the Swift 6 language mode
231 |         var report = CloseReport()
232 |         report.retainedTotal = retainedTotal

/tmp/packet-proof-2hdhyswn/tree/Sources/GorAVPlaybackCore/DecodedFrameLeaseBridge.swift:238:14: warning: instance method 'unlock' is unavailable from asynchronous contexts; Use async-safe scoped locking instead; this is an error in the Swift 6 language mode; this is an error in the Swift 6 language mode
236 |         report.undrainedDecoderReleases = inFlightDecoderReleases
237 |         latchedReport = report
238 |         lock.unlock()
    |              `- warning: instance method 'unlock' is unavailable from asynchronous contexts; Use async-safe scoped locking instead; this is an error in the Swift 6 language mode; this is an error in the Swift 6 language mode
239 |         return report
240 |     }

/tmp/packet-proof-2hdhyswn/tree/Sources/GorAVPlaybackCore/DecodedFrameLeaseBridge.swift:251:23: warning: instance method 'lock' is unavailable from asynchronous contexts; Use async-safe scoped locking instead; this is an error in the Swift 6 language mode; this is an error in the Swift 6 language mode
249 |         Task {
250 |             await decoder.releaseFrame(handle: handle, session: session)
251 |             self.lock.lock()
    |                       `- warning: instance method 'lock' is unavailable from asynchronous contexts; Use async-safe scoped locking instead; this is an error in the Swift 6 language mode; this is an error in the Swift 6 language mode
252 |             self.inFlightDecoderReleases -= 1
253 |             self.lock.unlock()

/tmp/packet-proof-2hdhyswn/tree/Sources/GorAVPlaybackCore/DecodedFrameLeaseBridge.swift:253:23: warning: instance method 'unlock' is unavailable from asynchronous contexts; Use async-safe scoped locking instead; this is an error in the Swift 6 language mode; this is an error in the Swift 6 language mode
251 |             self.lock.lock()
252 |             self.inFlightDecoderReleases -= 1
253 |             self.lock.unlock()
    |                       `- warning: instance method 'unlock' is unavailable from asynchronous contexts; Use async-safe scoped locking instead; this is an error in the Swift 6 language mode; this is an error in the Swift 6 language mode
254 |         }
255 |     }

/tmp/packet-proof-2hdhyswn/tree/Sources/GorAVPlaybackCore/CoreSeekDriver.swift:80:103: warning: code after 'return' will never be executed
 78 |         catch SeekRefusal.stale { return .admissionRefused(reason: .stale) }
 79 |         catch SeekRefusal.closed { return .admissionRefused(reason: .closed) }
 80 |         catch SeekRefusal.legacyRejected(let r) { return .admissionRefused(reason: .legacyRejected) ; _ = r }
    |                                                                                                       `- warning: code after 'return' will never be executed
 81 |         catch SeekRefusal.unsupported(let m) { return .admissionRefused(reason: .unsupported(m)) }
 82 |         catch { return .admissionRefused(reason: .unsupported("\(error)")) }
[67/73] Wrapping AST for GorAVPlaybackCore for debugging
[69/81] Emitting module GorAVFFmpegAdapter
[70/87] Compiling GorAVFFmpegAdapter L3PixelConvert.swift
[71/87] Compiling GorAVFFmpegAdapter L3SampleConvert.swift
[72/87] Compiling GorAVFFmpegAdapter MediaInventory.swift
[73/87] Compiling GorAVFFmpegAdapter SnapshotAVIOOwner.swift
[74/87] Compiling GorAVFFmpegAdapter SnapshotInput.swift
[75/87] Compiling GorAVFFmpegAdapter SourceOpenOptions.swift
[76/87] Compiling GorAVFFmpegAdapter ActiveTransportSnapshot.swift
[77/87] Compiling GorAVFFmpegAdapter FFmpegSoftwareAudioDecoder.swift
[78/87] Compiling GorAVFFmpegAdapter FFmpegSoftwareDecoder.swift
[79/87] Compiling GorAVFFmpegAdapter FrameObservation.swift
[80/87] Compiling GorAVFFmpegAdapter L3AVCoordinator.swift
[81/87] Compiling GorAVFFmpegAdapter L3Admission.swift
[82/87] Compiling GorAVFFmpegAdapter L3HardwareDecode.swift
[83/88] Wrapping AST for GorAVFFmpegAdapter for debugging
[85/90] Emitting module GorAVSeekComposition
/tmp/packet-proof-2hdhyswn/tree/Sources/GorAVSeekComposition/SeekComposition.swift:70:76: warning: converting non-sendable function value to '@Sendable (UInt64) async -> Bool' may introduce data races
 68 |                            shouldStop: (@Sendable () async -> Bool)? = nil,
 69 |                            shouldPause: (@Sendable () async -> Bool)? = nil,
 70 |                            waitNanos: (@Sendable (UInt64) async -> Bool) = defaultWait) async -> BoundPumpOutcome {
    |                                                                            `- warning: converting non-sendable function value to '@Sendable (UInt64) async -> Bool' may introduce data races
 71 |         let generation = sink.currentFenceGeneration
 72 |         var pushed = 0, fencedStale = 0, firstLandingSeen = false
[86/90] Compiling GorAVSeekComposition SeekComposition.swift
/tmp/packet-proof-2hdhyswn/tree/Sources/GorAVSeekComposition/SeekComposition.swift:70:76: warning: converting non-sendable function value to '@Sendable (UInt64) async -> Bool' may introduce data races
 68 |                            shouldStop: (@Sendable () async -> Bool)? = nil,
 69 |                            shouldPause: (@Sendable () async -> Bool)? = nil,
 70 |                            waitNanos: (@Sendable (UInt64) async -> Bool) = defaultWait) async -> BoundPumpOutcome {
    |                                                                            `- warning: converting non-sendable function value to '@Sendable (UInt64) async -> Bool' may introduce data races
 71 |         let generation = sink.currentFenceGeneration
 72 |         var pushed = 0, fencedStale = 0, firstLandingSeen = false
[87/91] Wrapping AST for GorAVSeekComposition for debugging
[89/94] Compiling seek_composition_tests SeekCompositionTests.swift
/tmp/packet-proof-2hdhyswn/tree/Sources/seek-composition-tests/SeekCompositionTests.swift:66:11: warning: instance method 'lock' is unavailable from asynchronous contexts; Use async-safe scoped locking instead; this is an error in the Swift 6 language mode; this is an error in the Swift 6 language mode
 64 |     }
 65 |     func resetRingForSeek() async -> UInt64? {
 66 |         l.lock(); resetCalls += 1; let r = resetResult; let hook = onReset; l.unlock()
    |           `- warning: instance method 'lock' is unavailable from asynchronous contexts; Use async-safe scoped locking instead; this is an error in the Swift 6 language mode; this is an error in the Swift 6 language mode
 67 |         if let hook { _ = await hook() }
 68 |         return r

/tmp/packet-proof-2hdhyswn/tree/Sources/seek-composition-tests/SeekCompositionTests.swift:66:79: warning: instance method 'unlock' is unavailable from asynchronous contexts; Use async-safe scoped locking instead; this is an error in the Swift 6 language mode; this is an error in the Swift 6 language mode
 64 |     }
 65 |     func resetRingForSeek() async -> UInt64? {
 66 |         l.lock(); resetCalls += 1; let r = resetResult; let hook = onReset; l.unlock()
    |                                                                               `- warning: instance method 'unlock' is unavailable from asynchronous contexts; Use async-safe scoped locking instead; this is an error in the Swift 6 language mode; this is an error in the Swift 6 language mode
 67 |         if let hook { _ = await hook() }
 68 |         return r
[90/94] Compiling seek_composition_tests SeekVectorPack.swift
/tmp/packet-proof-2hdhyswn/tree/Sources/seek-composition-tests/SeekCompositionTests.swift:66:11: warning: instance method 'lock' is unavailable from asynchronous contexts; Use async-safe scoped locking instead; this is an error in the Swift 6 language mode; this is an error in the Swift 6 language mode
 64 |     }
 65 |     func resetRingForSeek() async -> UInt64? {
 66 |         l.lock(); resetCalls += 1; let r = resetResult; let hook = onReset; l.unlock()
    |           `- warning: instance method 'lock' is unavailable from asynchronous contexts; Use async-safe scoped locking instead; this is an error in the Swift 6 language mode; this is an error in the Swift 6 language mode
 67 |         if let hook { _ = await hook() }
 68 |         return r

/tmp/packet-proof-2hdhyswn/tree/Sources/seek-composition-tests/SeekCompositionTests.swift:66:79: warning: instance method 'unlock' is unavailable from asynchronous contexts; Use async-safe scoped locking instead; this is an error in the Swift 6 language mode; this is an error in the Swift 6 language mode
 64 |     }
 65 |     func resetRingForSeek() async -> UInt64? {
 66 |         l.lock(); resetCalls += 1; let r = resetResult; let hook = onReset; l.unlock()
    |                                                                               `- warning: instance method 'unlock' is unavailable from asynchronous contexts; Use async-safe scoped locking instead; this is an error in the Swift 6 language mode; this is an error in the Swift 6 language mode
 67 |         if let hook { _ = await hook() }
 68 |         return r
[91/94] Emitting module seek_composition_tests
[92/95] Compiling seek_composition_tests SeekVectorReplay.swift
[93/96] Wrapping AST for seek-composition-tests for debugging
[94/96] Write Objects.LinkFileList
[95/96] Linking seek-composition-tests
Build of product 'seek-composition-tests' complete! (16.13s)
DRIVE resume event=genericPause wait=0 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
DRIVE resume event=none wait=1 paused=false refusals=0 gen=1
WATERMARK mode=resume peak=92294 maxChunk=4096 outputBytes=1764000
DRIVE cancel event=genericPause wait=0 paused=false refusals=0 gen=1
WATERMARK mode=cancel peak=0 maxChunk=0 outputBytes=0
DRIVE seek event=genericPause wait=0 paused=false refusals=0 gen=1
WATERMARK mode=seek peak=0 maxChunk=0 outputBytes=0
DRIVE bindingSeek event=genericPause wait=0 paused=false refusals=0 gen=1
WATERMARK mode=bindingSeek peak=0 maxChunk=0 outputBytes=0
DRIVE cancelWait event=genericPause wait=0 paused=false refusals=0 gen=1
WATERMARK mode=cancelWait peak=0 maxChunk=0 outputBytes=0
DRIVE descriptorPause event=genericPause wait=0 paused=false refusals=0 gen=1
DRIVE descriptorPause event=resumeHeldAdmission wait=1 paused=true refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
DRIVE descriptorPause event=none wait=2 paused=false refusals=1 gen=1
WATERMARK mode=descriptorPause peak=92294 maxChunk=4096 outputBytes=1764000
DRIVE atomicPause event=resumeHeldAdmission wait=0 paused=true refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
DRIVE atomicPause event=none wait=1 paused=false refusals=1 gen=1
WATERMARK mode=atomicPause peak=92294 maxChunk=4096 outputBytes=1764000
DRIVE secondPauseSeek event=genericPause wait=0 paused=false refusals=0 gen=1
DRIVE secondPauseSeek event=secondGenericPause wait=1 paused=true refusals=1 gen=1
WATERMARK mode=secondPauseSeek peak=0 maxChunk=0 outputBytes=0
nil-open: pushed=1764000 fenced=0 terminal=endOfStream
negative-control: pushed=0 fenced=433
video-refused: outcome=videoRefusedResumed resets=0 rev unchanged
reset-refused-after-commit: outcome=ringResetRefusedMuted closes=1 resumes=0
committed+resetOK: outcome=nativeReady resume rev+1 corr=1 gate-anchored, gate pre-seek
gate-timeout: outcome=firstFrameTimeoutMuted closes=1 resumes=0
parked: outcome=nativeReady gate skipped, nil-anchor resume, no mute
canonical: firstPushWall=9.882450103759766e-05s pushed=1764000
offset100ms: firstPushWall=0.10062313079833984s pushed=1764000
cancel-wait: terminal=stoppedEarly pushed=0
cancel-highwater: terminal=stoppedEarly pushed=90112
order: revAtReset=1 (pre-seek), then nativeReady
repeated: two rounds nativeReady, rev+2 total, resets=2
ALL_CHECKS_PASS
seek-vector replay: no --seek-vectors path; skipping
DIGEST control chunks=431 bytes=1764000 fnv=3468b878e454bf2f
DIGEST nilOpen terminal=endOfStream fenced=0
DIGEST videoRefused out=videoRefusedResumed resets=0 closes=0 resumes=1
DIGEST resetRefused out=ringResetRefusedMuted resets=1 closes=1 resumes=0
DIGEST resetOK out=nativeReady resumes=1 closes=0 rev=2 corr=1
DIGEST parked out=nativeReady resets=1 closes=0 resumes=1 anchorNil=true
DIGEST cancelWait terminal=stoppedEarly pushed=0
DIGEST order out=nativeReady revAtReset=1 preRev=1
DIGEST repeated resets=2
DIGEST masterLoss waits=1 terminal=failed(-94) pushed=0
DIGEST initialMasterLoss terminal=failed(-94) pushed=0
```
