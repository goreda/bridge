// WireFrameStep.swift
// One pure frame step composing FaceHold (in2-7), HandDepthStyle (in2-8) and
// WireStroker (in2-10). Plain structs in and out. No AppKit, no drawing.
// Packet: in2-12, r2 in2-21: crop window with a mode parameter. r3 in2-25: composes WireGlyphRun (in2-23) and FaceHoldMachine (in2-24). r3 part 2 in2-28: optional mesh fill (WireFrameFill). r3 part 3 in2-38: fillWinding. in2-39: CropConfig. Lab: in2.
import Foundation

struct WireFrameStep {
    struct Input {
        var lastGoodPose: [Double]      // 6 channels, last accepted
        var rawPose: [Double]           // 6 channels, this frame
        var outlier: Bool               // verdict from PoseContinuity.accept
        var faceBox: [Double]           // [x, y, w, h]
        var handJoints: [HandPoint]?    // 21 joints, nil = no hand
        var handBox: [Double]?          // nil = no hand
        var wireWeight: Double          // 0...1
        // r2 (in2-21). All defaulted, so the r1 call sites compile and behave as before.
        /// Crop model for the camera picture. Default centreCover (shipped behaviour). goreda and the owner pick later.
        var cropMode: CropMode = .centreCover
        /// Tracked centre in PICTURE units (0...1, x 0 = left, y 0 = top). Read only when cropMode is .tracked.
        var trackedCentre: TrackedCentre = TrackedCentre(x: 0.5, y: 0.5)
        /// Visible window (view coordinates). nil = no crop request, Output.picture is nil.
        var cropWindow: WireCropVariants.Rect? = nil
        /// Camera picture width / height. Default 16/9 as WireShape.aspect.
        var cropAspect: Double = 16.0 / 9.0
        /// in2-39: the crop model as one named value over cropMode, trackedCentre and cropAspect.
        var crop: CropConfig {
            get { CropConfig(mode: cropMode, trackedCentre: trackedCentre, aspect: cropAspect) }
            set { cropMode = newValue.mode; trackedCentre = newValue.trackedCentre; cropAspect = newValue.aspect }
        }
        /// r3: face state for the hold machine. nil = no machine output, machine state untouched.
        var face: FaceState? = nil
        /// r3: mesh role positions (WireStroker points keyed by mesh role). With glyphConfig set, every edge of
        /// MeshTriangles.edgeNames whose two roles are both present becomes a line (weight meshWeight, role "mesh").
        var meshPoints: [String: WireStroker.Point]? = nil
        /// r3: weight (0...1) given to mesh lines. PROPOSAL 0.5.
        var meshWeight: Double = 0.5
        /// r3: stamp list switch and parameters. nil = no stamp list (default).
        var glyphConfig: WireGlyphRun.Config? = nil
        /// r3 part 2 (in2-28): mesh fill. nil (default) = off, Output.fill nil, nothing else changes.
        /// Uses meshPoints for x, y and meshZ for z.
        var fill: TriangleShade? = nil
        /// z per mesh role (optional per role). Read only when fill is set.
        var meshZ: [String: Double]? = nil
        /// r3 part 3 (in2-38): triangle winding for the fill. Default .sorted (earlier behaviour). Read only when fill is set.
        var fillWinding: WireFrameFill.Winding = .sorted
    }

    /// r3 (in2-25): face state for FaceHoldMachine. The face box and hand box are the existing
    /// `faceBox` and `handBox` fields. nil (default) = machine not run, r2 behaviour.
    struct FaceState {
        var elapsedMs: Double               // injected clock, milliseconds
        var headPose: [Double]?             // nil = no pose (the face fails)
        var shape: [Double]?                // face shape this frame
        var landmarkConfidence: Double
    }

    enum CropMode: String { case centreCover, tracked }
    struct TrackedCentre: Equatable { var x: Double; var y: Double }

    /// in2-39: the crop model as ONE named value. `Input.crop` reads and writes the three existing fields
    /// (cropMode, trackedCentre, cropAspect), so there is no second copy and the earlier call sites are unchanged.
    /// Default = centreCover, centre 0.5/0.5, aspect 16/9 (the shipped behaviour). goreda and the owner pick later.
    struct CropConfig: Equatable {
        var mode: CropMode = .centreCover
        var trackedCentre: TrackedCentre = TrackedCentre(x: 0.5, y: 0.5)
        var aspect: Double = 16.0 / 9.0
        static let centreCover = CropConfig()
        static func tracked(x: Double, y: Double, aspect: Double = 16.0 / 9.0) -> CropConfig {
            CropConfig(mode: .tracked, trackedCentre: TrackedCentre(x: x, y: y), aspect: aspect)
        }
    }

    /// State carried from the previous frame.
    struct State: Equatable {
        var framesHeld: Int = 0
        /// r3: FaceHoldMachine state, carried frame to frame.
        var faceMachine: FaceHoldMachine.State = .init()
    }

    struct Output {
        let hold: FaceHold.Result
        let bones: [HandDepthStyle.Bone]
        let palm: [Int]?
        /// One stamp per bone, aligned with `bones` (nil when the stroker rejects the segment).
        let stamps: [WireStroker.Stamp?]
        /// Variable-font axis value for the wire weight (nil on non-finite weight).
        let axis: Double?
        var state: State
        /// r3: the face hold machine's decision with its log text; nil when no face state was given.
        var faceHold: FaceHoldMachine.Output? = nil
        /// r3: whole-frame stamp list (hand bones then mesh edges); nil unless glyphConfig was given.
        var glyphRun: WireGlyphRun.Output? = nil
        /// r3: mesh edges left out because a role had no position (counted, not silent).
        var meshEdgesSkipped: Int = 0
        /// r3 part 2: per-triangle brightness and back-to-front draw order; nil unless Input.fill was given.
        var fill: WireFrameFill.Output? = nil
        /// Picture rectangle in view coordinates from the chosen variant; nil when no cropWindow was given.
        /// Computed on every path, including no hand and non-finite hand input (the crop does not depend on the hand).
        let picture: WireCropVariants.Rect?
    }

    let faceHold: FaceHold
    let depthStyle: HandDepthStyle
    let glyph: WireStroker.GlyphMetrics
    /// PROPOSAL: variable-font weight axis range for the wire weight.
    let axisMin: Double = 100
    let axisMax: Double = 900

    init(faceHold: FaceHold = FaceHold(),
         depthStyle: HandDepthStyle = HandDepthStyle(),
         glyph: WireStroker.GlyphMetrics = .init(advanceWidth: 0.26, glyphHeight: 0.70, glyphWidth: 0.10, ascent: 0.80, descent: 0.20)) {
        self.faceHold = faceHold
        self.depthStyle = depthStyle
        self.glyph = glyph
    }

