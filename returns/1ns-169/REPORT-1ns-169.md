# REPORT 1ns-169: in2-16 PollDiff checks ported into observation-tests. Lab: 1ns.
Card: packets/dia-20261207-1415/1ns-169/TASK.md. Base: bridge main 03aae2ac; gorav public snapshot snapshots/LATEST (source_commit 07091c9c06f7d036f8776d18458429a947b70b92). The card's anchor 81400b46 is the architect's private read, not on the bridge; port built against the public tip.

## (a) Target named
observation-tests (Package.swift: .executableTarget "observation-tests", deps GorAVPlaybackCore, path Sources/observation-tests, no sources pin, main.swift host, pure Swift, Linux). Honest scope note: PollDiff models the gor app's main-thread poll gate (PollApplyGate.sidebarNeeded, Wireframe.swift @ d4e9b611, and SidebarUI.swift:232, both in the gor archive, NOT in gorav), so no gorav target is a literal home. observation-tests is the nearest existing gorav target by mechanism: it pins the same poll-and-gate semantics on the gorav side (ObservationStore publish dedup, change detection, counter-gated skips). Judgment call, flagged; the alternative is a gor-side home, which the card's "existing gorav test target" wording excludes.

## (b) Port, whole files, no product file changes
- PollDiff.swift: byte-identical to returns/in2-16 (r2; the two open decisions stay parameters with r1 defaults, per the return). The 34-check suite rides inside the file as PollDiffTests.run(), exactly as in2-16 shipped it; nothing rewritten, so no porting drift is possible.
- observation-tests-main.swift: the target's existing main.swift, whole, with a 4-line adapter before the summary: run PollDiffTests.run(), fold each failed name into the target's check() as "polldiff.<name>", plus one suite-level check("polldiff.suite (34 checks)", failed.isEmpty). The suite prints its own PASS lines as before; the target's pass/fail counters see the verdicts.

## (c) Linux vs macOS
All 34 checks are pure Foundation value comparisons: Linux. None needs macOS. The gor-side integration against the real PollApplyGate stays NOT_RUN here (prerequisite: the gor app tree, which is not public on the bridge).

## Execution status
swift build/test: NOT_RUN (prerequisite: Swift toolchain; none on this machine). The carried file is byte-identical to the return whose own TEST-LOG.txt shows 34 PASS, ALL PASS (in2tinct's executed label).

Files: PollDiff.swift, observation-tests-main.swift. sha256s in SHA256SUMS. No push. Public snapshot files only.
