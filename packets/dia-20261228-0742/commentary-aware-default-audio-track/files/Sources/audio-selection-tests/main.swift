// audio-selection-tests: the audio leg's stream-substitution line, measured on Linux with no
// media. `AudioSelection` is the one copy of that vocabulary, and `AudioLegPlan.fallbackStatus`
// is the field the host reads. Before it, a file whose default audio codec is not admitted
// played a different track in silence: the decoder wrote `audioAdmissionFallback` and nothing
// read it.
import Foundation
import GorAVCore
#if os(Linux)
import Glibc
#endif

var failures = 0
func check(_ cond: Bool, _ name: String, _ detail: String = "") {
    if cond { print("PASS \(name)") } else { failures += 1; print("FAIL \(name) \(detail)") }
}

let substitutionLine = "playing a different audio track (aac, stream 4) - the file's default (dts, stream 3) is not supported"

// S1: the requested stream bound. Nothing to say, on either channel.
let same = AudioSelection(requestedIndex: 1, requestedCodec: "aac", boundIndex: 1, boundCodec: "aac",
                          explicit: false, requestedWasDefault: true, decoderNote: nil)
check(!same.substituted, "S1a the requested stream bound is not a substitution")
check(same.fallbackStatus == nil, "S1b no line when the requested stream plays", "got \(String(describing: same.fallbackStatus))")
check(same.logToken == nil, "S1c no diagnostic token when the requested stream plays", "got \(String(describing: same.logToken))")

// S2: the automatic path substituted. One English line: what plays first, then why the other
// stream is not playing. The internal names stay in the parentheticals, the note stays in the log.
let fallback = AudioSelection(requestedIndex: 3, requestedCodec: "dts", boundIndex: 4, boundCodec: "aac",
                              explicit: false, requestedWasDefault: true,
                              decoderNote: "audio stream 3 codec=dts not admitted; fell back to stream 4 codec=aac")
check(fallback.substituted, "S2a an automatic substitution is a substitution")
check(fallback.fallbackStatus == substitutionLine, "S2b the line names what plays and why the default is not",
      "got \(String(describing: fallback.fallbackStatus))")
check(fallback.logToken?.contains("requested=3") == true && fallback.logToken?.contains("bound=4") == true,
      "S2c the log token carries both indices", "got \(String(describing: fallback.logToken))")
check(fallback.logToken?.contains("note=audio stream 3") == true, "S2d the decoder note stays in the log token")

// S3: an explicit selection never substitutes. If the bound stream differs from the named one,
// that is a defect for the gate to refuse, not a line to print.
let explicit = AudioSelection(requestedIndex: 3, requestedCodec: "dts", boundIndex: 5, boundCodec: "ac3",
                              explicit: true, requestedWasDefault: false, decoderNote: nil)
check(!explicit.substituted, "S3a an explicit selection is never a substitution")
check(explicit.fallbackStatus == nil && explicit.logToken == nil, "S3b an explicit selection prints nothing")

// S4: nothing admitted. chooseAudioStream returns the selected stream with no note, so the open
// refuses at the gate and this value has nothing to say.
let refused = AudioSelection(requestedIndex: 2, requestedCodec: nil, boundIndex: 2, boundCodec: nil,
                             explicit: false, requestedWasDefault: true, decoderNote: nil)
check(!refused.substituted && refused.fallbackStatus == nil, "S4a an unadmitted selection is not a substitution line")

// S5: the two fields are different facts. A live leg says nothing on `status` and everything on
// `fallbackStatus`; a leg that is not live says it on `status` and must NOT borrow the fallback
// line, because there is no sound to describe.
let live = AudioLegPlan(sinkPresent: true, pacingAttached: true, started: true, launchApplied: true,
                        selection: fallback)
check(live.status == nil, "S5a a live leg has no video-only line", "got \(String(describing: live.status))")
check(live.fallbackStatus == substitutionLine, "S5b a live leg with a substitution surfaces the line",
      "got \(String(describing: live.fallbackStatus))")
let videoOnly = AudioLegPlan(sinkPresent: false, pacingAttached: false, started: false, launchApplied: false,
                             selection: fallback)