    func step(_ input: Input, state: State) -> Output {
        var out = stepR2(input, state: state)
        // The r2 step builds its next State from framesHeld only; carry the machine state through.
        out.state.faceMachine = state.faceMachine
        if let f = input.face {
            let r = FaceHoldMachine().step(.init(clockMs: f.elapsedMs, headPose: f.headPose, shape: f.shape,
                                                  faceBox: input.faceBox, handBox: input.handBox,
                                                  landmarkConfidence: f.landmarkConfidence), state: state.faceMachine)
            out.faceHold = r
            out.state.faceMachine = r.state
        }
        if let cfg = input.glyphConfig {
            var lines: [WireGlyphRun.Line] = []
            if let joints = input.handJoints, joints.count == HandDepthStyle.jointOrder.count, !out.bones.isEmpty {
                for b in out.bones {
                    let p0 = joints[b.from], p1 = joints[b.to]
                    lines.append(.init(p0: .init(x: p0.x, y: p0.y), p1: .init(x: p1.x, y: p1.y), weight: b.style.alpha, role: "hand", lineWidth: b.style.width))
                }
            }
            var skipped = 0
            if let mp = input.meshPoints {
                for (a, b) in MeshTriangles.edgeNames {
                    if let pa = mp[a], let pb = mp[b] { lines.append(.init(p0: pa, p1: pb, weight: input.meshWeight, role: "mesh")) } else { skipped += 1 }
                }
            }
            out.glyphRun = WireGlyphRun.run(lines: lines, glyph: glyph, config: cfg)
            out.meshEdgesSkipped = skipped
        }
        if let shade = input.fill {
            out.fill = WireFrameFill.compute(positions: input.meshPoints ?? [:], z: input.meshZ, shade: shade, winding: input.fillWinding)
        }
        return out
    }

    private func stepR2(_ input: Input, state: State) -> Output {
        let hold = faceHold.decide(lastGood: input.lastGoodPose, raw: input.rawPose,
                                   faceBox: input.faceBox, handBox: input.handBox,
                                   outlier: input.outlier, framesHeldSoFar: state.framesHeld)
        let next = State(framesHeld: hold.framesHeld)
        let picture: WireCropVariants.Rect? = input.cropWindow.map { w in
            switch input.cropMode {
            case .centreCover: return WireCropVariants.centreCover(aspect: input.cropAspect, in: w)
            case .tracked: return WireCropVariants.trackedCover(aspect: input.cropAspect, in: w,
                                                                centreX: input.trackedCentre.x, centreY: input.trackedCentre.y)
            }
        }
        let axis = WireStroker.axisValue(weight: input.wireWeight, axisMin: axisMin, axisMax: axisMax)
        // Missing hand: output equals the face path only.
        guard let joints = input.handJoints, joints.count == HandDepthStyle.jointOrder.count else {
            return Output(hold: hold, bones: [], palm: nil, stamps: [], axis: axis, state: next, picture: picture)
        }
        // Non-finite input: no hand output (the hold decision already names it).
        let finite = joints.allSatisfy { $0.x.isFinite && $0.y.isFinite }
            && input.wireWeight.isFinite
        guard finite else {
            return Output(hold: hold, bones: [], palm: nil, stamps: [], axis: axis, state: next, picture: picture)
        }
        let bones = depthStyle.bones(joints: joints)
        let stamps: [WireStroker.Stamp?] = bones.map { b in
            let p0 = joints[b.from], p1 = joints[b.to]
            let seg = WireStroker.Segment(p0: .init(x: p0.x, y: p0.y), p1: .init(x: p1.x, y: p1.y),
                                          lineWidth: b.style.width)
            return WireStroker.stamp(seg, glyph)
        }
        return Output(hold: hold, bones: bones, palm: depthStyle.palmPolygon(joints: joints),
                      stamps: stamps, axis: axis, state: next, picture: picture)
    }
}

// MARK: - WireFrameFill.swift

// WireFrameFill.swift (in2-28, r2 in2-38: winding parameter). Pure, Foundation only. The optional mesh-fill output for
// WireFrameStep: for each triangle of the face-mesh table (MeshTriangles.triangles, 8 faces)
// a brightness 0...1 and reason from TriangleShade (in2-22), plus the back-to-front draw order
// by mean z. Separate file so WireFrameStep.swift stays small.
// Vertex order of a triangle is the sorted role order of MeshTriangles.Triangle (a, b, c), so
// winding follows the role names: a mesh whose roles run counter-clockwise in sorted order
// faces the viewer (+z). PROPOSAL / flag: the real product winding is not read from the product.
// r2 (in2-38): `Winding` chooses the vertex order handed to TriangleShade: .sorted (default, the order above) or
// .reversed (c, b, a). Reversed turns every front-facing triangle into a back-facing one and the other way round;
// the triangles keep their sorted role lists and their table order, and the draw order (mean z) does not change.
// Which one the product needs is for goreda and the owner; the default is the r1 behaviour.
// A role with no position counts as a non-finite vertex: brightness is TriangleShade's fallback
// with reason "non-finite vertex" (and that triangle has no mean z, so it draws first).
// A role with a position but no z gives TriangleShade's missing-z constant (default 1.0).

struct WireFrameFill {
    /// Vertex order used for the shade. PROPOSAL default .sorted (r1 behaviour).
    enum Winding: Equatable { case sorted, reversed }

    struct Triangle: Equatable {
        let roles: [String]
        let brightness: Double
        let reason: TriangleShade.Reason
        let meanZ: Double?
    }
    struct Output: Equatable {
        let triangles: [Triangle]
        /// Indices into `triangles`, back to front (ascending mean z, stable for equal z).
        let drawOrder: [Int]
    }

    /// positions: mesh role -> point; z: mesh role -> z (a role may have a position and no z).
    static func compute(positions: [String: WireStroker.Point], z: [String: Double]?, shade: TriangleShade,
                        winding: Winding = .sorted) -> Output {
        var tris: [Triangle] = []
        for t in MeshTriangles.triangles {
            let pts: [TriangleShade.Point] = t.roles.map { role in
                guard let p = positions[role] else { return TriangleShade.Point(.nan, .nan) }
                return TriangleShade.Point(p.x, p.y, z?[role])
            }
            let r = winding == .sorted ? shade.shade(pts[0], pts[1], pts[2]) : shade.shade(pts[2], pts[1], pts[0])
            tris.append(Triangle(roles: t.roles, brightness: r.brightness, reason: r.reason,
                                 meanZ: TriangleShade.meanZ(pts[0], pts[1], pts[2])))
        }
        return Output(triangles: tris, drawOrder: TriangleShade.drawOrder(meanZ: tris.map { $0.meanZ }))
    }
}

// MARK: - StampQuads.swift

// StampQuads.swift (in2-31, A1, WL-8). Pure, Foundation only, no drawing, no CoreText.
// WireStroker.Stamp (translation, rotation, scaleLength, scaleWidth) to a quad: 4 vertices
// and 6 triangle indices per stamp, in stamp order, in the stamp's own (view) coordinates.
// Geometry: the | glyph box is glyphWidth x glyphHeight, centred on the stamp translation,
// rotated by `rotation` (CCW radians from the glyph's vertical axis to the segment direction,
// as WireStroker defines it), scaled scaleWidth across and scaleLength along. So the half
// sizes are hw = scaleWidth * glyphWidth / 2 (the line width / 2) and hl = scaleLength *
// glyphHeight / 2 (the segment length / 2). With d = (-sin r, cos r) the along axis (the
// segment direction p0 -> p1) and n = (cos r, sin r) the across axis:
//   v0 = c - n*hw - d*hl   v1 = c + n*hw - d*hl     (the p0 end: midpoint of v0 v1 is p0)
//   v2 = c + n*hw + d*hl   v3 = c - n*hw + d*hl     (the p1 end: midpoint of v2 v3 is p1)
// Indices per quad k (base 4k): [0,1,2, 0,2,3] + base, same winding for every quad.
// A stamp with a non-finite field, or a metrics value that is non-finite or <= 0, is dropped and
// counted; kept quads are numbered densely (indices never point at a dropped quad).
// Order, cap and groups come from WireGlyphRun unchanged: this file only maps stamps.

