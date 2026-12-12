// Grain scene feed: an out-of-band value is refused by name, not silently skipped.
// Rows: OBS-F01, OBS-F02 (product-native grain row of the 15:33 refill).
//
// PhotonGrainRuntime.swift:112 writes the four scene channels only when each
// value passes a range test:
//
//     for (key,v) in [("GR_FRAME_PEAK",f.smoothPeak), ("GR_SCENE_CONTRAST",f.smoothContrast),
//                     ("GR_NOISE_LEVEL",f.smoothNoise), ("GR_MOTION_LEVEL",f.motion)]
//         { if v.isFinite, v>=0, v<=1 { p[key]=v } }
//
// A value outside the band is dropped on the floor: the previous value stays in
// `p` and the next frame renders as if the feed had said nothing. The viewer
// sees grain stop tracking the scene - a cut that should have raised the noise
// floor, a bright frame that should have lowered it - and no one can tell which
// channel was refused or what it carried. The runtime already throws typed
// errors for time (:100, :111) and has an error enum at :3; the four channels
// are the only inputs that fail silently.
//
// This file does not change the runtime and does not clamp: it applies the same
// acceptance rule to the same four values, in the same order, and reports which
// channel was refused with the value it carried.
//
// Pure values only: no I/O, no mutation, and PhotonGrainRuntime.swift is not
// edited.
import Foundation

/// The four scene channels, with the shipped key strings as raw values.
public enum GrainSceneChannel: String, Equatable, Sendable, CaseIterable {
    case framePeak = "GR_FRAME_PEAK"
    case sceneContrast = "GR_SCENE_CONTRAST"
    case noiseLevel = "GR_NOISE_LEVEL"
    case motionLevel = "GR_MOTION_LEVEL"
}

/// One accepted channel and the value that will be written.
public struct GrainChannelValue: Equatable, Sendable {
    public let channel: GrainSceneChannel
    public let value: Double

    public init(channel: GrainSceneChannel, value: Double) {
        self.channel = channel
        self.value = value
    }
}

/// A channel the rule refuses, and the value it carried.
public enum GrainChannelRefusal: Error, Equatable, Sendable, CustomStringConvertible {
    /// Non-finite, negative, or greater than 1 - exactly what the shipped guard
    /// rejects. The value is carried as it arrived, unclamped.
    case outOfBand(channel: GrainSceneChannel, value: Double)

    public var description: String {
        switch self {
        case .outOfBand(let channel, let value):
            return "grain scene channel \(channel.rawValue) is out of band 0...1: \(value)"
        }
    }
}

/// The whole feed's verdict: what would be written, and what was refused.
public struct GrainSceneFeedVerdict: Equatable, Sendable {
    public let accepted: [GrainChannelValue]
    public let refused: [GrainChannelRefusal]

    public init(accepted: [GrainChannelValue], refused: [GrainChannelRefusal]) {
        self.accepted = accepted
        self.refused = refused
    }

    /// True when the shipped loop would have written every channel.
    public var allAccepted: Bool { refused.isEmpty }
}

/// Applies the shipped rule to the four values, in the shipped order:
/// frame peak, scene contrast, noise level, motion level.
public func grainSceneFeedVerdict(framePeak: Double,
                                  sceneContrast: Double,
                                  noiseLevel: Double,
                                  motionLevel: Double) -> GrainSceneFeedVerdict {
    let inputs: [(GrainSceneChannel, Double)] = [(.framePeak, framePeak),
                                                 (.sceneContrast, sceneContrast),
                                                 (.noiseLevel, noiseLevel),
                                                 (.motionLevel, motionLevel)]
    var accepted: [GrainChannelValue] = []
    var refused: [GrainChannelRefusal] = []
    for (channel, value) in inputs {
        if value.isFinite, value >= 0, value <= 1 {
            accepted.append(GrainChannelValue(channel: channel, value: value))
        } else {
            refused.append(.outOfBand(channel: channel, value: value))
        }
    }
    return GrainSceneFeedVerdict(accepted: accepted, refused: refused)
}
