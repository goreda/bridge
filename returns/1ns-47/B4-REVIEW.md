# B4-REVIEW (row 1ns-47). Lab: 1ns. Read-only.

Labels: READ-ONLY = file text read and diffed/grepped on a Linux clone, nothing run. EXECUTED-ON-LINUX = diff, grep, sha256sum, wc only. No Swift compile, no tests, no Darwin. No compile claim is made.

## Inputs and what is missing (read first)
- Bridge clone: goreda/bridge HEAD b28e824152e94656d84a2d8c435b0ea2ba422daf. The task says base 29203b38; the clone is newer. The input B4-PORT-LIST.md is present, sha256 b2beafb44645ca30b7389eb038949a907386f288196e4833c6ea6a879d355ee8 (matches the sha in the request).
- MISSING INPUT 1: a full tree of gorav main 48ebddc. goreda/gorav is not publicly cloneable (git asked for credentials, nothing was fetched). The bridge holds only packets/dia-20261206-1910/in2-5-cont/gorav-headers-48ebddc/, which has the leading comment/import lines of each .swift file and no bodies (e.g. StageGeometry.swift is 4 lines, GorAVEmbeddedSession.swift 51 lines, AudioUnitSink.swift 0 lines). snapshots/LATEST/gorav is marked stale in snapshots/README.md (stopped 2026-11-07).
- MISSING INPUT 2: the gor-side file bodies as restored in 86f99501 / 77a0bc51. The bridge only has older gor archives under snapshots/*/archive/gor/Packages/gorav/. The one used here is snapshots/a8153e1a6654b3c6143a6669b77055cef88b3b69 (older than the delivery tip; it is the pre-baseline local copy, not the restored blob). The port list's "byte-exact" and "merged" claims therefore cannot be checked here.
- Snapshot used as STAND-IN for gorav main: snapshots/gorav-d323efd57a8056eadac9c5e96ed59cda2453168a (goreda/gorav commit d323efd5, bridge commit date 2026-11-28). It is NOT 48ebddc. It is about 9 days older than 48ebddc (2026-12-06). Every verdict below is against this stand-in and is PROVISIONAL. Presence of the path at 48ebddc is taken from the headers tree (READ-ONLY).
- Needed to finish: a full checkout or tarball of gorav 48ebddc, and the 86f99501 bodies of the 15 files, placed on the bridge.

## One line per file (local = a8153e1a archive copy; upstream = d323efd5 stand-in; "path@48eb" = path present in headers-48ebddc)
Line numbers are file:line in those two trees, local first.

1. GorAVPlaybackCore/StageGeometry.swift. path@48eb: yes. Verdict: ADDS (provisional). Local declares SourceCrop (StageGeometry.swift:5), SourceCrop.full (:12), SourceCropOutcome (:17). Upstream stand-in has no SourceCrop anywhere in Sources (grep, 0 hits); its file holds StageGeometry.quad (:6), StageColorRefusal (:31), StageColorAdmission (:37). The file exists upstream with different content, so the port is a path collision: the port must merge into the upstream file, not copy over it. Cannot confirm at 48eb.
2. GorAVMetalPresenter/core/MetalPresenterTelemetry.swift. path@48eb: yes. Verdict: ADDS (provisional). Local stereoBindingRefusals at :30; upstream has none (0 hits). Upstream has captureStatsSnapshot at :103 and CaptureStatsSnapshot use at :126; local has no CaptureStats symbol. Diff touches 44 lines.
3. GorAVSubtitles/SubtitleAutoLoad.swift. path@48eb: yes. Verdict: CONFLICT (provisional, weak). Same API on both sides (SubtitleAutoLoad :9, Candidate :13, discover :29 in both). Local is 56 lines, upstream 78; first differing hunk local :44-45 vs upstream :45-66, so upstream has extra code the local lacks. The port list says every upstream hunk is already contained; this stand-in shows the opposite direction (upstream has more). Not resolvable without 48eb.
4. GorAVSubtitles/SubtitleSchedule.swift. path@48eb: yes. Verdict: CONFLICT (provisional). Both define SubtitleSchedule (:7) and Issue (:9). Local has the private OverlapIndex (:22) with lowerBound (:27), upperBound (:35), unique (:43); upstream lacks it and has activeCue(at:) at :42. Local 135 lines, upstream 49.
5. GorAVSubtitles/SubtitleTrack.swift. path@48eb: yes. Verdict: HAS (provisional). Byte-identical to stand-in (sha256 d0e635a1...). Consistent with "byte-exact".
6. GorAVFFmpegAdapter/SourceOpenOptions.swift. path@48eb: yes. Verdict: CONFLICT (provisional). Both define SourceOpenOptions (:12), SourceOpenOptionsError (:41). Local has validCookies at :51 and validatedForOpen at :74; upstream has validatedForOpen at :54 and URLRedaction at :78 (local has no URLRedaction). Diff 24 lines.
7. GorAVMacShell/AudioUnitSink.swift. path@48eb: yes (header tree file is empty, 0 lines). Verdict: CONFLICT (provisional). Both define AudioUnitSink (local :47, upstream :46). Local 1585 lines, upstream 1284; first differing hunks local :3, :181-188, :222-230. Cannot name a single conflicting symbol without 48eb bodies.
8. b-gate-tests/main.swift. path@48eb: yes. Verdict: CONFLICT (provisional). Local check(...) is async and calls failObserved (main.swift:93-94); upstream check is sync and calls fail (:93-94). Local adds lastSnapshot/waitSamples declarations at :99-105 that upstream lacks.
9. parity-pixel-tests/main.swift. path@48eb: yes. Verdict: HAS (provisional). Byte-identical to stand-in.
10. prepared-shot-tests/main.swift. path@48eb: yes. Verdict: CONFLICT (provisional, trivial). One line: upstream has `import GorAVCore` at :2 that local lacks (local :1). Local would drop that import if copied over.
11. subtitle-tests/SubtitleTrackTests.swift. path@48eb: yes. Verdict: HAS (provisional). Byte-identical to stand-in.
12. untagged-color-tests/main.swift. path@48eb: yes. Verdict: HAS (provisional). Byte-identical to stand-in.

items234 composite port:
13. GorAVEmbeddedShell/GorAVEmbeddedSession.swift (MARK block "open-intent dispatch (items234 composite port)", lines 798-817 at 77a0bc51; that file is not on the bridge, so the block itself was not read). Verdict: CONFLICT (provisional, strong). The stand-in already has the same two methods: openIntentLocal(path:) at GorAVEmbeddedSession.swift:751 and openIntentRouted(input:route:selectedFilename:) at :755, and the dispatching open(url:selectedFilename:) at :737-749 which calls OpenIntentDispatch.open and maps refusals to "openIntent:" (:744) and "openIntentUnsupported:" (:746). The port block would add a second declaration of both method names in the same type.
14. open-intent-dispatch-tests/main.swift (Sources/ path). path@48eb: no. Verdict: ADDS by path, but the stand-in already carries the same target at Tests/OpenIntentDispatch/ (Package.swift:11-12, DispatchTests.swift). So the target name open-intent-dispatch-tests would be declared twice with two different paths.
15. open-intent-dispatch-tests/DummyView.swift. path@48eb: no. Verdict: ADDS by path. Stand-in has no DummyView.swift. Harness support file for the duplicate target above.
16. Package.swift (open-intent-dispatch-tests product and target entries only). path@48eb: yes (whole file present in headers tree). Verdict: CONFLICT (provisional). Stand-in Package.swift:11 already declares executableTarget "open-intent-dispatch-tests" (dependencies GorAVPlaybackCore, GorAVCore), :12 path "Tests/OpenIntentDispatch". Same target name declared twice breaks the manifest if both land. Not compared with the 48eb Package.swift body for this target; the headers tree holds the whole file, so this one check can be redone locally.

## Duplicate openIntent API (every place seen)
- GorAVPlaybackCore/OpenIntentDispatch.swift:12 `func openIntentLocal(path: String) async throws` and :13 `func openIntentRouted(input:route:selectedFilename:)`, as the OpenIntentHost protocol requirements (stand-in). Callers :23, :27, :35.
- GorAVEmbeddedShell/GorAVEmbeddedSession.swift:751 and :755, the host implementation (stand-in).
- Tests/OpenIntentDispatch/DispatchTests.swift:12 and :16, a test host implementing both (stand-in).
- The port list's MARK block (lines 798-817 at 77a0bc51) re-declares both. Not read; named from the port list text only.
- Not present in the a8153e1a gor archive copies (0 hits).

## Count (PROVISIONAL, against stand-in d323efd5, not 48ebddc)
has 4, adds 3, conflict 9
(has: files 5, 9, 11, 12. adds: 1, 2, 15. conflict: 3, 4, 6, 7, 8, 10, 13, 14, 16. File 14 is counted as conflict because of the duplicate target name, although the path is new.)
Count against 48ebddc itself: NOT DONE, input missing.

## Measured vs not
- Measured (READ-ONLY / EXECUTED-ON-LINUX): file existence, sha256 equality, line counts, grep hits and diff hunk starts between the a8153e1a gor archive and d323efd5.
- Not measured: anything at 48ebddc body level, the 86f99501 restored bodies, the port block text, compile or test behavior, Darwin.