struct StampQuads {
    struct Vec2: Equatable { let x: Double, y: Double }

    struct Output: Equatable {
        let vertices: [Vec2]          // 4 per kept stamp
        let indices: [UInt32]         // 6 per kept stamp
        let sourceIndex: [Int]        // input index of each kept stamp
        let dropped: Int              // non-finite or unusable stamps
    }

    static func quads(_ stamps: [WireStroker.Stamp], glyph: WireStroker.GlyphMetrics) -> Output {
        var v: [Vec2] = [], idx: [UInt32] = [], src: [Int] = [], dropped = 0
        let metricsOK = glyph.glyphWidth.isFinite && glyph.glyphWidth > 0 && glyph.glyphHeight.isFinite && glyph.glyphHeight > 0
        v.reserveCapacity(stamps.count * 4); idx.reserveCapacity(stamps.count * 6)
        for (i, s) in stamps.enumerated() {
            let t = s.translation
            guard metricsOK, t.x.isFinite, t.y.isFinite, s.rotation.isFinite,
                  s.scaleLength.isFinite, s.scaleLength > 0, s.scaleWidth.isFinite, s.scaleWidth > 0 else { dropped += 1; continue }
            let hw = s.scaleWidth * glyph.glyphWidth / 2, hl = s.scaleLength * glyph.glyphHeight / 2
            let nx = cos(s.rotation), ny = sin(s.rotation)        // across
            let dx = -sin(s.rotation), dy = cos(s.rotation)       // along, p0 -> p1
            let c = Vec2(x: t.x, y: t.y)
            let q = [
                Vec2(x: c.x - nx * hw - dx * hl, y: c.y - ny * hw - dy * hl),
                Vec2(x: c.x + nx * hw - dx * hl, y: c.y + ny * hw - dy * hl),
                Vec2(x: c.x + nx * hw + dx * hl, y: c.y + ny * hw + dy * hl),
                Vec2(x: c.x - nx * hw + dx * hl, y: c.y - ny * hw + dy * hl),
            ]
            guard q.allSatisfy({ $0.x.isFinite && $0.y.isFinite }) else { dropped += 1; continue }   // overflow guard
            let base = UInt32(v.count)
            v.append(contentsOf: q)
            idx.append(contentsOf: [base, base + 1, base + 2, base, base + 2, base + 3])
            src.append(i)
        }
        return Output(vertices: v, indices: idx, sourceIndex: src, dropped: dropped)
    }

    /// From a WireGlyphRun result: stamps in the run's order, nothing reordered or recounted.
    static func quads(_ run: WireGlyphRun.Output, glyph: WireStroker.GlyphMetrics) -> Output {
        quads(run.stamps.map { $0.stamp }, glyph: glyph)
    }
}

// MARK: - WireCropVariants.swift

// WireCropVariants.swift (in2-17). Pure, Foundation only (own Rect, no
// CoreGraphics). The two crop models for the film-frame camera picture, as
// functions of the same input, so the owner can compare them:
//   centreCover: WireGeometry.cover restated (smallest rectangle of the
//     aspect that covers `rect`, centred). The shipped behaviour, pinned by
//     in2-11 WireFitFixtures.
//   trackedCover: same picture size, but the visible window is centred on a
//     tracked point (cx, cy) of the PICTURE, each 0...1, cx 0 = left,
//     cy 0 = top (picture units, y down, as WireShape points). The window
//     centre is clamped so the window stays inside the picture, so the
//     crop never leaves the frame. NOT a restatement of the shader's
//     crop-fit target_x/y: those semantics are not in the packet, so the
//     tracked centre is defined here, not read from the shader.
// Output rect = the picture's rectangle in view coordinates (origin
// bottom-left, as viewPoint uses). `rect` is the visible window.
// Non-finite centre components fall back to 0.5 on that axis; out-of-range
// components clamp to 0...1 before the window clamp. Degenerate input
// (aspect <= 0, rect without area) returns `rect`, like cover.
// On an axis where the picture is no larger than `rect` the clamp leaves one
// position, so the two variants can only differ on the overflow axis.

enum WireCropVariants {
    struct Rect: Equatable {
        let x: Double, y: Double, width: Double, height: Double
        var midX: Double { x + width / 2 }
        var midY: Double { y + height / 2 }
        var maxX: Double { x + width }
        var maxY: Double { y + height }
    }

    /// Picture size that covers `rect` at `aspect`.
    private static func pictureSize(aspect: Double, in rect: Rect) -> (w: Double, h: Double) {
        if rect.width / rect.height > aspect { return (rect.width, rect.width / aspect) }
        return (rect.height * aspect, rect.height)
    }

    static func centreCover(aspect: Double, in rect: Rect) -> Rect {
        guard aspect > 0, rect.width > 0, rect.height > 0 else { return rect }
        if rect.width / rect.height > aspect {
            let height = rect.width / aspect
            return Rect(x: rect.x, y: rect.midY - height / 2, width: rect.width, height: height)
        }
        let width = rect.height * aspect
        return Rect(x: rect.midX - width / 2, y: rect.y, width: width, height: rect.height)
    }

    static func trackedCover(aspect: Double, in rect: Rect, centreX: Double, centreY: Double) -> Rect {
        guard aspect > 0, rect.width > 0, rect.height > 0 else { return rect }
        let p = pictureSize(aspect: aspect, in: rect)
        func unit(_ v: Double) -> Double { v.isFinite ? min(1, max(0, v)) : 0.5 }
        // Window centre in picture points, kept inside the picture.
        let cx = min(max(unit(centreX) * p.w, rect.width / 2), p.w - rect.width / 2)
        let cy = min(max(unit(centreY) * p.h, rect.height / 2), p.h - rect.height / 2)
        // The window centre sits on the rect centre; picture y runs down, view y runs up.
        return Rect(x: rect.midX - cx, y: rect.midY + cy - p.h, width: p.w, height: p.h)
    }

    /// True when the picture covers the window on both axes (eps tolerance).
    static func covers(_ picture: Rect, _ window: Rect, eps: Double = 1e-9) -> Bool {
        picture.x <= window.x + eps && picture.y <= window.y + eps
            && picture.maxX >= window.maxX - eps && picture.maxY >= window.maxY - eps
    }
}

// MARK: - WireStroker.swift

// WireStroker.swift
// Pure geometry for the experimental 'font derived wf': one stamp that
// stretches the vertical | glyph over a segment, plus the wire-weight to
// variable-font axis mapping. Foundation only: no CoreText, no AppKit.
// The macOS drawing step stays with goreda.
// Packet: in2-10 (dia-20261207-1415). Lab: in2.

struct WireStroker {
    struct Point: Equatable {
        let x: Double
        let y: Double
    }

