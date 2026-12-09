# REPORT 1ns-164: in2-37 seek checks ported into seek-composition-tests. Lab: 1ns.
Card: packets/dia-20261207-1415/1ns-164/TASK.md. Base: bridge main 03aae2ac; gorav public snapshot snapshots/LATEST (source_commit 07091c9c06f7d036f8776d18458429a947b70b92). The card's anchor 81400b46 is the architect's private read, not on the bridge; port built against the public tip.

## (a) Target named
seek-composition-tests (Package.swift: .executableTarget "seek-composition-tests", deps GorAVSeekComposition/GorAVPlaybackCore/GorAVFFmpegAdapter/GorAVCore/GorAVNativeProbeKit, path Sources/seek-composition-tests, no sources pin). The checks exercise seek-landing gating: beginSeek, videoCommitted/videoRefused, ringResetDone, gate polls, teardown, stale-tag drops, exact-elapsed deadline windows. That is the same territory as the target's own M4 legs (BoundAudioPump + SeekOrchestration: video-committed/refused ordering, ringResetRefused, typed mute), minus the real decoder. Judgment call, flagged. Alternatives: core-seek-tests (fake-provider core contract) and seek-contract-tests (contract arithmetic) are one layer away from landing/gating.

## (b) Port, whole files, no product file changes
- Carried byte-identical from returns/in2-37 (the exact combination in2tinct executed, 164 PASS): ExactElapsed.swift, SeekLandingStateMachine.swift (r4, sha256 f9c1ff63...), SeekTagAdapter.swift, SeekLandingTests.swift.
- SeekLandingPortChecks.swift: the 164 checks of returns/in2-37/main.swift wrapped as enum SeekLandingPortChecks.run(). The host's check() keeps its own PASS/FAIL stdout lines byte-identical and additionally forwards every verdict into the target's expect(), so failures land in the target's shared counter and FAIL log. The port's local summary uses its own counter (portFailures), so "ALL PASS (r4)" still describes exactly the 164 checks. The host's exit() is removed; the target's exit covers the port.
- SeekCompositionTests.swift: the target's existing entry file, whole, with a 2-line insert before the W-gdb-019 vector replay: SeekLandingPortChecks.run(). Note the target's ALL_CHECKS_PASS log line prints BEFORE the port runs (the insert sits after it by design, next to the vector replay); the final exit code still reflects the port's failures.
- No symbol collisions with the target (grep: the target's only M4 is a comment word; Counter lives inside functions; the port introduces no top-level names besides the enum).

## Reconciliation with input in2-53 (stated, not silently merged)
in2-53 is the Swift-6 follow-up on the newer r5 machine (returns/in2-49, sha256 555c9dcb..., adds gatePollComparison) with the in2-39 host (174 checks). The card names the in2-37 main.swift checks, so the port carries the r4 set byte-identical. The two in2-53 fixes still apply to the carried files when the desk moves to Swift 6 mode or r5: (1) SeekLandingTests.swift:18 needs nonisolated(unsafe) (in2-53's file is exactly in2-37's plus that line; verified by diff, one line); (2) the r5 machine adds the gatePollComparison parameter defaulted to the r4 behaviour. The port itself removes in2-53's main.swift concern (the mutable globals) by construction: everything sits inside a function.

## (c) Linux vs macOS
All 164 checks are pure Foundation state-machine drives: Linux. None needs macOS. The target's own media legs need the real decoder/fixtures (already its existing NOT_RUN territory); the port adds nothing to that.

## Execution status
swift build/test: NOT_RUN (prerequisite: Swift toolchain; none on this machine). The carried four files are byte-identical to in2-37's executed set; the wrapper is a mechanical transform (indent + counter rename + expect() forwarding + exit removal), verified textually.

Files: ExactElapsed.swift, SeekLandingStateMachine.swift, SeekTagAdapter.swift, SeekLandingTests.swift, SeekLandingPortChecks.swift, SeekCompositionTests.swift. sha256s in SHA256SUMS. No push. Public snapshot files only.
