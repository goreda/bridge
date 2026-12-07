# 1ns-4 LEDGER evidence check on gorav rows

Row: 1ns-4 (packet packets/dia-20261207-1415/1ns-4/TASK.md). Lab: 1ns. Read-only; no code run, no push.

## Base and scope

- Ledger: snapshots/LATEST/gorav/docs/LEDGER.tsv in goreda/bridge @ f2bf138e27a1b71567785dc0fb0f0efa679996cc.
- The file has 680 lines: 1 header + 679 data rows (TASK says "680 rows"; GROUP-GUIDE.md already records "actual 679 not 577"). All 679 data rows parse with 7 columns.
- Check base: snapshots/LATEST/gorav only. Its SNAPSHOT-MANIFEST.json says source goreda/gorav commit 07091c9c06f7d036f8776d18458429a947b70b92, 888 files. (TASK/GROUP-GUIDE name this snapshot "gorav 984aa880"; the manifest's recorded source commit is 07091c9c.) gorav main 48ebddcd16cfbf1d21389e8a34016bae3fdd8557 is NOT publicly readable (git ls-remote https://github.com/goreda/gorav requires auth), so every finding below is checked against the snapshot 07091c9c and could not be re-checked against main.
- Rows in scope (state source or higher): 160 of 679. By state: source 51, linux-run 88, darwin-compiled 15, darwin-run 3, owner-delivered 3.
- Method (EXECUTED, read-only): for each in-scope row, the file/symbol/target named in the evidence column was searched in snapshots/LATEST/gorav with ripgrep over Sources/ and Tests/, plus Package.swift target names for `swift run X` / `swift test --filter Y` evidence. Claims below are labelled EXECUTED (search performed on the snapshot tree) or NOT_RUN where verification would need a compiler or gorav main.

## List 1: rows whose named evidence file/symbol cannot be found

Each entry: row id (milestone, state), the evidence as written, the path searched, the result. All searches EXECUTED against snapshots/LATEST/gorav (07091c9c).

### 1a. Symbol absent from the tree

1. PROP-eof-reached (M1, darwin-compiled). Evidence: `Sources/GorAVEmbeddedShell/GorAVEmbeddedSession.swift::markEndOfStream`. File exists; symbol `markEndOfStream` absent from that file and from all of Sources/ and Tests/. What exists instead: enum case `.endOfStream` (same file, lines 1285, 1376) and `s.eofReached` (line 1425). STATUS.md G4 entry says "eof-reached at endOfStream", consistent with the ledger citing a renamed or never-landed symbol.
2. PROP-sub-text (M1, source). Evidence: `SubtitleCueDelivery`. Searched Sources/ and Tests/: the only hit is a comment at Sources/GorAVSubtitles/SubtitleCueOutput.swift:4 ("SubtitleCueDelivery adds generation-tagged transport"). No type definition exists; the defined type in that file is `SubtitleCueOutput` (line 18).
3. CMD-sub-add (M1, source). Evidence: `SubtitleSidecarSession.selectSubtitle(path:slot:)`. Type exists (Sources/GorAVSubtitles/SubtitleSidecarSession.swift) but defines `select(path:slot:)` (line 74), not `selectSubtitle`; `selectSubtitle(path:slot:)` exists only on `GorAVEmbeddedSession` (Sources/GorAVEmbeddedShell/GorAVEmbeddedSession.swift:309). The evidence names the symbol on the wrong type, or cites a renamed method.
4. CAP-metal-stage-list (M3, source) and ENGINE-E3-render-order (M3, source). Evidence: "RenderStageList canonical order model exists". Searched Sources/ and Tests/: no `RenderStageList` anywhere. Nearest present: Sources/GorAVPlaybackCore/StereoLookStage{Source,Adapter,Submission}.swift. Both rows cite product d5169d17773a31d21d30580b0c9e1a79008ba8fd / update 899d65ef, which may postdate the snapshot; existence on gorav main NOT_RUN (main not public).
5. CAP-uniform-77 (M3, source) and ENGINE-E3-uniform (M3, source). Evidence: "LookParameterBlock91-lane model/ABI now exists". Searched Sources/ and Tests/: no `LookParameterBlock91` anywhere. Nearest present: Sources/GorAVPlaybackCore/LookParameters.swift and FrameUniformABI.swift. Same snapshot-age caveat as 4.
6. CAP-host-geometry-gate (M2, source) and PROP-geometry (M2, source). Evidence: `WindowModePlan` ("WindowModePlan/Controller source"). The file Sources/GorAVPlaybackCore/WindowModePlan.swift exists but defines `WindowMode`, `WindowModeState`, `WindowModeDecision`, `WindowModeRefusal`, `PipSize`; no symbol named `WindowModePlan` exists anywhere in Sources/ or Tests/. (STATUS.md G3 uses "WindowModePlan" as the item name, so the ledger cites the item/file name, not a type.)

### 1b. Run/test targets named in evidence absent from the snapshot

For each, the named target/suite is absent from Sources/, Tests/ and Package.swift (196 declared target names checked). EXECUTED against the snapshot.

| Row | Milestone | State | Missing evidence | Path searched |
| --- | --- | --- | --- | --- |
| TEST-H0594 | M1 | linux-run | swift test --filter TransportCaptureTests | Sources/, Tests/, Package.swift |
| TEST-H0596 | M1 | linux-run | swift run ass-atlas-tests | Sources/ass-atlas-tests, Package.swift |
| TEST-W-gdb-063 | M1 | linux-run | swift run aspect-fit-tests | Sources/aspect-fit-tests, Package.swift |
| TEST-W-gdb-064 | M1 | linux-run | swift run lab-crop-tests | Sources/lab-crop-tests, Package.swift |
| TEST-W-gdb-065 | M1 | linux-run | swift run frame-time-tests | Sources/frame-time-tests, Package.swift |
| TEST-W-gdb-066 | M1 | linux-run | swift run host-geometry-tests | Sources/host-geometry-tests, Package.swift |
| TEST-W-gdb-067 | M1 | linux-run | swift run aspect-override-tests | Sources/aspect-override-tests, Package.swift |
| TEST-W-gdb-068 | M1 | linux-run | swift run fit-spring-tests | Sources/fit-spring-tests, Package.swift |
| TEST-W-gdb-069 | M1 | linux-run | swift run display-rotation-tests | Sources/display-rotation-tests, Package.swift |
| TEST-W-gdb-070 | M1 | linux-run | swift run picture-motion-tests | Sources/picture-motion-tests, Package.swift |
| TEST-W-gdb-071 | M1 | linux-run | swift run fit-geometry-tests | Sources/fit-geometry-tests, Package.swift |
| TEST-W-gdb-072 | M1 | linux-run | swift run fit-follow-tests | Sources/fit-follow-tests, Package.swift |
| TEST-G0761 | M4 | linux-run | swift run retained-owner-policy-tests | Sources/retained-owner-policy-tests, Package.swift |
| TEST-W-gdb-d53 | M4 | linux-run | swift run retained-owner-tests | Sources/retained-owner-tests, Package.swift |
| CAP-host-geometry-gate | M2 | source | packet evidence cites swift run aspect-fit-tests | Sources/aspect-fit-tests, Package.swift |
| PROP-video-aspect-override | M2 | source | packet evidence cites swift run aspect-fit-tests | Sources/aspect-fit-tests, Package.swift |
| CAP-frame-tap | M4 | source | packet evidence cites swift run retained-owner-tests / retained-owner-policy-tests | Sources/, Package.swift |
| CAP-source-http | M2 | source | packet evidence cites swift test --filter TransportCaptureTests | Sources/, Tests/, Package.swift |

Note: evidence on other rows that names bridge-side paths (e.g. `bash scripts/ci/seek-determinism.sh`, `bash kits/...`, receipts/, packets/ paths) resolves against the bridge repo, not the gorav snapshot, and was treated as out of scope for this file/symbol check.

### 1c. Evidence type-name mismatch (symbol found only under a different type name)

Evidence on 9 rows names type `EmbeddedSession`. No type, typealias or comment occurrence of the standalone identifier `EmbeddedSession` exists anywhere in Sources/ or Tests/ (EXECUTED). Every member the ledger cites does exist on `GorAVEmbeddedSession` in Sources/GorAVEmbeddedShell/GorAVEmbeddedSession.swift (verified, EXECUTED): setAudioTrack (line 603), setVolume (963), open(path:) (450), open(url:) (723), seek(toSeconds:) (976), stop() (1112), close() (1124), latestTappedFrame() (278), consumeTappedFrame() (282), prepare(_:) (1543), replaceVideo(at:with:) (1582); MetalPresenter init(embedIn:) at Sources/GorAVMetalPresenter/core/MetalPresenter.swift:184. Rows: CAP-audio-track-switch (M1), CAP-volume-mute (M1), CAP-local-window (M1), CMD-loadfile (M1), CMD-seek (M1), CMD-stop (M1), CAP-source-http (M2), CAP-frame-tap (M4), CAP-multi-source-clock (M4). The evidence resolves, but only under the near-match name `GorAVEmbeddedSession`; as written it cannot be found.

## List 2: rows whose state claims more than the evidence shows

1. The 14 linux-run rows in List 1b (TEST-H0594, TEST-H0596, TEST-W-gdb-063..072, TEST-G0761, TEST-W-gdb-d53): state claims a Linux run, but the run's named target/suite is absent from the snapshot the ledger ships with, so the run is not reproducible against the checkable base. Whether the targets exist on gorav main 48ebddcd is NOT_RUN (main not public). EXECUTED against snapshot 07091c9c.
2. PROP-eof-reached (M1, darwin-compiled): the evidence is a full-target compile URL plus `...GorAVEmbeddedSession.swift::markEndOfStream`; the named symbol does not exist in the tree (List 1a.1), so the row is compiled-without-evidence for the symbol it cites. Whether main has `markEndOfStream` is NOT_RUN.
3. Borderline, reported but not counted: PROP-hwdec-current (M2, darwin-compiled) evidence itself states the property "publishes constant no (software path), not hardware decode capability". The compile evidence (publishOpenObservations) does exist, so the state is technically consistent, but the evidence does not demonstrate the hwdec-current property carrying real data. STATUS.md G4 also records the GorAVEmbeddedSession observation wiring as "UNCOMPILED (Darwin target)" at lane time; the codemagic build URL in the row is the tiebreaker and was not fetchable. NOT_RUN.

## List 3: per-milestone counts

In-scope = state source or higher. "Missing evidence" = rows in List 1a+1b (a row is counted once even if it appears in both). "Name mismatch" = List 1c rows. "State > evidence" = List 2 rows 1-2.

| Milestone | Rows in scope | Missing evidence | Name mismatch | State > evidence |
| --- | --- | --- | --- | --- |
| M1 | 71 | 15 | 6 | 13 |
| M1/WT | 1 | 0 | 0 | 0 |
| M2 | 56 | 4 | 1 | 0 |
| M3 | 12 | 4 | 0 | 0 |
| M4 | 9 | 3 | 2 | 2 |
| P23/PHOTON | 1 | 0 | 0 | 0 |
| P29/HDR | 1 | 0 | 0 | 0 |
| PHOTON/S2 | 1 | 0 | 0 | 0 |
| PHOTON/V1/V2 | 1 | 0 | 0 | 0 |
| PHOTON/V2 | 1 | 0 | 0 | 0 |
| PHOTON/V3 | 1 | 0 | 0 | 0 |
| PHOTON/V3/V5/V6 | 1 | 0 | 0 | 0 |
| PHOTON/V4 | 1 | 0 | 0 | 0 |
| PHOTON/V6 | 1 | 0 | 0 | 0 |
| PHOTON/V7 | 2 | 0 | 0 | 0 |
| Total | 160 | 26 | 9 | 15 |

M1 "State > evidence" counts the 12 linux-run rows with missing targets plus PROP-eof-reached; M4 counts TEST-G0761 and TEST-W-gdb-d53. (TEST-W-gdb-063..072 are 10 rows, plus TEST-H0594 and TEST-H0596 = 12.)

## Rows checked clean (sample of the 125 in-scope rows with no finding)

Explicit file::symbol rows all verified present (EXECUTED): PROP-duration / PROP-hwdec-current / PROP-idle-active / PROP-media-title / PROP-metadata (`::publishOpenObservations`, GorAVEmbeddedSession.swift:496/830), PROP-pause (`::setPaused`, :898), PROP-time-pos (`::publishTime`, :913/1317), PROP-volume (`::setVolume`, :963). Also verified present: OpenURLRouter, SubtitleSidecarSession, SubtitleController, TapCropDetector, CropDetectionPump, TappedFrameLuma, AudioUnitSink, MediaInventory, AudioTrackPlan, ControlBus.swift, PresentationReceipt, ReceiptLedger, ViewOrientation, FrameTap, WindowModeController, CropController, HostTransform, ArchiveItemSource, YtdlpProcessSource, HLSVODSource, needsMegaResolver, and the 45 run/test targets not listed in 1b.

## Caveats

- All findings are against the public snapshot (manifest commit 07091c9c, named 984aa880 in the queue). Several rows cite products/updates (899d65ef, d5169d17, a34e2cd9, ...) that may be newer than the snapshot; on gorav main 48ebddcd the missing symbols/targets may exist. Main is not publicly readable, so that leg is NOT_RUN for every finding.
- No code was compiled or run (packet command: "no code run"). All "EXECUTED" labels above mean a read-only search of the snapshot tree was performed.
- sha/receipt strings in evidence (product/index/receipt hashes, codemagic URLs, bridge commit refs) are provenance pointers, not file/symbol evidence; they were not re-verified beyond the bridge repo itself being at f2bf138e.
