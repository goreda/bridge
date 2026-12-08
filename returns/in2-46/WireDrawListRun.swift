// WireDrawListRun.swift (in2-46). TEST SUPPORT ONLY, not product. Pure, Foundation only.
// Runs the in2-33 90-frame script inputs (Wire90Frames helpers) through WireFrameStep, builds the WireDrawList for each
// frame, takes the WireStroker stamp of every stamp item (run.stamps[sourceIndex].stamp) and rebuilds its quad with
// StampQuads, then reconciles every count with the frame's inputs. No product file is changed.
import Foundation

struct WireDrawListRun {
    struct Row: Equatable {
        let frame: Int
        let items: Int
        let triangles: Int          // mesh triangle items
        let stamps: Int             // stamp items
        let fillTriangles: Int      // triangles the fill computed
        let runStamps: Int          // stamps the run kept
        let droppedTriangles: Int
        let droppedStamps: Int
        let firstStamp: [StampQuads.Vec2]?
        let lastStamp: [StampQuads.Vec2]?
        let orderSignature: String  // item kind and source index, in list order
        let problems: [String]
        var text: String {
            func v(_ q: [StampQuads.Vec2]?) -> String { q.map { $0.map { String(format: "(%.4f,%.4f)", $0.x, $0.y) }.joined(separator: "") } ?? "-" }
            return String(format: "F%02d items=%d tri=%d stamps=%d fill=%d run=%d dropT=%d dropS=%d first=%@ last=%@ %@", frame, items, triangles, stamps,
                          fillTriangles, runStamps, droppedTriangles, droppedStamps, v(firstStamp), v(lastStamp), problems.isEmpty ? "ok" : "MISMATCH " + problems.joined(separator: "; "))
        }
    }

    static func run() -> [Row] {
        let step = WireFrameStep()
        var state = WireFrameStep.State()
        var rows: [Row] = []
        for f in 0..<Wire90Frames.frameCount {
            let hasHand = !Wire90Frames.handMissing(f)
            let overlap = Wire90Frames.handOverlapsFace(f)
            let raw: [Double] = Wire90Frames.poseOutlier(f) ? [5, 5, 5, 5, 5, 5] : [0, 0, 0, 0, 0, 0]
            let handBox: [Double]? = hasHand ? (overlap ? [0.4, 0.4, 0.3, 0.3] : [0.8, 0.8, 0.1, 0.1]) : nil
            var inp = WireFrameStep.Input(lastGoodPose: [0, 0, 0, 0, 0, 0], rawPose: raw, outlier: Wire90Frames.poseOutlier(f),
                                          faceBox: [0.3, 0.3, 0.4, 0.4], handJoints: hasHand ? Wire90Frames.handPoints(f) : nil,
                                          handBox: handBox, wireWeight: 0.5)
            inp.face = WireFrameStep.FaceState(elapsedMs: Double(f) * 33.0,
                                               headPose: Wire90Frames.poseMissing(f) ? nil : [0, 0, 0, 0, 0, 0],
                                               shape: [Double(f) * 0.01, 0.5],
                                               landmarkConfidence: Wire90Frames.lowConfidence(f) ? 0.2 : 0.9)
            let positions = Wire90Frames.meshPoints(f)
            inp.meshPoints = positions
            inp.meshZ = Wire90Frames.meshZ(f)
            inp.fill = TriangleShade()
            var cfg = WireGlyphRun.Config()
            if Wire90Frames.capSmall(f) { cfg.maxStamps = 40 }
            inp.glyphConfig = cfg
            let out = step.step(inp, state: state)
            state = out.state
            let list = WireDrawList.build(fill: out.fill, positions: positions, run: out.glyphRun, glyph: step.glyph)
            var problems: [String] = []
            let tris = list.items.filter { $0.kind == .meshTriangle }
            let sts = list.items.filter { $0.kind == .stamp }
            let fillN = out.fill?.triangles.count ?? 0
            let runN = out.glyphRun?.stamps.count ?? 0
            let nonFiniteTris = out.fill?.triangles.filter { $0.reason == .nonFinite }.count ?? 0
            if list.triangleInput != fillN { problems.append("triangleInput \(list.triangleInput) != fill \(fillN)") }
            if list.stampInput != runN { problems.append("stampInput \(list.stampInput) != run \(runN)") }
            if tris.count != fillN - list.droppedTriangles { problems.append("triangle items \(tris.count) != fill \(fillN) - dropped \(list.droppedTriangles)") }
            if sts.count != runN - list.droppedStamps { problems.append("stamp items \(sts.count) != run \(runN) - dropped \(list.droppedStamps)") }
            if list.droppedTriangles != nonFiniteTris { problems.append("dropped triangles \(list.droppedTriangles) != non-finite triangles in the fill \(nonFiniteTris)") }
            if list.droppedStamps != 0 { problems.append("dropped stamps \(list.droppedStamps)") }
            if let g = out.glyphRun, g.stamps.count + g.droppedByCap + g.removedUnstampable != g.inputCount { problems.append("run counts do not add up") }
            // every stamp item: the WireStroker stamp of the run, quad rebuilt, must equal the item's vertices
            if let g = out.glyphRun {
                for it in sts {
                    let s = g.stamps[it.sourceIndex].stamp
                    let q = StampQuads.quads([s], glyph: step.glyph)
                    if q.dropped != 0 || q.vertices != it.vertices { problems.append("stamp item \(it.sourceIndex) vertices differ from StampQuads of its stamp"); break }
                }
            }
            // order: triangles first, then stamps; triangles follow the fill drawOrder; stamps ascending
            if let k = list.items.firstIndex(where: { $0.kind == .stamp }), list.items[k...].contains(where: { $0.kind == .meshTriangle }) { problems.append("a triangle after a stamp") }
            if let fo = out.fill?.drawOrder, tris.map({ $0.sourceIndex }) != fo.filter({ i in tris.contains { $0.sourceIndex == i } }) { problems.append("triangles not in the fill drawOrder") }
            if sts.map({ $0.sourceIndex }) != sts.map({ $0.sourceIndex }).sorted() { problems.append("stamps not in run order") }
            let sig = list.items.map { ($0.kind == .meshTriangle ? "t" : "s") + String($0.sourceIndex) }.joined(separator: ",")
            rows.append(Row(frame: f, items: list.items.count, triangles: tris.count, stamps: sts.count, fillTriangles: fillN, runStamps: runN,
                            droppedTriangles: list.droppedTriangles, droppedStamps: list.droppedStamps,
                            firstStamp: sts.first?.vertices, lastStamp: sts.last?.vertices, orderSignature: sig, problems: problems))
        }
        return rows
    }

    /// FNV-1a over every frame's order signature: changes when the list order changes anywhere in the 90 frames.
    static func orderChecksum(_ rows: [Row]) -> String {
        var h: UInt64 = 0xcbf29ce484222325
        for r in rows { for b in (String(r.frame) + ":" + r.orderSignature + "|").utf8 { h = (h ^ UInt64(b)) &* 0x100000001b3 } }
        return String(h, radix: 16)
    }
}
