// WireGlyphRun.swift (in2-23). Pure, Foundation only, no CoreText, no AppKit.
// Whole-frame stamp list for the font-derived wireframe (WL-8). Builds on
// WireStroker (in2-10, one stamp per segment). Input: lines (p0, p1, weight
// 0...1, role) and glyph metrics. Output: the ordered stamp list for the frame,
// per-role groups, the variable-font axis value per stamp, and counts of what
// was removed (unstampable lines, capped lines).
// Order: stamps keep INPUT order (stable). Groups list roles in order of first
// appearance; each group holds indices into `stamps`, in input order.
// Removal: a line with non-finite weight or one WireStroker rejects (zero
// length, non-finite point, bad metrics, non-positive width) is removed and
// counted in `removedUnstampable`. Then, when more than `maxStamps` remain,
// the lowest weights are dropped first; equal weights drop the LATER input line
// first (the earlier line stays); the count is `droppedByCap`.
import Foundation

struct WireGlyphRun {
    struct Line: Equatable {
        var p0: WireStroker.Point, p1: WireStroker.Point
        var weight: Double            // 0...1; clamped for ranking and the axis value
        var role: String
        var lineWidth: Double? = nil  // nil = Config.defaultLineWidth
    }

    struct Config: Equatable {
        /// PROPOSAL: cap on stamps per frame. A 69-edge mesh plus 22 hand bones is 91, so 256 leaves room.
        var maxStamps: Int = 256
        /// PROPOSAL: variable-font weight axis range (same as WireFrameStep).
        var axisMin: Double = 100
        var axisMax: Double = 900
        /// PROPOSAL: stroke width in the same units as the points, for lines that give none.
        var defaultLineWidth: Double = 0.01
    }

    struct Entry: Equatable {
        let stamp: WireStroker.Stamp
        let role: String
        let weight: Double        // clamped 0...1
        let axis: Double          // variable-font axis value for this stamp
        let sourceIndex: Int      // index in the input lines
    }

    struct Group: Equatable { let role: String; let indices: [Int] }

    struct Output: Equatable {
        let stamps: [Entry]
        let groups: [Group]
        let removedUnstampable: Int
        let droppedByCap: Int
        let inputCount: Int
    }

    static func run(lines: [Line], glyph: WireStroker.GlyphMetrics, config: Config = Config()) -> Output {
        var kept: [Entry] = []
        var removed = 0
        for (i, l) in lines.enumerated() {
            guard l.weight.isFinite,
                  let axis = WireStroker.axisValue(weight: l.weight, axisMin: config.axisMin, axisMax: config.axisMax),
                  let st = WireStroker.stamp(.init(p0: l.p0, p1: l.p1, lineWidth: l.lineWidth ?? config.defaultLineWidth), glyph)
            else { removed += 1; continue }
            kept.append(Entry(stamp: st, role: l.role, weight: min(1, max(0, l.weight)), axis: axis, sourceIndex: i))
        }
        let cap = max(0, config.maxStamps)
        var dropped = 0
        if kept.count > cap {
            dropped = kept.count - cap
            // Lowest weight first; among equal weights the later input line goes first.
            let victims = Set(kept.sorted { a, b in a.weight != b.weight ? a.weight < b.weight : a.sourceIndex > b.sourceIndex }
                .prefix(dropped).map { $0.sourceIndex })
            kept = kept.filter { !victims.contains($0.sourceIndex) }
        }
        var order: [String] = []
        var idx: [String: [Int]] = [:]
        for (k, e) in kept.enumerated() {
            if idx[e.role] == nil { order.append(e.role) }
            idx[e.role, default: []].append(k)
        }
        return Output(stamps: kept, groups: order.map { Group(role: $0, indices: idx[$0]!) },
                      removedUnstampable: removed, droppedByCap: dropped, inputCount: lines.count)
    }
}