    /// A wire segment and the line width it is stroked at.
    struct Segment: Equatable {
        let p0: Point
        let p1: Point
        let lineWidth: Double
    }

    /// Metrics of the | glyph and its font, in glyph units.
    struct GlyphMetrics: Equatable {
        let advanceWidth: Double
        let glyphHeight: Double   // height of the | glyph box
        let glyphWidth: Double    // width of the | glyph box
        let ascent: Double
        let descent: Double
    }

    /// One stamp: place the | glyph so its box covers the segment end to end.
    /// The glyph box is centered at `translation`, rotated by `rotation`
    /// (radians, CCW, from the glyph's vertical axis to the segment direction),
    /// scaled `scaleLength` along the segment and `scaleWidth` across it.
    struct Stamp: Equatable {
        let translation: Point
        let rotation: Double
        let scaleLength: Double   // segment length / glyph height
        let scaleWidth: Double    // line width / glyph width
    }

    /// The stamp for one segment, or nil for zero-length, non-finite or
    /// non-positive-metric input.
    static func stamp(_ s: Segment, _ g: GlyphMetrics) -> Stamp? {
        let dx = s.p1.x - s.p0.x, dy = s.p1.y - s.p0.y
        let length = (dx * dx + dy * dy).squareRoot()
        guard length.isFinite, length > 0,
              s.lineWidth.isFinite, s.lineWidth > 0,
              g.advanceWidth.isFinite, g.advanceWidth > 0,
              g.glyphHeight.isFinite, g.glyphHeight > 0,
              g.glyphWidth.isFinite, g.glyphWidth > 0,
              g.ascent.isFinite, g.descent.isFinite else { return nil }
        return Stamp(
            translation: Point(x: (s.p0.x + s.p1.x) / 2, y: (s.p0.y + s.p1.y) / 2),
            rotation: atan2(dy, dx) - .pi / 2,   // glyph is vertical; align it to the segment
            scaleLength: length / g.glyphHeight,
            scaleWidth: s.lineWidth / g.glyphWidth
        )
    }

    /// Covered segment length of a stamp (must equal |p1 - p0|).
    static func coveredLength(_ stamp: Stamp, _ g: GlyphMetrics) -> Double {
        stamp.scaleLength * g.glyphHeight
    }

    /// Map a wire weight (0...1, WireWeight in Wireframe.swift line 481) to a
    /// variable-font axis value in [axisMin, axisMax]: clamped, monotonic.
    static func axisValue(weight: Double, axisMin: Double, axisMax: Double) -> Double? {
        guard weight.isFinite, axisMin.isFinite, axisMax.isFinite, axisMax >= axisMin else { return nil }
        let w = min(1, max(0, weight))
        return axisMin + w * (axisMax - axisMin)
    }
}

// MARK: - WireGlyphRun.swift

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

// MARK: - TriangleShade.swift

// TriangleShade.swift (in2-22). Pure, Foundation only. Per-triangle brightness
// 0...1 from the triangle normal and a light direction, plus a back-to-front
// draw order by mean z. Builds on MeshTriangles (in2-9 r2): the triangle table
// supplies the faces, this file supplies the shading and the order.
// Conventions (all PROPOSAL, goreda and the owner pick; none read from the product):
//   - Normal = (p1 - p0) x (p2 - p0) in the axes given, so winding sets the sign.
//   - The viewer looks down -z: +z points at the viewer, larger z is nearer.
//   - Light direction = the vector from the surface TOWARD the light. It need not
//     be unit length; it is normalised here. Default (0, 0, 1): light at the viewer.
//   - Brightness = max(0, n.L) for a unit normal n (Lambert, no ambient term).
//   - Back-facing (normal z < 0) gives 0.0. Edge-on (normal z == 0) counts as front.
//   - Missing z on any vertex: constant `missingZValue`, default 1.0 (PROPOSAL).
//   - Degenerate (area below `minArea`) or non-finite input or unusable light:
//     a fixed value with a reason, never NaN, never a crash.

struct TriangleShade {
    struct Point: Equatable {
        var x: Double, y: Double, z: Double?
        init(_ x: Double, _ y: Double, _ z: Double? = nil) { self.x = x; self.y = y; self.z = z }
    }
    struct Vector: Equatable { var x: Double, y: Double, z: Double }

    enum Reason: String {
        case lit = "lit"                          // front-facing, n.L > 0
        case unlit = "front-facing, turned away from the light"   // n.L <= 0, brightness 0
        case backFacing = "back-facing"
        case missingZ = "missing z on a vertex: constant"
        case degenerate = "degenerate triangle (area below minArea)"
        case nonFinite = "non-finite vertex"
        case badLight = "light direction zero or non-finite"
    }
    struct Result: Equatable { let brightness: Double; let reason: Reason }

    /// Value for a triangle with any vertex z missing. PROPOSAL 1.0.
    let missingZValue: Double
    /// Value for degenerate, non-finite and bad-light cases. PROPOSAL 0.0 (nothing drawable to light).
    let fallbackValue: Double
    /// Twice-area threshold below which a triangle is degenerate (cross-product length).
    let minArea: Double
    let light: Vector

    init(light: Vector = Vector(x: 0, y: 0, z: 1), missingZValue: Double = 1.0, fallbackValue: Double = 0.0, minArea: Double = 1e-12) {
        self.light = light; self.missingZValue = missingZValue; self.fallbackValue = fallbackValue; self.minArea = minArea
    }

    private func clamp01(_ v: Double) -> Double { v.isFinite ? min(1, max(0, v)) : 0 }

    func shade(_ p0: Point, _ p1: Point, _ p2: Point) -> Result {
        let xy = [p0.x, p0.y, p1.x, p1.y, p2.x, p2.y]
        guard xy.allSatisfy({ $0.isFinite }) else { return Result(brightness: clamp01(fallbackValue), reason: .nonFinite) }
        guard let z0 = p0.z, let z1 = p1.z, let z2 = p2.z else { return Result(brightness: clamp01(missingZValue), reason: .missingZ) }
        guard [z0, z1, z2].allSatisfy({ $0.isFinite }) else { return Result(brightness: clamp01(fallbackValue), reason: .nonFinite) }
        let ux = p1.x - p0.x, uy = p1.y - p0.y, uz = z1 - z0
        let vx = p2.x - p0.x, vy = p2.y - p0.y, vz = z2 - z0
        let nx = uy * vz - uz * vy, ny = uz * vx - ux * vz, nz = ux * vy - uy * vx
        let len = (nx * nx + ny * ny + nz * nz).squareRoot()
        guard len.isFinite, len > minArea else { return Result(brightness: clamp01(fallbackValue), reason: .degenerate) }
        let ll = (light.x * light.x + light.y * light.y + light.z * light.z).squareRoot()
        guard ll.isFinite, ll > 0 else { return Result(brightness: clamp01(fallbackValue), reason: .badLight) }
        if nz < 0 { return Result(brightness: 0, reason: .backFacing) }
        let d = (nx * light.x + ny * light.y + nz * light.z) / (len * ll)
        return d > 0 ? Result(brightness: clamp01(d), reason: .lit) : Result(brightness: 0, reason: .unlit)
    }

