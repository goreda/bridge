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
[product source removed 2026-12-25: 54 lines of product code; BLOCK 2536(a)]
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
[product source removed 2026-12-25: 5155 lines of product code; BLOCK 2536(a)]
```
