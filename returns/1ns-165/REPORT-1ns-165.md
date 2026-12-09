# REPORT 1ns-165: in2-54 SeekTarget.resolve checks ported into seek-contract-tests. Lab: 1ns.
Card: packets/dia-20261207-1415/1ns-165/TASK.md. Base: bridge main 03aae2ac; gorav public snapshot snapshots/LATEST (source_commit 07091c9c06f7d036f8776d18458429a947b70b92, per SNAPSHOT-MANIFEST.json). The card's anchor gorav main 81400b46 is the architect's private read; it is not on the bridge, so the port is built and read against the public snapshot tip 07091c9c. If the private tip moved the target, the port files drop in unchanged (they touch no product API beyond the test target).

## (a) Target named
seek-contract-tests (Package.swift: .executableTarget "seek-contract-tests", deps GorAVNativeProbeKit/GorAVCore/GorAVFFmpegAdapter, path Sources/seek-contract-tests, no sources pin, so added files compile without a manifest edit). The checks belong there because SeekTarget is seek-contract territory: the product SeekTarget type lives in Sources/GorAVNativeProbeKit/GorAVSeekContract.swift:279 and the target is the contract witness for seek arithmetic.

## (b) Port, whole files, no product file changes
- SeekTarget.swift: the lab module under test, byte-identical to returns/in2-54/SeekTarget.swift (carried as a target source; its eventual git mv into the product tree stays goreda's).
- SeekTargetResolvePortChecks.swift: the 32 checks of returns/in2-54/main.swift, one-for-one, same names, same inputs and expectations, in the target's chk(name, cond) style so every verdict folds into the target's FNV-1a determinism digest. The got/want NaN rule of the original host is kept.
- SeekContractTests.swift: the target's existing file, whole, with two kinds of edits, nothing else:
  1. Three one-token qualifications, SeekTarget -> GorAVNativeProbeKit.SeekTarget at lines 136, 182, 318. Needed because the carried lab file declares a same-module enum SeekTarget, which would otherwise shadow the product type in every file of the target. The product SeekTarget (a struct with position/rounding/requestedFlags) is a different type from the lab enum (a static resolve function); both keep their exact meaning after the qualification.
  2. One added call line in SeekContractTestMain.main(): SeekTargetResolvePortChecks.run() before the digest print.

## (c) Linux vs macOS
All 32 ported checks are pure Foundation Double arithmetic: they run on Linux. None needs macOS. (The target's pre-existing nativeProviderTests leg needs the real decoder and is the macOS side; the port adds nothing to it.)

## Execution status
swift test / swiftc build of the target with the ported files: NOT_RUN (prerequisite: a Swift toolchain; none on this machine). The port is a text-level transformation of a host whose own executed logs are in returns/in2-54 (run-swift5.log, run-swift6.log: 32/32 ALL PASS, in2tinct's run, their label). The shadowing question above was resolved by reading Swift name lookup (same-module declarations shadow imported ones) and qualifying the three product references; a compile is still the proof and stays NOT_RUN.

Files: SeekTarget.swift, SeekTargetResolvePortChecks.swift, SeekContractTests.swift. sha256s in SHA256SUMS. No push. Public snapshot files only.