    /// Indices into `zs`, back to front: ascending mean z (larger z is nearer, drawn last).
    /// Equal mean z keep their input order (stable). Entries with no usable mean z
    /// (a nil or non-finite z) have no depth: they go first, in input order. PROPOSAL.
    static func drawOrder(meanZ: [Double?]) -> [Int] {
        let keyed = meanZ.enumerated().map { (i, z) -> (Int, Double?) in (i, (z?.isFinite == true) ? z : nil) }
        let none = keyed.filter { $0.1 == nil }.map { $0.0 }
        let some = keyed.filter { $0.1 != nil }.sorted { a, b in a.1! != b.1! ? a.1! < b.1! : a.0 < b.0 }.map { $0.0 }
        return none + some
    }

    /// Mean z of three vertices, nil when any z is missing or non-finite.
    static func meanZ(_ p0: Point, _ p1: Point, _ p2: Point) -> Double? {
        guard let a = p0.z, let b = p1.z, let c = p2.z, a.isFinite, b.isFinite, c.isFinite else { return nil }
        return (a + b + c) / 3
    }
}

// MARK: - MeshTriangles.swift

// MeshTriangles.swift
// Pure audit: derive the triangle faces of the fixed face-mesh edge table and
// check the table's invariants. Foundation only. No product edit: the edge
// table is restated verbatim from Wireframe.swift (meshEdgeNames, line 345)
// as data; violations are reported, the table is never edited.
// Packet: in2-9 (dia-20261207-1415). Lab: in2.

struct MeshTriangles {
    /// A triangle face as three role names, sorted for stable comparison.
    struct Triangle: Equatable, Hashable {
        let a: String, b: String, c: String
        init(_ x: String, _ y: String, _ z: String) {
            let s = [x, y, z].sorted()
            a = s[0]; b = s[1]; c = s[2]
        }
        var roles: [String] { [a, b, c] }
    }

    /// The fixed edge table, verbatim from Wireframe.swift meshEdgeNames.
    static let edgeNames: [(String, String)] = [
        ("C0", "C1"), ("C1", "C2"), ("C1", "LB0"), ("C1", "NL"), ("C1", "LEl"), ("C1", "LEb"),
        ("C2", "C3"), ("C2", "CL"), ("C2", "OD0"), ("C3", "C4"), ("C3", "OD1"), ("C3", "OD2"),
        ("C4", "C5"), ("C4", "CR"), ("C4", "OD3"), ("C5", "C6"), ("C5", "RB3"), ("C5", "NR"),
        ("C5", "REr"), ("C5", "REb"), ("LB0", "LB1"), ("LB0", "LEl"), ("LB1", "LB2"), ("LB1", "LEt"),
        ("LB2", "LB3"), ("LB3", "RB0"), ("LB3", "NT"), ("LB3", "LEr"), ("RB0", "RB1"), ("RB0", "NT"),
        ("RB0", "REl"), ("RB1", "RB2"), ("RB2", "RB3"), ("RB2", "REt"), ("RB3", "REr"), ("NL", "NT"),
        ("NL", "LEr"), ("NR", "NT"), ("NR", "REl"), ("CR", "OU3"), ("CR", "OD3"), ("CR", "IR"),
        ("OU3", "OU2"), ("OU2", "OU1"), ("OU2", "IU1"), ("OU1", "OU0"), ("OU1", "IU0"), ("OU0", "CL"),
        ("CL", "OD0"), ("CL", "IL"), ("OD0", "OD1"), ("OD1", "OD2"), ("OD1", "ID0"), ("OD2", "OD3"),
        ("OD2", "ID1"), ("IR", "IU1"), ("IR", "ID1"), ("IU1", "IU0"), ("IU0", "IL"), ("IL", "ID0"),
        ("ID0", "ID1"), ("LEr", "LEt"), ("LEr", "LEb"), ("LEt", "LEl"), ("LEl", "LEb"), ("REr", "REt"),
        ("REr", "REb"), ("REt", "REl"), ("REl", "REb"),
    ]

    /// Mirror map (desk, packet in2-9r2): C q <-> C (6-q); LBk <-> RB (3-k);
    /// LEr <-> REl; LEl <-> REr; LEt <-> REt; LEb <-> REb; NL <-> NR; NT fixed;
    /// CL <-> CR; IL <-> IR; OUk and ODk <-> (3-k); IUk and IDk <-> (1-k).
    static func mirror(_ role: String) -> String {
        switch role {
        case "NL": return "NR"
        case "NR": return "NL"
        case "CL": return "CR"
        case "CR": return "CL"
        case "IL": return "IR"
        case "IR": return "IL"
        case "LEr": return "REl"
        case "REl": return "LEr"
        case "LEl": return "REr"
        case "REr": return "LEl"
        case "LEt": return "REt"
        case "REt": return "LEt"
        case "LEb": return "REb"
        case "REb": return "LEb"
        default: break
        }
        if role.count == 2, role.hasPrefix("C"), let q = Int(role.suffix(1)) { return "C\(6 - q)" }
        if role.hasPrefix("LB"), let k = Int(role.suffix(1)) { return "RB\(3 - k)" }
        if role.hasPrefix("RB"), let k = Int(role.suffix(1)) { return "LB\(3 - k)" }
        for prefix in ["OU", "OD"] where role.hasPrefix(prefix) {
            if let q = Int(role.suffix(1)) { return "\(prefix)\(3 - q)" }
        }
        for prefix in ["IU", "ID"] where role.hasPrefix(prefix) {
            if let q = Int(role.suffix(1)) { return "\(prefix)\(1 - q)" }
        }
        return role
    }

    /// Adjacency of the edge graph.
    static var adjacency: [String: Set<String>] {
        var adj: [String: Set<String>] = [:]
        for (x, y) in edgeNames {
            adj[x, default: []].insert(y)
            adj[y, default: []].insert(x)
        }
        return adj
    }

    /// Every 3-cycle of the edge graph, sorted for stable output.
    static var triangles: [Triangle] {
        let adj = adjacency
        var found = Set<Triangle>()
        for (x, y) in edgeNames {
            for z in adj[x, default: []].intersection(adj[y, default: []]) {
                found.insert(Triangle(x, y, z))
            }
        }
        return found.sorted { ($0.a, $0.b, $0.c) < ($1.a, $1.b, $1.c) }
    }

    /// Degree (edge count) per role, sorted by role name.
    static var degrees: [(String, Int)] {
        adjacency.map { ($0.key, $0.value.count) }.sorted { $0.0 < $1.0 }
    }

    /// Edges that appear in more than two triangles (a surface edge borders at
    /// most two faces). Empty means the invariant holds.
    static var overusedEdges: [((String, String), Int)] {
        var count: [[String]: Int] = [:]
        for t in triangles {
            for e in [[t.a, t.b], [t.a, t.c], [t.b, t.c]] {
                count[e.sorted(), default: 0] += 1
            }
        }
        return count.filter { $0.value > 2 }
            .map { (($0.key[0], $0.key[1]), $0.value) }
            .sorted { $0.0 < $1.0 }
    }

