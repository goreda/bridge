# in2-50 layer_check r5 on the gorav headers copy (LAB-BOARD last read 17:24 UTC, tip 29203b38)
No code change. layer_check.py and ci/layer_check.py are the in2-44 r5 files (byte-identical to each other and to my in2-44 return).
Command (EXECUTED, Linux python3 stdlib), from the in2-44 directory: `python3 ci/layer_check.py packets/dia-20261206-1910/in2-5-cont/gorav-headers-48ebddc --layer-map packets/dia-20261206-1910/in2-5-cont/LAYER-MAP.md [--read-plugin-binary]` (absolute bridge paths in the logs). Package.swift sha256 starts cff7effb857e76ef.
| option | exit | SUMMARY |
|---|---|---|
| off (default) | 1 (FAIL present) | files=445 targets=17 packageEdges=260 conditionedEdges=7 WARN=3 FAIL=2 |
| on | 1 (FAIL present) | files=445 targets=17 packageEdges=260 conditionedEdges=7 WARN=3 FAIL=2 |
Diff of the two SUMMARY lines: none (summary-diff.txt is empty). The whole logs are identical too (log-diff.txt empty).
WARN (both runs, as is; F4 left as reported, not decided): Package.swift:14 unmapped library target GorAVTestPixelEvidence (target); :50 BridgeDemux (target); :172 StereoLookNativeContract (target).
FAIL (both runs): Package.swift:110 upward edge GorAVFFmpegAdapter(L1) -> GorAVPlaybackCore(L2); :229 GorAVMetalPresenter(L3) -> GorAVMacShell(L4).
Plugin and binary targets in the real Package.swift: 0 plugin and 0 binaryTarget elements (it has 19 .target, 93 .executableTarget, 10 .testTarget, 1 .systemLibrary; no mention of plugin or binaryTarget in the file). So the option has nothing to read on this file and changes no output.
NOT_RUN: the real Package.swift itself (only the headers copy), Darwin.
