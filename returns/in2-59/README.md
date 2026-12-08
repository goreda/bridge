# in2-59 gorav-heat-compare (G-030c), lab: in2. Executable tool plus tests, no library module.
LAB-BOARD last read: 2026-12-08 13:51 UTC (bridge tip a3dddcd9). C9: the lab counts this as NOT a product module (tool and test); the architect decides.

## Files
Sources/gorav-heat-compare/main.swift, Sources/gorav-heat-compare/ThermalDiag.swift, Tests/gorav-heat-compare-tests/main.swift, log-swift6.txt, log-swift5.txt, grep-evidence.txt, example-output.txt (INVENTED input), SHA256SUMS.

## Usage
`gorav-heat-compare <gorav-log> <mpv-log>` (argument order matters). Prints labels, counts and numbers only; never a path or any log text. Unreadable file: `cannot read gorav log` or `cannot read mpv log` on stderr, no path.

## Decisions named (card asked for N and the codes)
- N = 5 samples per verdict metric, per run, after the first second is dropped.
- Exit codes: 0 OK (gorav not above mpv), 1 HOTTER, 2 INSUFFICIENT, 3 usage or unreadable file.
- Verdict metrics: median cpu_system_pct and median cpu_temp_c, strict `>` with no tolerance. Medians over rows whose prefix carries `ts`; rows before first ts + 1.0 s are excluded (relative to the first ts in that file). Even count = mean of the middle two.
- ps percent (`gor=` of the playback-cost row) median is printed with its diff and is NOT in the verdict. GPU: `GPU n/a`, not used.
- INSUFFICIENT prints metric names and counts and no VERDICT line; hotter numbers with too few samples never give HOTTER.

## Line shapes: grep -n evidence is in grep-evidence.txt (script output from snapshots/2ddfc14e)
FOUND: the prefix `[ts=<ISO ms Z> cpu_system_pct=<%.1f|unavailable> cpu_temp_c=<..> cpu_temp_max_c=<..> sample_age_s=<..> temp_source=hid_cpu_average] ` (build.sh:2283 emit(), Tests/Provenance/provenance_test.py:116 REAL_PFX). It is added to every row of the direct log. The playback-cost row (Sources/gor/Session/Diag.swift:83, capture.py:7, test.py:20).
NOT_FOUND: a raw log row that carries both the prefix and a playback-cost body (search in grep-evidence.txt, no hit). The real log runtime-261024-140152/gor_direct.log is not on the bridge, so a real row was not seen.
FINDING for goreda: capture.py PATTERN has no `vr=` field, but the writer at Diag.swift:83 emits `... ffmpegWorkers=%d vr=%d sampleEvery_s=10 metric=ps_cpu_percent thermal=%d ...`. capture.py as read would not match the current writer line. This tool accepts both (vr= optional, 0 or 1). capture.py itself is not changed.
Per session_log_paths.py:32 the diag writer (gor_diag.log) does NOT add the prefix. A playback-cost row without a ts is not used here (counted as no_ts in the output). If the playback-cost rows only exist in gor_diag.log, ps percent will show 0 samples; cpu/temp come from the direct-log prefix only. Judgment call for goreda.
Real prefix rows can carry `cpu_temp_c=unavailable`; those rows are not samples. A run with all temps unavailable is INSUFFICIENT.
Sanity limits added by the lab (not from the card): cpu_system_pct outside 0..100000 and cpu_temp_c outside -50..200 are skipped as malformed.

## EXECUTED (Linux swiftc 6.0.3, Swift 6 and Swift 5 modes; prerequisite: none beyond the two source files and a built tool)
`swiftc -swift-version N ThermalDiag.swift main.swift -o tool` and `swiftc -swift-version N ThermalDiag.swift tests/main.swift -o tests`, then `./tests <path-to-tool>`.
58 checks, ALL PASS in both modes, logs byte identical. Covers: hotter (temp, cpu, both, 0.1 C), equal, cooler, cooler temp but hotter cpu, fewer than N (4 vs 5, per metric, empty, all-unavailable temp), first 1 s excluded (+0.5 s, +0.999 s dropped, exactly +1.000 s kept, relative to first ts), medians, ps median and shape variants, a path and token inside log lines never appear in output, binary exit codes 0/1/2/3, no path echo in stdout or stderr (even for a missing file), argument order, CRLF, invalid UTF-8.
One bug found and fixed while testing: "\r\n" is one Character in Swift, so a CRLF log was not split on "\n"; the parser now splits on Foundation newlines.
Fixtures are INVENTED, built from the shapes above. goreda adds the two real lines (gor_direct.log :244, :756): NOT_RUN, the log is not on the bridge.
NOT_RUN: macOS, a real log, the real mpv/gorav comparison, GPU.

## Package.swift stanza (TEXT only; the lab does not edit Package.swift; no such target exists today; NOT_RUN as part of a real Package build)
```swift
.executableTarget(name: "gorav-heat-compare", path: "Sources/gorav-heat-compare"),
.executableTarget(name: "gorav-heat-compare-tests", path: "Tests/gorav-heat-compare-tests",
                  sources: ["main.swift", "../../Sources/gorav-heat-compare/ThermalDiag.swift"]),
```
and in products: `.executable(name: "gorav-heat-compare", targets: ["gorav-heat-compare"])`.
Caveat: the second target reaches outside its path for ThermalDiag.swift, which SwiftPM may refuse; the safer shape is a small library target holding ThermalDiag.swift that both executables depend on (then add `import` and `public` use; ThermalDiag is already `public`). Not built as a Package: NOT_RUN.
