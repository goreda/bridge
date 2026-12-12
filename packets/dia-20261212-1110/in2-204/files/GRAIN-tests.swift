// in2-204 checks: the grain scene feed reports which channel was refused, and
// the acceptance rule stays exactly the shipped one.
// Rows OBS-F01, OBS-F02. Counting runner: success prints
// ALL_CHECKS_PASS n=<count>; a run that measured nothing exits non-zero.
import Foundation
import GorAVPlaybackCore

var passed = 0

func check(_ id: String, _ condition: Bool, _ detail: @autoclosure () -> String) {
    if condition {
        passed += 1
        print("PASS \(id)")
    } else {
        print("FAIL \(id) \(detail())")
    }
}

// S1: four in-band values are all accepted, in the shipped order.
let good = grainSceneFeedVerdict(framePeak: 0.5, sceneContrast: 0.35, noiseLevel: 0.1, motionLevel: 0.2)
check("S1.allAccepted",
      good.allAccepted && good.refused.isEmpty
      && good.accepted.map(\.channel) == [.framePeak, .sceneContrast, .noiseLevel, .motionLevel],
      "verdict=\(good)")

// S2: a NaN peak is refused by name, carrying the value it arrived with.
let nanPeak = grainSceneFeedVerdict(framePeak: .nan, sceneContrast: 0.35, noiseLevel: 0.1, motionLevel: 0.2)
var s2 = false
if nanPeak.refused.count == 1, case .outOfBand(let channel, let value) = nanPeak.refused[0] {
    s2 = channel == .framePeak && value.isNaN && nanPeak.accepted.count == 3
}
check("S2.nanPeak", s2, "verdict=\(nanPeak)")

// S3: a negative contrast is refused by name.
check("S3.negativeContrast",
      grainSceneFeedVerdict(framePeak: 0.5, sceneContrast: -0.1, noiseLevel: 0.1, motionLevel: 0.2).refused
        == [.outOfBand(channel: .sceneContrast, value: -0.1)],
      "got=\(grainSceneFeedVerdict(framePeak: 0.5, sceneContrast: -0.1, noiseLevel: 0.1, motionLevel: 0.2).refused)")

// S4: a noise level above 1 is refused by name.
check("S4.noiseAboveBand",
      grainSceneFeedVerdict(framePeak: 0.5, sceneContrast: 0.35, noiseLevel: 1.5, motionLevel: 0.2).refused
        == [.outOfBand(channel: .noiseLevel, value: 1.5)],
      "got=\(grainSceneFeedVerdict(framePeak: 0.5, sceneContrast: 0.35, noiseLevel: 1.5, motionLevel: 0.2).refused)")

// S5: an infinite motion value is refused by name.
let infiniteMotion = grainSceneFeedVerdict(framePeak: 0.5, sceneContrast: 0.35, noiseLevel: 0.1,
                                           motionLevel: .infinity)
check("S5.infiniteMotion",
      infiniteMotion.refused == [.outOfBand(channel: .motionLevel, value: .infinity)],
      "got=\(infiniteMotion.refused)")

// S6: both band edges are inside, on all four channels.
let edges = grainSceneFeedVerdict(framePeak: 0, sceneContrast: 1, noiseLevel: 0, motionLevel: 1)
check("S6.bandEdgesAccepted",
      edges.allAccepted && edges.accepted.count == 4,
      "verdict=\(edges)")

// S7: a mixed feed refuses exactly the two bad channels, in the shipped order.
let mixed = grainSceneFeedVerdict(framePeak: 0.5, sceneContrast: -1, noiseLevel: 0.1, motionLevel: 2)
check("S7.mixedFeed",
      mixed.refused == [.outOfBand(channel: .sceneContrast, value: -1),
                        .outOfBand(channel: .motionLevel, value: 2)]
      && mixed.accepted.map(\.channel) == [.framePeak, .noiseLevel],
      "verdict=\(mixed)")

// S8: the description names the shipped key and the value.
let described = GrainChannelRefusal.outOfBand(channel: .noiseLevel, value: 1.5).description
check("S8.descriptionNamesKey",
      described == "grain scene channel GR_NOISE_LEVEL is out of band 0...1: 1.5",
      "got=\(described)")

// S9: the four raw values are the shipped keys, so a report reads against the runtime.
check("S9.wireKeys",
      GrainSceneChannel.framePeak.rawValue == "GR_FRAME_PEAK"
      && GrainSceneChannel.sceneContrast.rawValue == "GR_SCENE_CONTRAST"
      && GrainSceneChannel.noiseLevel.rawValue == "GR_NOISE_LEVEL"
      && GrainSceneChannel.motionLevel.rawValue == "GR_MOTION_LEVEL"
      && GrainSceneChannel.allCases.count == 4,
      "raws=\(GrainSceneChannel.allCases.map(\.rawValue))")

// S10: an accepted value is carried through untouched - no clamping was introduced.
let untouched = grainSceneFeedVerdict(framePeak: 0.123456789, sceneContrast: 0.999, noiseLevel: 0,
                                      motionLevel: 1)
check("S10.noClamping",
      untouched.accepted.map(\.value) == [0.123456789, 0.999, 0, 1],
      "values=\(untouched.accepted.map(\.value))")

// S11: just outside the band is refused - the rule gained no tolerance.
let justOver = grainSceneFeedVerdict(framePeak: 1.0000001, sceneContrast: 0.35, noiseLevel: 0.1,
                                     motionLevel: 0.2)
let justUnder = grainSceneFeedVerdict(framePeak: 0.5, sceneContrast: 0.35, noiseLevel: 0.1,
                                      motionLevel: -0.0000001)
check("S11.noTolerance",
      justOver.refused == [.outOfBand(channel: .framePeak, value: 1.0000001)]
      && justUnder.refused == [.outOfBand(channel: .motionLevel, value: -0.0000001)],
      "over=\(justOver.refused) under=\(justUnder.refused)")

// S12: every channel refused at once is reported in the shipped order.
let allBad = grainSceneFeedVerdict(framePeak: -1, sceneContrast: 2, noiseLevel: .nan, motionLevel: .infinity)
var s12 = allBad.accepted.isEmpty && allBad.refused.count == 4
if s12 {
    let order: [GrainSceneChannel] = [.framePeak, .sceneContrast, .noiseLevel, .motionLevel]
    for (index, refusal) in allBad.refused.enumerated() {
        guard case .outOfBand(let channel, _) = refusal, channel == order[index] else { s12 = false; break }
    }
}
check("S12.allRefusedInOrder", s12, "verdict=\(allBad)")

if passed == 0 {
    print("NO_CHECKS_MEASURED")
    exit(1)
}
print("ALL_CHECKS_PASS n=\(passed)")
