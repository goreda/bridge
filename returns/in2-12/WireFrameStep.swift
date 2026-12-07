// WireFrameStep.swift
// One pure frame step composing FaceHold (in2-7), HandDepthStyle (in2-8) and
// WireStroker (in2-10). Plain structs in and out. No AppKit, no drawing.
// Packet: in2-12 (dia-20261207-1415). Lab: in2.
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
    }

    /// State carried from the previous frame.
    struct State: Equatable {
        var framesHeld: Int = 0
    }

    struct Output {
        let hold: FaceHold.Result
        let bones: [HandDepthStyle.Bone]
        let palm: [Int]?
        /// One stamp per bone, aligned with `bones` (nil when the stroker rejects the segment).
        let stamps: [WireStroker.Stamp?]
        /// Variable-font axis value for the wire weight (nil on non-finite weight).
        let axis: Double?
        let state: State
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
        let hold = faceHold.decide(lastGood: input.lastGoodPose, raw: input.rawPose,
                                   faceBox: input.faceBox, handBox: input.handBox,
                                   outlier: input.outlier, framesHeldSoFar: state.framesHeld)
        let next = State(framesHeld: hold.framesHeld)
        let axis = WireStroker.axisValue(weight: input.wireWeight, axisMin: axisMin, axisMax: axisMax)
        // Missing hand: output equals the face path only.
        guard let joints = input.handJoints, joints.count == HandDepthStyle.jointOrder.count else {
            return Output(hold: hold, bones: [], palm: nil, stamps: [], axis: axis, state: next)
        }
        // Non-finite input: no hand output (the hold decision already names it).
        let finite = joints.allSatisfy { $0.x.isFinite && $0.y.isFinite }
            && input.wireWeight.isFinite
        guard finite else {
            return Output(hold: hold, bones: [], palm: nil, stamps: [], axis: axis, state: next)
        }
        let bones = depthStyle.bones(joints: joints)
        let stamps: [WireStroker.Stamp?] = bones.map { b in
            let p0 = joints[b.from], p1 = joints[b.to]
            let seg = WireStroker.Segment(p0: .init(x: p0.x, y: p0.y), p1: .init(x: p1.x, y: p1.y),
                                          lineWidth: b.style.width)
            return WireStroker.stamp(seg, glyph)
        }
        return Output(hold: hold, bones: bones, palm: depthStyle.palmPolygon(joints: joints),
                      stamps: stamps, axis: axis, state: next)
    }
}
