// L2 presenter: telemetry counters mirroring KitDisplayTelemetry semantics
// 1:1 (GorAVMacShell/DisplaySink.swift) so the v1.4 comparison is
// field-for-field, plus presenter-specific counters. r3 (r2 finding 1):
// counters are SESSION-SCOPED - a recreated presenter starts a fresh
// session via beginSession() so no recreate inherits a dead session's
// numbers; lifetimeTotals() accumulates across sessions for the matrix.
// Pure Swift, no AppKit. AUTHORED NEW 2026-10-25, L2 lane.
import Foundation
