// GorAVSeekContract.swift v3 — shared seek contract, PROVIDER-ONLY scope (revise batch, v3 findings 1-8).
// Placement: Sources/GorAVNativeProbeKit/GorAVSeekContract.swift (explicit-sources target; Package.swift
// hunk by R2Y, sole Package.swift writer). Peer (goreda) sole-writes this file after Main's explicit start.
// Scope: the provider (FFmpeg) boundary only. Global commit / display reanchor / first-out / core ACK are
// NOT provider outcomes. NativeReady promises NATIVE REPOSITION + FLUSH ONLY - not target attainment,
// not a decoded PTS, never a global commit.

import Foundation

// MARK: - Errors

