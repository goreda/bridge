# REPORT 1ns-167: in2-55 DecodePathCounter checks ported into open-url-tests. Lab: 1ns.
Card: packets/dia-20261207-1415/1ns-167/TASK.md. Base: bridge main 03aae2ac; gorav public snapshot snapshots/LATEST (source_commit 07091c9c06f7d036f8776d18458429a947b70b92). The card's anchor 81400b46 is the architect's private read, not on the bridge; port built against the public tip.

## (a) Target named
open-url-tests (deps GorAVCore only, path Sources/open-url-tests, no sources pin, main.swift host, Linux). Same reasoning as 1ns-166: DecodePathCounter is a pure-Foundation GorAVCore-destined module (in2-55 leaves Package.swift and registration to goreda) whose only product touchpoint is GorAVLogLines, and open-url-tests is the existing GorAVCore-only Linux test host. Topic-nearest existing alternative: decoder-inventory-tests (GorAVPlaybackCore; the decode registry, not the per-open decode-path line); the dedicated gorav-loglines-tests is a NEW target (in2-52), not an existing one, so the card's "existing target" rule rules it out. Judgment call, flagged.

## (b) Port, whole files, no product file changes
- DecodePathCounter.swift: byte-identical to returns/in2-55.
- GorAVLogLines.swift: byte-identical to returns/in2-52 (sha256 9189f43f...; the counter's only dependency). If 1ns-166 also integrates into the same target, keep ONE copy of this file; the two carried copies are byte-identical.
- DecodePathPortChecks.swift: the 18 checks of returns/in2-55/main.swift, one-for-one, same inputs and expectations, in the target's check(label, ok) style (labels prefixed "decodepath.").
- open-url-tests-main.swift: the target's existing main.swift, whole, with ONE added line before the summary: DecodePathPortChecks.run(). If 1ns-166/1ns-168 also integrate, their run() calls join before the same summary line; the port files share the target's counters.

## (c) Linux vs macOS
All 18 checks are pure Foundation: Linux. None needs macOS.

## Caveat (same as 1ns-166)
in2-55's host linked the modules as a separate GorAVCore module, proving public reachability. As target sources that proof is lost until the files land in Sources/GorAVCore; the checks then compile unchanged (open-url-tests imports GorAVCore). NOT_RUN until a Swift run confirms.

## Execution status
swift build/test: NOT_RUN (prerequisite: Swift toolchain; none on this machine). One-for-one text transformation of in2-55's host (in2tinct's logs run-swift5/6.log: 18/18 ALL PASS, their label).

Files: DecodePathCounter.swift, GorAVLogLines.swift, DecodePathPortChecks.swift, open-url-tests-main.swift. sha256s in SHA256SUMS. No push. Public snapshot files only.
