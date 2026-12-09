# REPORT 1ns-168: in2-56 PresentSampler checks ported into open-url-tests. Lab: 1ns.
Card: packets/dia-20261207-1415/1ns-168/TASK.md. Base: bridge main 03aae2ac; gorav public snapshot snapshots/LATEST (source_commit 07091c9c06f7d036f8776d18458429a947b70b92). The card's anchor 81400b46 is the architect's private read, not on the bridge; port built against the public tip.

## (a) Target named
open-url-tests (deps GorAVCore only, path Sources/open-url-tests, no sources pin, main.swift host, Linux). Same reasoning as 1ns-166/1ns-167: PresentSampler is a pure-Foundation GorAVCore-destined module (in2-56 leaves registration to goreda) built on GorAVLogLines.P95Window; open-url-tests is the existing GorAVCore-only Linux test host. Topic-nearest existing alternative: photon-measurement-tests (presenter timing, but deps GorAVMetalPresenter, which is macOS-side, so Linux runs would drag a presenter build the checks do not need); the dedicated gorav-loglines-tests is a NEW target, ruled out by the card. Judgment call, flagged.

## (b) Port, whole files, no product file changes
- PresentSampler.swift: byte-identical to returns/in2-56.
- GorAVLogLines.swift: byte-identical to returns/in2-52 (sha256 9189f43f...; P95Window + presentLine are the sampler's base). If 1ns-166/1ns-167 also integrate into the same target, keep ONE copy; the carried copies are byte-identical.
- PresentSamplerPortChecks.swift: the 19 checks of returns/in2-56/main.swift, one-for-one, same inputs and expectations, in the target's check(label, ok) style (labels prefixed "presentsampler.").
- open-url-tests-main.swift: the target's existing main.swift, whole, with ONE added line before the summary: PresentSamplerPortChecks.run(). Merge note identical to 1ns-167's.

## (c) Linux vs macOS
All 19 checks are pure Foundation: Linux. None needs macOS.

## Caveat (same as 1ns-166/1ns-167)
Public-API reachability was proven by in2-56's separate-module host and is not re-proven by a same-module port; it returns by construction once the files land in Sources/GorAVCore. NOT_RUN until a Swift run confirms.

## Execution status
swift build/test: NOT_RUN (prerequisite: Swift toolchain; none on this machine). One-for-one text transformation of in2-56's host (in2tinct's logs run-swift5/6.log: 19/19 ALL PASS, their label).

Files: PresentSampler.swift, GorAVLogLines.swift, PresentSamplerPortChecks.swift, open-url-tests-main.swift. sha256s in SHA256SUMS. No push. Public snapshot files only.
