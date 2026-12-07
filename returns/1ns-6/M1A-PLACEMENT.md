# 1ns-6 M1A-PLACEMENT - where the three gorav log lines go (read-only placement)

Lab: 1ns. Row: 1ns-6 (packet packets/dia-20261207-1415/1ns-6/TASK.md). Read-only: no code change, no code run.
Source base read: bridge repo HEAD f2bf138e27a1b71567785dc0fb0f0efa679996cc, tree snapshots/LATEST/gorav. Provenance note (EXECUTED, manifest read): snapshots/LATEST/gorav/SNAPSHOT-MANIFEST.json pins source_commit 07091c9c06f7d036f8776d18458429a947b70b92, while the packet header names gorav main 48ebddcd16cfbf1d21389e8a34016bae3fdd8557 as base. Every file:line below is from the snapshot tree, which is the only copy of these sources on the bridge; if 48ebddcd has moved these files, the line numbers need a re-check against it.

Claim labels: EXECUTED = verified by direct source read of the named file at the bridge HEAD above. NOT_RUN = not compiled, not executed (packet command: no code run; prerequisite: Linux Swift 6.0.3 toolchain run by whoever integrates).

---

## Line 1: `[gorav] open`

Placement (EXECUTED): Sources/GorAVEmbeddedShell/GorAVEmbeddedSession.swift, function `open(path:)` (declared line 450), at the open commit point, lines 562-563:

    openedPath = path
    onEvent?(.opened)

Variable that holds the value: `openedPath` (the committed local path; the in-flight copy is the parameter `path`). This is the one point where open is known-good: it sits after `applyOrReport(.loadReady)` / `applyOrReport(.play)` (lines 556-557), after pump, observers and the seek bridge are started, and it is unreachable from the `catch` cleanup path. The second product open path, `open(url:selectedFilename:)` (line 723) via `openPreparedSource` / `openRemote`, commits at the same event, line 884 (`onEvent?(.opened)`); a line there covers remote/prepared opens.

Nearest existing logger call in this file: none - needs a logger (EXECUTED: GorAVEmbeddedSession.swift contains no print/Logger/os_log call). Nearest file with an existing logger for the same event: Sources/GorAVMacShell/ShellFrameSource.swift:722 `print("gorav play: video open ok (muxed admission passed)")`, the Mac-shell harness's video-open line, with the audio twin at line 726.

## Line 2: `[gorav] decode vt zero-copy=<yes/no> reason`

