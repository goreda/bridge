# in2-166 return: scripts/check-decls.py (DUP and MISSING modes)
Bridge tip 55d75941 (round 109 pull, read 07:05 UTC). Tree: public bridge snapshot gorav-d323efd5 clean copy. DEVIATION (flagged): the card's base goreda/gorav main 3bfae06 / 529a72b6 is not cloneable from here (the repo answers with an auth prompt = private; no credentials; the card itself forbids private trees), so the newest full public gorav tree on the bridge is used and named. Linux, Python 3 standard library only; Swift 6.0.3 invoked only for dump-package and the MISSING builds.

EXECUTED on the clean tree:
- python3 scripts/check-decls.py --mode dup: PASS, 0 unresolved. 120 targets scanned (dump-package), 122 guarded pairs printed as "guarded pair, not duplicate" (spot-verified: real #if os(macOS)/#else pairs, e.g. e1-headless-tests startAudio :572/:578, shell-mac-test ShellMacTest :10/:113).
- python3 scripts/check-decls.py --mode missing: PASS, 0 unresolved. 63 targets MISSING-BUILD OK (each line prints host, prefix, scratch, exact command), 57 NOT BUILT with the dependency-chain reason, 18 of them in the macOS-only closure (GorAVEmbeddedShell / GorAVMetalPresenter / GorAVMacShell) scanned by the heuristic with 0 findings; the rest print "no heuristic claim".
EXECUTED mutation evidence, each turns the run red (logs attached):
1. added duplicate struct LabCropRect in GorAVPlaybackCore -> DUP FAIL (both file:line printed).
2. added duplicate free-function signature hostTransformQuad in GorAVPlaybackCore -> DUP FAIL.
3. duplicate dependency "GorAVSubtitles" in vtt-parser-tests in Package.swift -> DUP FAIL.
4. UndefinedLabType() added in a macOS-only file (MetalRenderer.swift) -> MISSING FAIL via the heuristic line, "NOT BUILT, heuristic".
Judgment calls:
- scripts/check-audit-call-receivers.py is not on the bridge, so the exit-code convention is implemented as exit = unresolved count (capped at 100), clean = 0.
- Target classification is empirical: targets are built in dependency order; a target whose dependency closure contains a failed target is NOT BUILT naming the chain (no wasted build). CFFmpeg itself fails at the SwiftPM level with "No target named 'CFFmpeg-x86_64-unknown-linux-gnu-debug.module' in build description"; the FFmpeg root cause on this host is the missing dev headers (earlier cards hit shim.h:16:10 'libavformat/avformat.h' file not found when building GorAVFFmpegAdapter).
- The heuristic's "declared anywhere in the tree" set collects type/func/extension names at ANY depth (nested types like MetalRenderer.Slot count as declared). The allowlist is one place with a reason per entry (Swift stdlib, Foundation, Dispatch, XCTest, Apple framework prefixes); no tree-internal name is allowlisted.
- Function duplicates compare normalized signatures (default values stripped), so overloads are not flagged; enum cases are scoped to their enum; dependency references .target(name:) in Package.swift are not mistaken for target declarations (the package-level targets: array is bracket-scanned).
NOT_RUN: the two commands on gorav main itself (prerequisite: access to the private repo). Everything else in the card ran.
Files: check-decls.py (whole script), dup-clean.log, missing-clean.log, mutation1..4 logs.
