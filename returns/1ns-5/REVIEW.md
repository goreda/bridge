# returns/1ns-5 REVIEW: layer-edge check (in2-5). PARTIAL, BLOCKED ON MISSING INPUTS

Base: bridge HEAD f2bf138e27a1b71567785dc0fb0f0efa679996cc. No code run.

## Blocker
The packet asks for a review of returns/in2-5 (layer_check.py, fixture, log). That folder does not exist at this HEAD. `ls returns/` has in2-1, in2-1-r2, in2-2, in2-2-v1, in2-3, in2-P1, in2-P2, in2-P3 and RET-W0284-avformat-einval only; no file named layer_check* exists anywhere in the tree, and git log --all shows no commit touching returns/in2-5. Only the continuation packet (packets/dia-20261206-1910/in2-5-cont/) is present. So findings about script lines, the fixture, upward-edge and clean-tree cases cannot be made. CI fitness: NOT ASSESSED.
Needed: whole returns/in2-5/layer_check.py, the fixture, and the log, pushed to the bridge or attached.

## What can be shown from the files that are there (EXECUTED: python regex over Package.swift and LAYER-MAP.md; NOT_RUN for the script)
1. LAYER-MAP.md line 4 maps L2 `GorAVAudioClock`; Package.swift declares `GorAVAudioClockSwift`. A script that matches names exactly will report it unmapped (false WARN). Smallest fix: alias `GorAVAudioClockSwift -> L2` in the script or fix the map name.
2. Package.swift (131 declarations: 94 executableTarget, 26 target, 10 testTarget, 1 systemLibrary) has 108 names not in the map: 94 executables, 10 test targets, and 4 library or system targets (GorAVTestPixelEvidence, BridgeDemux, GorAVAudioClockSwift, StereoLookNativeContract). The task says "treat every unlisted target as WARN unmapped". That makes about 104 of 108 warnings noise from executables and tests. Smallest fix: classify executableTarget and testTarget as "tool/test, exempt from the upward rule", and WARN only on unmapped library targets.
3. Executables and tests depend on many layers (for example `crop-tests` depends on GorAVPlaybackCore and GorAVNativeProbeKit; `n6-native-tests` on GorAVMetalPresenter and GorAVPlaybackCore). If the script treats an exempt target as a mapped layer it could report false upward edges. Cannot confirm without the script.
4. `GorAVLab` target (map line 4: Lab*.swift go to GorAVLab) is not in Package.swift at this base, so the layer map describes a target that does not exist yet; any rule on it is moot.
5. Package.swift has platform conditions such as `.target(name:"GorAVMetalPresenter", condition:.when(platforms:[.macOS]))`. A regex over `dependencies:[...]` that only reads quoted strings misses these (false negatives). Cannot confirm without the script.

Final line: the script is NOT ASSESSED as fit to run in CI as a report-only step, because the script, fixture and log are not in the repo.
