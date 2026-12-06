import Foundation

/// Cited bounds loaded from kits/bounds-table/bounds.json (read-only).
/// Usage at the two call sites in main.swift (integrator applies; full file not in packet):
///   B1 resume waitFor timeout:        BoundsTable.shared.seconds("resume-after-pause landing")
///   B2 audio-landing waitFor timeout: BoundsTable.shared.seconds("post-seek audio landing")
