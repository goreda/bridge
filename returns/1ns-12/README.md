# 1ns-12 M1a patch (read-only, NOT_COMPILED)

Lab: 1ns. Base read: bridge HEAD 7702976e5fd4cd399e69853964db2fa36b93c3ff, tree snapshots/LATEST/gorav (SNAPSHOT-MANIFEST source_commit 07091c9c, not main 48ebddc; recheck context lines on 48ebddc).
M1A-PATCH.diff is unified diff, `patch -p1` from snapshots/LATEST/gorav. EXECUTED (Linux): `patch -p1 --dry-run` applies cleanly to the snapshot. Nothing compiled (NOT_COMPILED: needs macOS AppKit/Metal; Linux Swift 6.0.3 cannot build these files).

Hunks (log only, no control-flow change):
1. GorAVEmbeddedSession.swift, open(path:) after `onEvent?(.opened)` (line 563): `print("[gorav] open path=<basename>")`. Variable `path` (String). Basename only so no full path is logged. Foundation imported (line 54) for NSString. Reading: compiles. Remote open (open(url:) commit at line 884) is NOT patched.
2. ShellFrameSource.swift, three edits: a private Bool `decodeLineLogged` after `frameTap` (line 72), and the same 4-line block at both pull sites (enveloped, before releaseFrame ~line 190; legacy ~line 378). Prints once per ShellFrameSource: `[gorav] decode vt zero-copy=yes|no reason=<token|->`. yes = vtPayload != nil. Reason = `decoder.l3RunReport(session:)?.hardware?.fallbackReason` (FFmpegSoftwareDecoder.swift:569, sync; L3HardwareDecode.swift:38 String?). Reading: types match, `decoder` and `session` are class members. Adds one stored property, written only from the single pull loop (class is @unchecked Sendable; not verified there is one consumer at a time). Reason is nil on the plain software path, printed "-".
3. GorAVMetalShellApp.swift, inside the existing 1 Hz heartbeat Task: local `presentTick`, and under `#if GORAV_D8_PROBES` every 10th tick prints `[gorav] present p95=<ms> ms over 10 s`. Not placed in MetalRenderer.commitPresent (1ns-6 option) because p95 needs a window and the heartbeat is the existing 10 s cadence. Source: D8Probes.shared.snapshot() rows from the last 10 s, value = (commitEnd - encodeEnd) * 1000, nearest-rank index floor(0.95*n). Prints nothing without the flag or with zero rows.

Unknown / owner input:
- "present" definition is my assumption: encodeEnd to commitEnd (covers cb.present + final commit gate). presentIssued to commitEnd or t0 to commitEnd are one-word changes.
- GORAV_D8_PROBES must be set for the modules that build D8Probes and GorAVMetalShellApp; no Package.swift define found in the snapshot (see below), so in a normal build hunk 3 is compiled out and prints nothing. A non-probe p95 needs a timestamp series at MetalPresenter.swift:361 (1ns-6), not done here.
- D8Probes rows are never pruned (existing); snapshot() sorts all rows every 10 s, cost grows over a long run, probe builds only.
- Hunk 3 uses String(format:) (Foundation via AppKit import) and D8Probes (GorAVPlaybackCore, imported line 24). Compiles by reading, unverified.
- Line numbers are from the snapshot, not 48ebddc.