    /// Nose roles and mouth roles: no edge may connect the two groups.
    static let noseRoles: Set<String> = ["NL", "NR", "NT"]
    static let mouthRoles: Set<String> = ["OU0", "OU1", "OU2", "OU3", "OD0", "OD1", "OD2", "OD3",
                                          "IU0", "IU1", "ID0", "ID1", "IL", "IR", "CL", "CR"]
    static var noseMouthEdges: [(String, String)] {
        edgeNames.filter {
            (noseRoles.contains($0.0) && mouthRoles.contains($0.1))
                || (mouthRoles.contains($0.0) && noseRoles.contains($0.1))
        }
    }

    /// Triangles whose mirror image is not itself a triangle (asymmetry data).
    static var asymmetricTriangles: [(Triangle, Triangle)] {
        let all = Set(triangles)
        return triangles.compactMap { t in
            let m = Triangle(mirror(t.a), mirror(t.b), mirror(t.c))
            return all.contains(m) ? nil : (t, m)
        }.sorted { ($0.0.a, $0.0.b, $0.0.c) < ($1.0.a, $1.0.b, $1.0.c) }
    }

    /// Edges whose mirror image is not itself an edge (asymmetry data).
    static var asymmetricEdges: [(String, String)] {
        let all = Set(edgeNames.map { [$0.0, $0.1].sorted() })
        return edgeNames.filter {
            !all.contains([mirror($0.0), mirror($0.1)].sorted())
        }.map { ($0.0, $0.1) }.sorted { ($0.0, $0.1) < ($1.0, $1.1) }
    }
}

// MARK: - HandDepthStyle.swift

// HandDepthStyle.swift
// Pure geometry: per-bone width/alpha from joint depth, and a palm polygon,
// for the camera hand wireframe. Foundation only, no product types.
// Packet: in2-8 (dia-20261207-1415). Lab: in2.

/// One hand joint: picture-unit x/y, optional depth z, detector confidence.
struct HandPoint: Equatable {
    let x: Double
    let y: Double
    let z: Double?
    let confidence: Double
}

struct HandDepthStyle {
    /// Style of one bone (a pair of adjacent joints in a chain run).
    struct BoneStyle: Equatable {
        let width: Double
        let alpha: Double
    }

    /// A styled bone: the two joint indices (HandJoint order) and its style.
    struct Bone: Equatable {
        let from: Int
        let to: Int
        let style: BoneStyle
    }

    /// The 21-joint order of HandJoint in Wireframe.swift (Vision order):
    /// wrist, thumb (CMC, MP, IP, tip), index/middle/ring/little (MCP, PIP, DIP, tip).
    static let jointOrder: [String] = [
        "wrist",
        "thumbCMC", "thumbMP", "thumbIP", "thumbTip",
        "indexMCP", "indexPIP", "indexDIP", "indexTip",
        "middleMCP", "middlePIP", "middleDIP", "middleTip",
        "ringMCP", "ringPIP", "ringDIP", "ringTip",
        "littleMCP", "littlePIP", "littleDIP", "littleTip",
    ]

    /// Bone chains as joint-index runs, mirroring WireGeometry.handChains.
    /// A run breaks where a joint is missing (below confidence), like today.
    static let chains: [[Int]] = [
        [0, 1, 2, 3, 4],        // wrist..thumbTip
        [5, 6, 7, 8],           // index
        [9, 10, 11, 12],        // middle
        [13, 14, 15, 16],       // ring
        [17, 18, 19, 20],       // little
        [0, 1, 5, 9, 13, 17, 0] // palm outline, closes at the wrist
    ]

    /// Palm polygon: the palm outline joints, closed implicitly (last index
    /// connects back to the first; no repeated index).
    static let palmOutline: [Int] = [0, 1, 5, 9, 13, 17]

    /// Today's flat style (Wireframe.swift: lineWidth = 2*dotRadius/dotToLine
    /// = 2*0.0025/4.0 of the picture width; bones are fully opaque).
    /// z-less input reproduces this exactly.
    static let flatWidth: Double = 0.00125
    static let flatAlpha: Double = 1.0

    /// A joint below this confidence is missing (Wireframe.swift handPointConfidence).
    static let confidenceThreshold: Double = 0.3

    // PROPOSALS: depth range and style bounds. z is depth (larger = farther);
    // joints outside [zNear, zFar] clamp to the bounds, so extreme z stays bounded.
    let zNear: Double      // PROPOSAL: z at which bones are widest/most opaque
    let zFar: Double       // PROPOSAL: z at which bones are thinnest/most transparent
    let nearWidth: Double  // PROPOSAL: 2.5x the flat width
    let farWidth: Double   // PROPOSAL: 0.5x the flat width
    let nearAlpha: Double  // PROPOSAL
    let farAlpha: Double   // PROPOSAL

    init(zNear: Double = 0.0, zFar: Double = 1.0,
         nearWidth: Double = 0.003125, farWidth: Double = 0.000625,
         nearAlpha: Double = 1.0, farAlpha: Double = 0.4) {
        self.zNear = zNear
        self.zFar = zFar
        self.nearWidth = nearWidth
        self.farWidth = farWidth
        self.nearAlpha = nearAlpha
        self.farAlpha = farAlpha
    }

    /// Style for one bone from the mean z of its two joints.
    /// z missing on either joint -> today's flat style exactly.
    /// Nearer (smaller z) = wider and more opaque; clamped, monotonic in z.
    func style(meanZ z: Double?) -> BoneStyle {
        guard let z = z, z.isFinite else {
            return BoneStyle(width: Self.flatWidth, alpha: Self.flatAlpha)
        }
        let span = zFar - zNear
        let t = span > 0 ? min(1, max(0, (z - zNear) / span)) : 0
        // Exact bounds at and past the extremes: no rounding past the clamp.
        if t <= 0 { return BoneStyle(width: nearWidth, alpha: nearAlpha) }
        if t >= 1 { return BoneStyle(width: farWidth, alpha: farAlpha) }
        return BoneStyle(width: nearWidth + t * (farWidth - nearWidth),
                         alpha: nearAlpha + t * (farAlpha - nearAlpha))
    }

    /// True when the joint is present (index valid, confidence at threshold).
    static func present(_ joints: [HandPoint], _ index: Int) -> Bool {
        joints.indices.contains(index) && joints[index].confidence >= confidenceThreshold
    }

    /// Styled bones for one frame. Chain runs break at missing joints exactly
    /// like WireGeometry.hand does today; each bone's style comes from the
    /// mean z of its two joints (z-less input = flat style on every bone).
    func bones(joints: [HandPoint]) -> [Bone] {
        var result: [Bone] = []
        for chain in Self.chains {
            var run: [Int] = []
            func flush() {
                if run.count > 1 {
                    for i in 0..<(run.count - 1) { result.append(bone(run[i], run[i + 1], joints)) }
                }
                run = []
            }
            for index in chain {
                if Self.present(joints, index) { run.append(index) } else { flush() }
            }
            flush()
        }
        return result
    }

    private func bone(_ a: Int, _ b: Int, _ joints: [HandPoint]) -> Bone {
        let za = joints[a].z, zb = joints[b].z
        let mean: Double? = (za != nil && zb != nil) ? (za! + zb!) / 2 : nil
        return Bone(from: a, to: b, style: style(meanZ: mean))
    }

