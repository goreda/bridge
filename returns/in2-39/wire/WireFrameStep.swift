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