check(videoOnly.status == AudioLegPlan.videoOnlyStatus, "S5c a video-only leg names itself")
check(videoOnly.fallbackStatus == nil, "S5d a leg that is not live does not borrow the fallback line",
      "got \(String(describing: videoOnly.fallbackStatus))")
let plainLive = AudioLegPlan(sinkPresent: true, pacingAttached: true, started: true, launchApplied: true)
check(plainLive.fallbackStatus == nil, "S5e a live leg with no selection measured prints no line")

// S6: the automatic pick was the first audio stream, not a default-disposition track. The line
// must not call that stream the file's default.
let firstTrack = AudioSelection(requestedIndex: 0, requestedCodec: "truehd", boundIndex: 1, boundCodec: "aac",
                                explicit: false, requestedWasDefault: false, decoderNote: nil)
check(firstTrack.fallbackStatus == "playing a different audio track (aac, stream 1) - the track it would have played (truehd, stream 0) is not supported",
      "S6 the line does not call a first-track pick the default", "got \(String(describing: firstTrack.fallbackStatus))")

// S7: no codec name for the dropped stream. The sentence still reads, with no empty slot.
let unknownCodec = AudioSelection(requestedIndex: 3, requestedCodec: nil, boundIndex: 4, boundCodec: "aac",
                                  explicit: false, requestedWasDefault: true, decoderNote: nil)
check(unknownCodec.fallbackStatus == "playing a different audio track (aac, stream 4) - the file's default (stream 3) is not supported",
      "S7 an unknown dropped codec leaves no empty slot", "got \(String(describing: unknownCodec.fallbackStatus))")

// S8: no stream was asked for (the container named no default and no preference), so the leg
// picked the first admitted stream. That is a default pick, not a substitution: the line would
// otherwise name "stream -1", a stream that does not exist.
let defaultPick = AudioSelection(requestedIndex: -1, requestedCodec: nil, boundIndex: 2, boundCodec: "aac",
                                 explicit: false, requestedWasDefault: true, decoderNote: nil)
check(!defaultPick.substituted, "S8a a default pick with no requested stream is not a substitution")
check(defaultPick.fallbackStatus == nil, "S8b a default pick prints no substitution line",
      "got \(String(describing: defaultPick.fallbackStatus))")
check(defaultPick.logToken == nil, "S8c a default pick writes no substitution token")

// A1-A7: one line per cause, exact, plus the rule that no cause is anonymous. The owner reads
// this line instead of a stack; a sixth cause that a path cannot name must say so rather than
// borrow one of the five.
let expectedLines: [AudioUnavailableCause: String] = [
    .noOutputDevice: "playing video without audio - no output device",
    .pacingRefused: "playing video without audio - the audio could not be kept in sync",
    .startRefused: "playing video without audio - the audio output would not start",
    .launchRefused: "playing video without audio - the audio output could not be opened",
    .deviceInventoryUnavailable: "playing video without audio - the output device list is unavailable",
    .unknown: "playing video without audio - the cause is not known",
]
check(AudioUnavailableCause.allCases.count == 6, "A1 six causes, no more", "got \(AudioUnavailableCause.allCases.count)")
for cause in AudioUnavailableCause.allCases {
    check(cause.line == expectedLines[cause], "A2 \(cause.rawValue) has its own line", "got \(cause.line)")
    check(!cause.line.isEmpty && cause.line.hasPrefix("playing video without audio - "),
          "A3 \(cause.rawValue) keeps the one voice", "got \(cause.line)")
}
check(Set(AudioUnavailableCause.allCases.map { $0.line }).count == 6,
      "A4 no two causes share a sentence, so a line always names its cause")
check(AudioUnavailableCause.unknown.line.hasSuffix("the cause is not known"),
      "A5 an unnamed cause says so instead of borrowing a diagnosis")
for cause in AudioUnavailableCause.allCases {
    check(cause.logToken == "audio_unavailable reason=\(cause.rawValue)",
          "A6 \(cause.rawValue) token names the cause", "got \(cause.logToken)")
}
check(!AudioUnavailableCause.allCases.contains { $0.line.contains("  ") || $0.line.hasSuffix(".") },
      "A7 no doubled spaces and no final period in any line")

print(failures == 0 ? "AUDIO SELECTION TESTS PASS" : "AUDIO SELECTION TEST FAILURES: \(failures)")
exit(failures == 0 ? 0 : 1)