    /// Palm polygon as an index list over the palm outline joints: no repeated
    /// index, closed (last connects to first), with a consistent winding.
    /// Winding is made counterclockwise in the input coordinate space
    /// (positive signed area); a clockwise outline is reversed.
    /// Returns nil when any palm joint is missing (like a broken chain today).
    func palmPolygon(joints: [HandPoint]) -> [Int]? {
        for index in Self.palmOutline where !Self.present(joints, index) { return nil }
        var area = 0.0
        let outline = Self.palmOutline
        for i in 0..<outline.count {
            let p = joints[outline[i]], q = joints[outline[(i + 1) % outline.count]]
            area += p.x * q.y - q.x * p.y
        }
        return area >= 0 ? outline : outline.reversed()
    }
}

// MARK: - WireDrawList.swift

// WireDrawList.swift (in2-41, A1, WL-8). Pure, Foundation only, no drawing, no clock.
// One ordered draw list from the mesh fill (in2-28/38 WireFrameFill, brightness and back-to-front order per
// triangle) and the glyph-run stamps (in2-23 WireGlyphRun, as quads from in2-31 StampQuads).
// Order: mesh triangles first, in the fill's drawOrder (back to front, equal depth in table order), then stamps in
// the run's order. Nothing is reordered or recounted here.
// Items carry their own local vertices and indices (0-based per item): a triangle has 3 vertices and indices
// [0, 1, 2] in the triangle's role order (MeshTriangles: sorted role names); a stamp has the 4 quad vertices and
// indices [0, 1, 2, 0, 2, 3]. `sourceIndex` is the index into the fill triangles (mesh) or into run.stamps (stamp).
// Dropped, and counted: a mesh triangle with a role that has no finite position (the fill already marks it non-finite),
// and a stamp StampQuads drops (non-finite or unusable). Counts: items = (triangles - droppedTriangles) + (stamps - droppedStamps).
// Back-facing and unlit triangles are KEPT with brightness 0 (what the draw does with brightness 0 is not decided here).

struct WireDrawList {
    enum Kind: String, Equatable { case meshTriangle, stamp }

    struct Item: Equatable {
        let kind: Kind
        let sourceIndex: Int
        let vertices: [StampQuads.Vec2]
        let indices: [UInt32]
        /// meshTriangle: brightness 0...1 from the fill. nil for a stamp.
        let brightness: Double?
        /// stamp: the run weight 0...1 (clamped by the run). nil for a mesh triangle.
        let weight: Double?
        /// meshTriangle: the three role names joined by "-"; stamp: the line role ("hand", "mesh", ...).
        let label: String
    }

    struct Output: Equatable {
        let items: [Item]
        let triangleInput: Int
        let droppedTriangles: Int
        let stampInput: Int
        let droppedStamps: Int
    }

    /// fill nil and run nil give an empty list. `positions` is the mesh role to point table the fill was computed from.
    static func build(fill: WireFrameFill.Output?, positions: [String: WireStroker.Point],
                      run: WireGlyphRun.Output?, glyph: WireStroker.GlyphMetrics) -> Output {
        var items: [Item] = []
        var droppedTri = 0
        let triCount = fill?.triangles.count ?? 0
        if let f = fill {
            // a drawOrder that is not a permutation of the triangles is not trusted: fall back to table order
            let order = Set(f.drawOrder).count == f.triangles.count && f.drawOrder.allSatisfy({ $0 >= 0 && $0 < f.triangles.count }) ? f.drawOrder : Array(0..<f.triangles.count)
            for i in order {
                let t = f.triangles[i]
                var vs: [StampQuads.Vec2] = []
                for r in t.roles {
                    guard let p = positions[r], p.x.isFinite, p.y.isFinite else { break }
                    vs.append(StampQuads.Vec2(x: p.x, y: p.y))
                }
                guard vs.count == 3, t.brightness.isFinite else { droppedTri += 1; continue }
                items.append(Item(kind: .meshTriangle, sourceIndex: i, vertices: vs, indices: [0, 1, 2],
                                  brightness: t.brightness, weight: nil, label: t.roles.joined(separator: "-")))
            }
        }
        var droppedStamps = 0
        let stampCount = run?.stamps.count ?? 0
        if let r = run {
            let q = StampQuads.quads(r, glyph: glyph)
            droppedStamps = q.dropped
            for (k, src) in q.sourceIndex.enumerated() {
                let e = r.stamps[src]
                items.append(Item(kind: .stamp, sourceIndex: src, vertices: Array(q.vertices[(4 * k)..<(4 * k + 4)]),
                                  indices: [0, 1, 2, 0, 2, 3], brightness: nil, weight: e.weight, label: e.role))
            }
        }
        return Output(items: items, triangleInput: triCount, droppedTriangles: droppedTri, stampInput: stampCount, droppedStamps: droppedStamps)
    }
}

// MARK: - WireDefaults.swift

// WireDefaults.swift (in2-45). Pure, Foundation only. Every default the in2 modules ship, in one struct.
// Each value is READ from the module that declares it (a default argument, a default property or a static),
// by constructing that module's value with its defaults. No number or case is retyped here.
// The hand tie rules are not stored values in the module: they live inside HandInputChoice.decide, so they are
// read by calling decide on tie observations (both buffers see hands, neither does) from each starting buffer.
// This file chooses nothing. goreda and the owner pick from the printed table.

struct WireDefaults: Equatable {
    // WireGlyphRun.Config
    let stampCap: Int
    let axisMin: Double
    let axisMax: Double
    let lineWidth: Double
    // WireFrameStep.Input
    let meshWeight: Double
    let fillWinding: WireFrameFill.Winding
    let cropMode: WireFrameStep.CropMode
    let cropTrackedCentre: WireFrameStep.TrackedCentre
    let cropAspect: Double
    // TriangleShade
    let missingZValue: Double
    // FaceHoldMachine.Config and FaceHold
    let faceConfidenceThreshold: Double
    let faceOverlapThreshold: Double
    let leaveCount: Int
    let priority: [FaceHoldMachine.Reason]
    let maxHoldFrames: Int
    // SeekLandingStateMachine
    let gatePollComparison: GatePollComparison
    let gateWindowSeconds: Double
    // HandDepthStyle and HandInputChoice
    let handJointConfidenceThreshold: Double
    let handFullSizeSwitch: Bool
    let handFirstBuffer: HandInputChoice.Buffer
    let handTieBothSeeHandsFromCopy: HandInputChoice.Buffer
    let handTieBothSeeHandsFromFull: HandInputChoice.Buffer
    let handTieNeitherSeesHandFromCopy: HandInputChoice.Buffer
    let handTieNeitherSeesHandFromFull: HandInputChoice.Buffer

