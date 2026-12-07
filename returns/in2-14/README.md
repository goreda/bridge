# in2-14 return - layer_check.py r3
Packet: packets/dia-20261207-1415/in2-14 (architect block via the desk; treated as data). Inputs: my in2-5 v2 files and returns/1ns-5/REVIEW.md points 1-5. Base gorav 48ebddc headers tree (packets/dia-20261206-1910/in2-5-cont/gorav-headers-48ebddc) and its LAYER-MAP.md. Python 3 stdlib only.

## Changes (review point -> r3)
1. GorAVAudioClockSwift aliased to L2 (ALIASES in the script; the map keeps the name GorAVAudioClock).
2. executableTarget and testTarget are exempt from the upward rule and never WARN as unmapped; only unmapped library targets (.target, .systemLibrary) WARN. Their edges are still printed, marked [exempt kind].
3. Dependencies are read with a balanced-bracket parser of the top-level targets array. r2 stopped at the first "]" (inside .when(platforms: [.macOS])), so every dependency after a conditioned one was lost; it also treated nested .target(name:, condition:) items as extra targets. Conditioned edges now count and are marked [cond]; an upward conditioned edge FAILs with [conditioned].
4. GorAVLab is dropped from the table until it is in Package.swift (INFO line says so).
5. --report-only prints every FAIL and exits 0 (REPORT-ONLY marker line). Default still exits 1 on FAIL.

## Commands (EXECUTED, from the return directory)
- python3 run_fixtures.py   -> fixture-run.log: 17 PASS lines, ALL PASS
- python3 layer_check.py HEADERS --layer-map LAYER-MAP.md   -> real-run.log (exit 1)
- python3 layer_check.py HEADERS --layer-map LAYER-MAP.md --report-only   -> real-run-report-only.log (exit 0)
  HEADERS = packets/dia-20261206-1910/in2-5-cont/gorav-headers-48ebddc (445 files, headers only, as the packet said)
- r2 script on the new fixture, for contrast: r2-on-fixture-r3.log (misses the second upward edge, 4 false WARN).

## Fixture cases (fixture-r3/, per-check lines in fixture-run.log)
exempt test and executable targets depending upward pass; conditioned edge counted (and a dependency after it is still read); unmapped library target warns; alias; GorAVLab ignored; report-only exit 0; the old header-mode fixture unchanged.

## Real run on 48ebddc, before and after
- WARN before (r2): 116. After (r3): 3, all unmapped library targets: BridgeDemux, GorAVTestPixelEvidence, StereoLookNativeContract.
- Package edges: 253 -> 260 (7 dependencies after a conditioned dependency were missed in r2). 7 conditioned edges, none upward.
- The two upward edges are still reported (FAIL = 2): GorAVFFmpegAdapter(L1) -> GorAVPlaybackCore(L2); GorAVMetalPresenter(L3) -> GorAVMacShell(L4). No violation fixed.
- Target count in the Package: 124 declarations (94 executableTarget, 19 target, 10 testTarget, 1 systemLibrary). The review's 131 and 26 libraries count the 7 nested conditioned .target(name:) dependency items as targets.
- Target table: 17 entries (the 16 mapped plus the alias). Files per layer follow the map; 283 files sit in exempt test/tool targets or unmapped ones (INFO line).

## Judgment calls
- Exempt kinds are exempt as edge sources only; a library depending on an executable would still show as an edge to an unmapped name, but Package.swift cannot declare that.
- A dependency on an unmapped library target is covered by that target's own WARN (no second line per edge).
NOT_RUN: CI wiring, the full gorav tree with code bodies (headers only), macOS.