Placement (EXECUTED): Sources/GorAVMacShell/ShellFrameSource.swift, function `nextEventEnveloped(bridge:)` (the bound pull path), line 160:

    if let vt = await vtZeroCopyPayload(handle: f.handle, source: nativeOrigin, pts: Double(pts) / timeBaseDen) {

Variables that hold the value: `vtPayload` / `digest`. yes: line 165 sets `digest = "vt-zerocopy"` and the frame returns as `SourceFrame(..., vtPayload: vt)` (lines 192-195). no: line 167 takes `decoder.frameDigest(...)` and runs the CPU conversion, counted at line 185 (`decoder.l3NotePresentCPUYUVtoRGB`). The identical decision on the legacy pull path is at line 350 (yes at 352, no at 354); both placements or the shared helper `vtZeroCopyPayload` (line 287) cover every frame. First admitted frame after open is where yes/no first becomes true; at open itself only armed/attached is known.

Reason source (EXECUTED): the typed reason token already lives in the decoder session receipt, readable from this call site as `decoder.l3RunReport(session:)?.hardware?.fallbackReason` - accessor Sources/GorAVFFmpegAdapter/FFmpegSoftwareDecoder.swift:569, receipt field Sources/GorAVFFmpegAdapter/L3HardwareDecode.swift:38, ready-made receipt string `receiptLine()` at L3HardwareDecode.swift:44-45 (`VTRECEIPT hwdec=... fallback=...`). Existing token vocabulary (EXECUTED, each read at its note site): vt-unavailable-platform / vt-device-attach-failed (L3HardwareDecode.swift:126), vt-forced-receive-failure (141, 179), vt-frame-transfer-failed (154), vt-codec-open-failed (FFmpegSoftwareDecoder.swift, software-reopen path, line 948), vt-native-payload-refused (FFmpegSoftwareDecoder.swift:2065). nil reason plus a non-"vt-zerocopy" digest is the ordinary software path, per the comment at ShellFrameSource.swift:285-286, not a fallback.

Stale surface to be aware of (EXECUTED): GorAVEmbeddedSession.swift:1332 publishes `hwdec-current` as the constant string "no" at open (publishOpenObservations), with the comment at 1326-1328 that a future hwdec path must change this publish. The decoder in this snapshot already arms zero-copy (FFmpegSoftwareDecoder.swift:925) and attaches VT for policy-admitted codecs, so the open-time `[gorav] decode` line cannot reuse that constant; it must read the receipt.

Nearest existing logger call in this file: the file's `print("gorav play ...")` family, nearest to line 160 is line 722 (`print("gorav play: video open ok (muxed admission passed)")`); the 1 Hz heartbeat logger is at line 751.

## Line 3: `[gorav] present p95=<ms> over 10 s`

Placement (EXECUTED): Sources/GorAVMetalPresenter/core/MetalRenderer.swift, function `commitPresent(on:lease:overlayLease:ownsOverlayLease:d8ProbeID:)` (declared line 1423), at line 1496:

    cb.present(drawable)

Variable that holds the value: the per-frame present-submit timestamp is captured only under the GORAV_D8_PROBES build flag, line 1498 `let d8PresentIssued = D8Probes.now()`, stored with the frame's other stage stamps via `D8Probes.shared.submitted(...)` at lines 1550-1551. The row type (t0, wait, uploadEnd, encodeEnd, presentIssued, commitEnd) is Sources/GorAVPlaybackCore/PlaybackCore.swift:1578-1588, `snapshot()` at 1607-1609. A 10 s rolling p95 of present-stage time is computable from those rows as-is; outside the probe flag no present-duration measurement exists anywhere in the four modules (EXECUTED: searched GorAVPlaybackCore, GorAVEmbeddedShell, GorAVMetalPresenter, GorAVMacShell for p95/percentile/present-duration reads). The unconditional present-acceptance point, if the line must ship in non-probe builds, is Sources/GorAVMetalPresenter/core/MetalPresenter.swift:361 `case .submitted:` (ticketed twin at line 448), where today only the visibleUploads counter moves; a plain wall-clock present-interval series could be kept there with no behaviour change.

Nearest existing logger call in this file: none - needs a logger (EXECUTED: MetalRenderer.swift has no print/Logger call; MetalPresenter.swift has none either). Nearest file with an existing logger, same module: Sources/GorAVMetalPresenter/core/GorAVMetalShellApp.swift:138, the 1 Hz heartbeat `print("gorav play-metal hb ...")`. Ten heartbeat ticks are the existing 10 s cadence, so the rolling p95 line rides that logger with no new timer. Same heartbeat family on the Mac-shell path: ShellFrameSource.swift:751.

---

## Summary table

| Log line | File:line | Variable | Logger in that file |
| --- | --- | --- | --- |
| `[gorav] open` | GorAVEmbeddedShell/GorAVEmbeddedSession.swift:562-563 (twin :884) | `openedPath` | none: needs a logger; nearest ShellFrameSource.swift:722 |
| `[gorav] decode vt zero-copy=<yes/no> reason` | GorAVMacShell/ShellFrameSource.swift:160 (legacy twin :350) | `digest` / `vtPayload`; reason `decoder.l3RunReport(session:)?.hardware?.fallbackReason` | yes, `print("gorav play ...")`, nearest :722 |
| `[gorav] present p95=<ms> over 10 s` | GorAVMetalPresenter/core/MetalRenderer.swift:1496 (probe stamp :1498; unconditional accept MetalPresenter.swift:361) | `d8PresentIssued` via `D8Probes.shared` rows (probe builds only) | none: needs a logger; nearest GorAVMetalShellApp.swift:138 (1 Hz heartbeat) |

Compile/test status: NOT_RUN - the packet command is "no code run"; nothing here was compiled or executed. Prerequisite for any compile claim: Linux Swift 6.0.3, Foundation only, run by the integrator. All placement claims above are EXECUTED source reads at bridge HEAD f2bf138e27a1b71567785dc0fb0f0efa679996cc.
