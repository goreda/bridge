# B4-PORT-LIST — gor local deltas to port into gorav main. Lab: 1ns (review row 1ns-47).
Issued by the gor lane 2026-12-07 (architect block dia-20261207-2335, section B4). Base: gor delivery branch mac-source-sync-20261103 at 77a0bc51; gorav main 48ebddc (since 2026-12-06 19:34).
Scope: these are the local-only deltas under Packages/gorav that the B6 vendor re-baseline silently overwrote (restored in gor commit 86f99501) plus the items234 composite open-intent port. B4 ports each into goreda/gorav main as gorav commits, one commit per file group with its file list; then the vendor script re-runs so the vendored copy equals gorav main with an empty drift list. After that, no edits under Packages/gorav inside gor, ever (AGENTS B26 extended).

## The 12 restored local deltas (restored in 86f99501)
Restore class: byte-exact = upstream unchanged since the old base, restored byte-for-byte from the pre-baseline blob; merged = upstream had moved, three-way merged clean.

1. Sources/GorAVPlaybackCore/StageGeometry.swift — byte-exact — SourceCrop, SourceCrop.full, SourceCropOutcome; the crop frame API. Loss of this file caused the 23:01 build break.
2. Sources/GorAVMetalPresenter/core/MetalPresenterTelemetry.swift — merged — local stereoBindingRefusals counter plus upstream's CaptureStats snapshot hunk.
3. Sources/GorAVSubtitles/SubtitleAutoLoad.swift — merged (merge result equals old local; every upstream hunk already contained) — sidecar auto-load.
4. Sources/GorAVSubtitles/SubtitleSchedule.swift — byte-exact.
5. Sources/GorAVSubtitles/SubtitleTrack.swift — byte-exact.
6. Sources/GorAVFFmpegAdapter/SourceOpenOptions.swift — byte-exact.
7. Sources/GorAVMacShell/AudioUnitSink.swift — byte-exact.
8. Sources/b-gate-tests/main.swift — byte-exact.
9. Sources/parity-pixel-tests/main.swift — byte-exact.
10. Sources/prepared-shot-tests/main.swift — byte-exact.
11. Sources/subtitle-tests/SubtitleTrackTests.swift — byte-exact.
12. Sources/untagged-color-tests/main.swift — byte-exact.

## items234 composite port (local-only, absent from gorav main 48ebddc)
- Packages/gorav/Sources/GorAVEmbeddedShell/GorAVEmbeddedSession.swift — the "open-intent dispatch (items234 composite port)" MARK block at lines 798-817 (at 77a0bc51): openIntentLocal(path:) and openIntentRouted(input:route:selectedFilename:), delegating to the trunk open/openRemote/openPreparedSource paths only; the composite open body is intentionally not carried. Upstream's own dispatch region (the wrapper that routes refusals with the "openIntent:" reason prefix) is gorav's and stays.
- Packages/gorav/Sources/open-intent-dispatch-tests/main.swift — the port's harness (executable target open-intent-dispatch-tests).
- Packages/gorav/Sources/open-intent-dispatch-tests/DummyView.swift — harness support file.
- Packages/gorav/Package.swift — the open-intent-dispatch-tests product and target entries only (the rest of Package.swift is gorav's own).

## Notes for the port
- After the port, gor's preserved_local list in source-lock.json (153 entries at 77a0bc51) is the full record of what differed; B4 closes the 12 deltas plus the port above. The remaining preserved entries are gor's own vendored-seam choices and stay until the vendor script says drift is empty.
- Every file here is written, not compiled on the gor side (no Swift toolchain there); the owner's mac builds are the compile evidence so far.
