# REPORT 1ns-166: in2-52 log line checks ported into open-url-tests. Lab: 1ns.
Card: packets/dia-20261207-1415/1ns-166/TASK.md. Base: bridge main 03aae2ac; gorav public snapshot snapshots/LATEST (source_commit 07091c9c06f7d036f8776d18458429a947b70b92). The card's anchor 81400b46 is the architect's private read, not on the bridge; the port is built against the public tip. If the private tip differs, the port files drop in unchanged (no product API touched).

## (a) Target named
open-url-tests (Package.swift: .executableTarget "open-url-tests", deps GorAVCore only, path Sources/open-url-tests, no sources pin, main.swift host, Linux). Why this one: GorAVLogLines/GorAVLogSink are pure-Foundation modules destined for Sources/GorAVCore (in2-52 leaves the git mv to goreda), their only dependency is Foundation, and open-url-tests is the existing GorAVCore-only Linux test host; its OpenURLRouter checks already cover the open decisions the "[gorav] open" line reports. No existing target is dedicated to the log surface (in2-52 itself named a NEW target gorav-loglines-tests); if goreda prefers the dedicated target later, the port file moves unchanged. Judgment call, flagged.

## (b) Port, whole files, no product file changes
- GorAVLogLines.swift, GorAVLogSink.swift: byte-identical to returns/in2-52 (sha256 9189f43f..., 02b300ed..., matching the inputs in2-55/56 pinned). Carried as target sources.
- GorAVLogLinesPortChecks.swift: the 26 checks of returns/in2-52/main.swift, one-for-one, same inputs and expectations, in the target's check(label, ok) style (labels prefixed "loglines."). The stdout-redirect default-sink check is POSIX (dup2/fflush), unchanged, runs on Linux and Darwin.
- open-url-tests-main.swift: the target's existing main.swift, whole, with ONE added line before the summary: LogLinesPortChecks.run(). The port bumps the same passed/failed counters.

## (c) Linux vs macOS
All 26 ported checks are pure Foundation + POSIX: Linux. None needs macOS.

## Caveat the desk should know
The in2-52 host linked the modules as a separate GorAVCore module, so its 26 checks proved public-API reachability. Compiled as target sources here, that reachability proof is lost (same-module sees internal). It returns by construction once goreda moves the two files into Sources/GorAVCore; the checks then compile unchanged because open-url-tests already imports GorAVCore, and the same-module shadowing question disappears. NOT_RUN until a Swift run confirms.

## Execution status
swift build/test: NOT_RUN (prerequisite: Swift toolchain; none on this machine). The port is a one-for-one text transformation of in2-52's host (in2tinct's logs run-swift5/6.log: 26/26 ALL PASS, their label).

Files: GorAVLogLines.swift, GorAVLogSink.swift, GorAVLogLinesPortChecks.swift, open-url-tests-main.swift. sha256s in SHA256SUMS. No push. Public snapshot files only.
