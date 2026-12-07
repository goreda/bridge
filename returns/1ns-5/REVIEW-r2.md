# returns/1ns-5 REVIEW r2: layer-edge check (in2-14 layer_check.py r3, in2-5-v2 r2)

Row: 1ns-5 r2. Bridge HEAD fede8b5c95e2022d1a63ecd669914259e6a6e87f. Lab 1ns. Read-only review; replaces the earlier partial return.
Inputs read whole: returns/in2-14/ (layer_check.py, run_fixtures.py, README.md, LAYER-MAP.md, fixture/, fixture-r3/, all five logs) and returns/in2-5-v2/ (README.md, layer_check.py, fixture/, logs). Also read: packets/dia-20261206-1910/in2-5-cont/LAYER-MAP.md (byte-identical to returns/in2-14/LAYER-MAP.md, cmp) and the headers-tree Package.swift (read-only, grep only; 235 lines).

Labels: READ-ONLY = read from the files. MOCKED = none. EXECUTED on Linux = grep and cmp over the bridge files only (counts below). The script was NOT run by this lab (the packet says no code run). Log lines from in2 are quoted as in2's claims, not re-run.
Line refs: "S:n" = returns/in2-14/layer_check.py line n. "M:n" = LAYER-MAP.md line n. "P:n" = headers-tree Package.swift line n.

## Verdict on the three questions
1. Does the script read the map correctly? Yes for the real map. load_layer_map (S:56-80) reads only the line containing "Target map" (M:4), splits on "|", cuts each segment at the first "." and keeps CamelCase tokens. Result in real-run.log: 17 entries = the 16 mapped targets plus the alias, matching M:4 exactly. The L5 parenthetical and the "Lab*.swift" prose (M:4) do not leak in. READ-ONLY.
2. Targets not in the map, test targets, executables? Handled. Executables and tests never FAIL and never WARN (S:47, S:257-260, S:264); only unmapped library targets WARN. Real run: 3 WARN (BridgeDemux, GorAVTestPixelEvidence, StereoLookNativeContract), matches the 4 library or system names named earlier minus GorAVAudioClockSwift (aliased, S:45). READ-ONLY, in2 EXECUTED claim.
3. Fixture: upward edge that fails and clean tree that passes? Upward edges: yes (fixture/ Bad L1 -> Render L3; fixture-r3/ Low L1 -> High L3 conditioned and Low -> High2 after it). Clean tree that passes: NOT in these folders (finding F1).

## Findings (false negatives first)
F1. No clean tree with exit 0. Every fixture has at least one FAIL: fixture/Package.swift and fixture-r3/Package.swift, and run_fixtures.py (lines 14-35) asserts exit 1 or report-only exit 0 with FAIL present. Nothing proves "no FAIL gives exit 0", which is the CI green path (S:321). Fix: add fixture-clean (Core and Low only, down edges) and one check: rc == 0 and FAIL=0. (A fixture-clean is mentioned in the desk notes for in2-20, not in these folders.)
F2. Parse failure is silent. S:171-172 returns [] if no "targets: [" is found; S:181-182 and S:186-187 skip any element that is not .target/.executableTarget/.testTarget/.systemLibrary or has no name. With zero edges the run ends with exit 0 and FAIL=0 (S:317-321), same as a clean tree. S:268-269 does the same for a missing Package.swift (WARN only). In CI report-only that reads as green. Fix: after parse_package, if packageEdges == 0 or any element was skipped, print WARN "parse: N elements skipped" and for zero edges exit 2. Also .plugin, .macro, .binaryTarget are skipped without a word (none exist at 48ebddc; grep count 0 for byName and .product).
F3. Anchor of the target array is fragile. S:171 takes the first line that starts with "targets:". It works at 48ebddc because products is one long line (P:9, "targets:" is mid-line) and the real array opens at P:10. If products is ever reformatted to one item per line with "targets:" at line start, the products array is parsed instead, no kind matches, result [] (see F2). Fix: find the "targets:" that follows "let package = Package(" at depth 1, or pick the match whose array contains ".target(" or ".executableTarget(".
F4. Edges to unmapped library targets are never judged. S:262-267: dst_layer None means no FAIL. At 48ebddc two mapped libraries depend on unmapped ones: BridgeVTDecode(L1) -> BridgeDemux (P:51) and GorAVPlaybackCore(L2) -> StereoLookNativeContract (P:171). Whether either is upward is unknown; M:4 does not list BridgeDemux or StereoLookNativeContract. in2 notes this (S:34-35, README judgment calls) but it means 2 of the 42 edges from mapped sources (per real-run.log) are unchecked. Smallest fix: owner or architect adds both names to M:4 (likely L1 and L0, a ruling, not a guess); until then print the two edges as INFO "unchecked" rather than leaving them only under the target's WARN.
F5. Executables and tests are exempt as sources (S:257-258). This is by design (1ns-5 point 2), but it also means a test target that depends on a layer it should not, and a library that depends on an executable, are not seen. Package.swift cannot declare the latter. Accept for report-only; note it in the CI step text.
F6. The rule "gor imports L5 + L0 only" (M:3) is not checked at all. The script only checks edges inside gorav. Not a defect of the script, but the CI step name should not claim it enforces the whole rule. No change needed to the script.
F7. Same-layer cycles pass. S:266 only tests strictly higher layer. GorAVAudioClockSwift(L2) -> GorAVPlaybackCore(L2) (P:165, ok by the rule) would pass in both directions. Report only; no fix needed unless the architect wants a cycle check.
F8. Cited lines are not real lines. Every WARN and FAIL prints "Package.swift:1" (S:267, S:310; real-run.log lines 293-297). The packet asks for citable lines; a reader must grep. Fix: in parse_package record text.count("\n", 0, offset) + 1 for each element start, carry it in the entry, and use it in the FAIL and WARN text. For the two real FAILs the correct lines are P:110 (GorAVFFmpegAdapter -> GorAVPlaybackCore) and P:228-229 (GorAVMetalPresenter -> GorAVMacShell; the dependency list is on P:229). READ-ONLY, confirmed by sed.
F9. A crash exits 1, the same code as FAIL. An uncaught exception (for example el.rindex(")") at S:184 on a malformed element) gives a Python exit 1, and report-only (S:318-320) does not catch it. A CI step that only reads the exit code cannot tell crash from violation. Fix: wrap main() so exceptions exit 3 with a one-line message, and have the CI step treat 3 as an error.

