# Ops run of scripts/check-decls.py on goreda/gorav main (card in2-166, block dia-20261210-0100 C5)

Executed 2026-12-10 10:51-11:18 +03 by ops (instinct-workers). Tree: clean copy of gorav main
`6f313349` (`git archive`), the script copied in at `scripts/check-decls.py` from
`returns/in2-166/check-decls.py` (sha256 da1a168c...). Host: ops Linux host, 2 cores, Swift 6.0.3.
The public `d323efd5` run in REPORT.md is not this gate.

- `--mode dup`: PASS, 0 unresolved, 148 targets scanned, 0 duplicates, 3 guarded pairs:
  startAudio (`Sources/e1-headless-tests/main.swift:573` and `:579`), ShellMacTest
  (`Sources/shell-mac-test/ShellMacTest.swift:10` and `:113`), StereoShaderCheckMain
  (`Sources/stereo-shader-tests/StereoShaderCheck.swift:13` and `:41`). The third pair is real
  (`#if canImport(Metal)` / `#else`). The lab's "2 pairs" was a line-count artifact, and its
  `:572/:578` for startAudio is `:573/:579` on this tree.
- `--mode missing`: PASS, 0 unresolved, EXIT=0, 826s. 85 targets MISSING-BUILD OK, 63 NOT BUILT,
  23 of those in the macOS-only closure scanned by the heuristic with 0 findings.
- Caveat that limits the build half: all 63 NOT BUILT trace to CFFmpeg failing at the SwiftPM level
  ("No target named 'CFFmpeg-x86_64-unknown-linux-gnu-debug.module' in build description"). The
  script's per-target command is a plain `swift build --scratch-path ... --target T` with no way to
  pass the FFmpeg prefix flags, and FFmpeg is not on this host's default search path;
  C_INCLUDE_PATH/LIBRARY_PATH did not change it. So MISSING mode's build evidence covers 85 of 148
  targets. The other 63 need a flag passthrough the script does not have.
