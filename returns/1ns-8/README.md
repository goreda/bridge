# 1ns-8 LEDGER evidence patch. Lab: 1ns.

Row: 1ns-8 (packets/dia-20261207-1415/1ns-8/TASK.md). Read-only, no code run, no push.
Base: bridge HEAD 2006f7c1f198fb4d3a0f16c10af90c340d57027e, ledger snapshots/LATEST/gorav/docs/LEDGER.tsv (snapshot manifest commit 07091c9c). gorav main 48ebddcd is not public, so nothing here was checked against main.

## Result

LEDGER-PATCH.tsv: 1 header line + 12 patch lines (13 lines total). Columns: row id, old evidence cell (column 7, whole), proposed cell. Only the evidence text changed, no state value touched. Old cells were read from the ledger and each new cell differs only by the replaced identifier. EXECUTED (python string replace on the ledger, then diff by eye of the identifier in each line).

Patched rows:
- 9 rows, `EmbeddedSession` -> `GorAVEmbeddedSession`: CAP-audio-track-switch, CAP-volume-mute, CAP-local-window, CMD-loadfile, CMD-seek, CMD-stop, CAP-source-http, CAP-frame-tap, CAP-multi-source-clock. Support: 1ns-4 found every cited member on GorAVEmbeddedSession (Sources/GorAVEmbeddedShell/GorAVEmbeddedSession.swift). Re-check EXECUTED this run: other ledger rows already use `GorAVEmbeddedSession`, and no standalone `EmbeddedSession` type exists in the snapshot.
- CMD-sub-add: `SubtitleSidecarSession.selectSubtitle(path:slot:)` -> `SubtitleSidecarSession.select(path:slot:)`. Support: Sources/GorAVSubtitles/SubtitleSidecarSession.swift:74 defines `select(path:slot:)` (EXECUTED grep this run).
- CAP-host-geometry-gate: `WindowModePlan/Controller source` -> `WindowModePlan.swift/WindowModeController source`.
- PROP-geometry: `WindowModePlan;` -> `WindowModePlan.swift;`. Support for both: file Sources/GorAVPlaybackCore/WindowModePlan.swift exists and WindowModeController exists; no type named WindowModePlan exists (EXECUTED).

## Untouched rows and reason (note: check on main)

The target is missing from the snapshot, so no fix is supported. A snapshot-only reading cannot say whether the row is wrong or the snapshot is older than main.
- 14 linux-run rows, run target absent from Sources/Tests/Package.swift: TEST-H0594, TEST-H0596, TEST-W-gdb-063, -064, -065, -066, -067, -068, -069, -070, -071, -072, TEST-G0761, TEST-W-gdb-d53. Check on main.
- PROP-video-aspect-override: cites `swift run aspect-fit-tests`, target absent. Check on main.
- CAP-host-geometry-gate (also patched above for the symbol name) and CAP-source-http (also patched above): the missing run target part (`aspect-fit-tests`, `TransportCaptureTests`) stays as is. Check on main.
- CAP-frame-tap: cites `retained-owner-tests` / `retained-owner-policy-tests`, absent. The type name is patched above; the target part stays. Check on main.
- CAP-metal-stage-list, ENGINE-E3-render-order: `RenderStageList` absent. Check on main.
- CAP-uniform-77, ENGINE-E3-uniform: `LookParameterBlock91` absent. Check on main.
- PROP-sub-text: `SubtitleCueDelivery` is only a comment (SubtitleCueOutput.swift:4); the type is `SubtitleCueOutput`, but the row says delivery with generation tags, so renaming would change the claim. Left for the desk or main.
- PROP-eof-reached: `markEndOfStream` absent; nearest are `.endOfStream` and `eofReached` in GorAVEmbeddedSession.swift. Picking one would be a guess, so unchanged. Check on main.

Accounting: 12 rows patched in total (9 type-name rows + CMD-sub-add + CAP-host-geometry-gate + PROP-geometry). Of the 26 missing-evidence rows from 1ns-4, 2 are fully fixed (CMD-sub-add, PROP-geometry; CAP-host-geometry-gate is fixed for the symbol only), the other rows stay unchanged and need a check on main.