## False positives
FP1. None found in the real run. The two FAILs are real edges in Package.swift: P:110 lists "GorAVPlaybackCore" in GorAVFFmpegAdapter (L1) dependencies, and P:229 lists "GorAVMacShell" in GorAVMetalPresenter (L3) dependencies. L2 above L1 and L4 above L3 by M:3. READ-ONLY, confirmed by grep and sed.
FP2. Earlier 116 WARN (r2) to 3 (r3) is explained by S:257-260 and the alias; 113 removed are test and tool targets and the aliased name. Consistent with in2-14 README; r2 log shows 253 edges and r3 260, the 7 extra match the 7 [cond] lines in real-run.log (and the conditioned edges after the first one). Not re-run.
FP3. GorAVLab handling (S:46, S:214-215) is a no-op on the real map: load_layer_map cuts at the first "." so GorAVLab (only in the prose after the dot, M:4) never enters the table. Only the fixture map (fixture-r3/LAYER-MAP.md, where GorAVLab is a table entry) exercises it. Harmless, but that fixture check does not prove behavior on the real map. Fix: none needed; note it.

## Corrections to our earlier return (REVIEW.md r1)
- Point 1 said Package.swift declares GorAVAudioClockSwift and the map GorAVAudioClock. Both exist at 48ebddc: P:160 declares GorAVAudioClock (C target) and P:164 declares GorAVAudioClockSwift. The alias still avoids a WARN; the claim that the map name is missing was wrong.
- Point 2 counted 131 declarations, 26 libraries. in2-14 says 124, 19 libraries: it is right. EXECUTED here on Linux: grep of "\.executableTarget(" gives 94 occurrences (93 line-leading, one inline at P:111), line-leading ".target(name:" 19, testTarget 10, systemLibrary 1; total 124.
- The in2-14 README claim "17 PASS lines, ALL PASS" matches fixture-run.log (17 PASS then ALL PASS). Read, not re-run.

## Provenance gaps (not defects)
- real-run.log paths show /tmp/bridge-new/... and fixture logs /tmp/work/in2-14/...; the README says commands were run from the return directory against the headers tree. Equivalent runs, different paths; cannot be re-checked without running.
- The headers tree has no code bodies (445 files, headers only): the file-level "// Uses:" check never fires in map mode (S:275-287 needs type_layer from "// Layer:" headers, which the tree has 0 of). Package.swift edges are the only active check.

## Smallest-change list
1. Add fixture-clean and a rc == 0 check (F1).
2. WARN and exit 2 on zero parsed edges or skipped elements (F2); anchor the targets array properly (F3).
3. Real line numbers in FAIL and WARN (F8). Wrap main for exit 3 on crash (F9).
4. Ruling needed from owner or architect: layer of BridgeDemux and StereoLookNativeContract (F4).

## Final line
FIT TO RUN IN CI AS A REPORT-ONLY STEP: YES, with conditions. Verdict on the Package.swift edges at 48ebddc: it finds the 2 real upward edges, 3 WARN, no false positives found. Conditions before relying on a green result: F2 and F9 (a silent or crashed parse looks like pass or like a FAIL); F1 so the green path is tested; F8 so reports cite lines. Without those, report-only is safe (it cannot block a merge) but a green line does not prove a clean tree.

NOT DONE / NOT MEASURED: script not run by this lab; no macOS; no code bodies; no CI wiring; the in2 logs were read, not reproduced; the layer of BridgeDemux and StereoLookNativeContract is unknown.