    static func read() -> WireDefaults {
        let run = WireGlyphRun.Config()
        let input = WireFrameStep.Input(lastGoodPose: [], rawPose: [], outlier: false, faceBox: [], handJoints: nil, handBox: nil, wireWeight: 0)
        let crop = WireFrameStep.CropConfig()
        let fm = FaceHoldMachine.Config()
        let hic = HandInputChoice()
        func tie(_ n: Int, from: HandInputChoice.Buffer) -> HandInputChoice.Buffer {
            let r = HandInputChoice.BufferResult(count: n, width: 640, height: 360)
            let o = HandInputChoice.Observation(worker: "w", copy: r, full: r, orientation: "up", mirrored: false)
            var st = HandInputChoice.State()
            st.workers["w"] = HandInputChoice.WorkerState(current: from)
            return hic.decide(o, state: st).0.buffer
        }
        return WireDefaults(
            stampCap: run.maxStamps, axisMin: run.axisMin, axisMax: run.axisMax, lineWidth: run.defaultLineWidth,
            meshWeight: input.meshWeight, fillWinding: input.fillWinding,
            cropMode: crop.mode, cropTrackedCentre: crop.trackedCentre, cropAspect: crop.aspect,
            missingZValue: TriangleShade().missingZValue,
            faceConfidenceThreshold: fm.confThreshold, faceOverlapThreshold: fm.overlapThreshold,
            leaveCount: fm.goodFramesToLeave, priority: fm.priority, maxHoldFrames: FaceHold().maxHoldFrames,
            gatePollComparison: SeekLandingStateMachine().gatePollComparison,
            gateWindowSeconds: SeekLandingStateMachine().gateWindowSeconds,
            handJointConfidenceThreshold: HandDepthStyle.confidenceThreshold,
            handFullSizeSwitch: hic.fullSizeSwitch, handFirstBuffer: HandInputChoice.WorkerState().current,
            handTieBothSeeHandsFromCopy: tie(1, from: .copy), handTieBothSeeHandsFromFull: tie(1, from: .full),
            handTieNeitherSeesHandFromCopy: tie(0, from: .copy), handTieNeitherSeesHandFromFull: tie(0, from: .full))
    }

    /// name, value as text (from the struct), the module symbol it was read from.
    var rows: [(name: String, value: String, symbol: String)] {
        func f(_ d: Double) -> String { String(d) }
        return [
            ("stamp cap", String(stampCap), "WireGlyphRun.Config.maxStamps"),
            ("axis min", f(axisMin), "WireGlyphRun.Config.axisMin"),
            ("axis max", f(axisMax), "WireGlyphRun.Config.axisMax"),
            ("line width", f(lineWidth), "WireGlyphRun.Config.defaultLineWidth"),
            ("mesh weight", f(meshWeight), "WireFrameStep.Input.meshWeight"),
            ("fill winding", "\(fillWinding)", "WireFrameStep.Input.fillWinding"),
            ("crop mode", cropMode.rawValue, "WireFrameStep.CropConfig.mode"),
            ("crop tracked centre", "\(cropTrackedCentre.x),\(cropTrackedCentre.y)", "WireFrameStep.CropConfig.trackedCentre"),
            ("crop aspect", f(cropAspect), "WireFrameStep.CropConfig.aspect"),
            ("missing z value", f(missingZValue), "TriangleShade.init missingZValue"),
            ("face confidence threshold", f(faceConfidenceThreshold), "FaceHoldMachine.Config.confThreshold"),
            ("face overlap threshold", f(faceOverlapThreshold), "FaceHoldMachine.Config.overlapThreshold"),
            ("leave count (good frames)", String(leaveCount), "FaceHoldMachine.Config.goodFramesToLeave"),
            ("priority", priority.map { $0.rawValue }.joined(separator: ","), "FaceHoldMachine.Config.priority"),
            ("max hold frames", String(maxHoldFrames), "FaceHold.init maxHoldFrames"),
            ("gate poll comparison", "\(gatePollComparison)", "SeekLandingStateMachine.gatePollComparison"),
            ("gate window seconds", f(gateWindowSeconds), "SeekLandingStateMachine.gateWindowSeconds"),
            ("hand joint confidence threshold", f(handJointConfidenceThreshold), "HandDepthStyle.confidenceThreshold"),
            ("hand full-size switch", String(handFullSizeSwitch), "HandInputChoice.fullSizeSwitch"),
            ("hand first buffer", handFirstBuffer.rawValue, "HandInputChoice.WorkerState.current"),
            ("hand tie, both see hands, from copy", handTieBothSeeHandsFromCopy.rawValue, "HandInputChoice.decide"),
            ("hand tie, both see hands, from full", handTieBothSeeHandsFromFull.rawValue, "HandInputChoice.decide"),
            ("hand tie, neither sees a hand, from copy", handTieNeitherSeesHandFromCopy.rawValue, "HandInputChoice.decide"),
            ("hand tie, neither sees a hand, from full", handTieNeitherSeesHandFromFull.rawValue, "HandInputChoice.decide"),
        ]
    }
}

// MARK: - WireLogCollector.swift

// WireLogCollector.swift (in2-30). Pure, Foundation only. No printing, no clock: the
// caller passes the log strings the modules returned for a frame, the collector
// returns the ordered list of lines to print for that frame and the state to carry.
// Rules per line kind (the kind is the argument it arrives in):
//   hand lines  (HandInputChoice.Decision.logs, with the worker name):
//       a line starting "[hand] input=" is printed ONCE per worker, ever; later copies are dropped.
//       any other hand line is printed only when it differs from the last one printed for that worker.
//   eye line    (EyeRectResolver.Output.log): printed only when it differs from the last eye line printed.
//   wire lines  (any other "[wire] ..." line): change-only against the last wire line printed.
//   face line   (FaceHoldMachine.Output.log): printed on EVERY frame it is given (one line per held
//       frame), never deduplicated. nil prints nothing.
// Order inside one frame (PROPOSAL, fixed): wire, hand (in the order given), eye, face.
// Empty or whitespace-only lines are dropped and counted. Output order is stable: same input
// and state always give the same list.

struct WireLogCollector {
    struct Frame {
        var wire: [String] = []
        var hand: [(worker: String, line: String)] = []
        var eye: String? = nil
        var face: String? = nil
    }
    struct State: Equatable {
        var inputLogged: Set<String> = []          // workers whose "[hand] input=" line was printed
        var lastHand: [String: String] = [:]       // worker -> last non-input hand line printed
        var lastEye: String? = nil
        var lastWire: String? = nil
    }
    struct Output: Equatable {
        let lines: [String]
        let dropped: Int                           // lines given but not printed (duplicates and empty)
        let state: State
    }

    static func blank(_ s: String) -> Bool { s.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty }

    func collect(_ f: Frame, state: State) -> Output {
        var st = state
        var out: [String] = []
        var dropped = 0
        for l in f.wire {
            if Self.blank(l) || l == st.lastWire { dropped += 1; continue }
            st.lastWire = l; out.append(l)
        }
        for (w, l) in f.hand {
            if Self.blank(l) { dropped += 1; continue }
            if l.hasPrefix("[hand] input=") {
                if st.inputLogged.contains(w) { dropped += 1; continue }
                st.inputLogged.insert(w); out.append(l)
            } else {
                if st.lastHand[w] == l { dropped += 1; continue }
                st.lastHand[w] = l; out.append(l)
            }
        }
        if let e = f.eye {
            if Self.blank(e) || e == st.lastEye { dropped += 1 } else { st.lastEye = e; out.append(e) }
        }
        if let fl = f.face {
            if Self.blank(fl) { dropped += 1 } else { out.append(fl) }
        }
        return Output(lines: out, dropped: dropped, state: st)
    }
}
