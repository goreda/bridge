// in2-203 checks: a stereo admission non-match says which field failed, and the
// verdict's Bool is the Bool matches() returns.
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

let session = UUID(uuidString: "11111111-2222-3333-4444-555555555555")!
let otherSession = UUID(uuidString: "99999999-8888-7777-6666-555555555555")!

let accepted = StereoAdmissionSnapshot(session: session, source: "file:///vr180.mp4",
                                       sourceGeneration: 7, acceptanceEpoch: 42,
                                       selectedVideoIndex: 0, uncroppedWidth: 3840,
                                       uncroppedHeight: 1920)

// The rule as matches() states it (StereoLookStageSource.swift:103-105), written
// once here so every verdict below is compared against the shipped rule.
func shippedMatches(_ a: StereoAdmissionSnapshot, session: UUID, source: String,
                    sourceGeneration: UInt64?, acceptanceEpoch: UInt64) -> Bool {
    a.session == session && a.source == source &&
    a.sourceGeneration == sourceGeneration && a.acceptanceEpoch == acceptanceEpoch &&
    a.selectedVideoIndex >= 0 && a.uncroppedWidth > 0 && a.uncroppedHeight > 0
}

func verdict(_ a: StereoAdmissionSnapshot = accepted, session: UUID = session,
             source: String = "file:///vr180.mp4", sourceGeneration: UInt64? = 7,
             acceptanceEpoch: UInt64 = 42) -> StereoAdmissionVerdict {
    stereoAdmissionVerdict(accepted: a, session: session, source: source,
                           sourceGeneration: sourceGeneration, acceptanceEpoch: acceptanceEpoch)
}

// S1: everything equal is a match.
check("S1.matches", verdict() == .matches, "got=\(verdict())")

// S2: a different session names session, with both values.
let s2 = verdict(session: otherSession)
check("S2.session",
      s2 == .mismatch(.valueMismatch(field: .session, expected: session.uuidString,
                                     actual: otherSession.uuidString)),
      "got=\(s2)")

// S3: a different source names source, with both values.
let s3 = verdict(source: "file:///mono.mp4")
check("S3.source",
      s3 == .mismatch(.valueMismatch(field: .source, expected: "file:///vr180.mp4",
                                     actual: "file:///mono.mp4")),
      "got=\(s3)")

// S4: a nil incoming generation is a mismatch naming sourceGeneration, not a match.
let s4 = verdict(sourceGeneration: nil)
check("S4.generationNil",
      s4 == .mismatch(.valueMismatch(field: .sourceGeneration, expected: "7", actual: "none")),
      "got=\(s4)")

// S5: a stale generation names sourceGeneration.
let s5 = verdict(sourceGeneration: 6)
check("S5.generationStale",
      s5 == .mismatch(.valueMismatch(field: .sourceGeneration, expected: "7", actual: "6")),
      "got=\(s5)")

// S6: a different acceptance epoch names acceptanceEpoch.
let s6 = verdict(acceptanceEpoch: 41)
check("S6.epoch",
      s6 == .mismatch(.valueMismatch(field: .acceptanceEpoch, expected: "42", actual: "41")),
      "got=\(s6)")

// S7: a negative selected video index is an unusable value, not a mismatch.
let negativeIndex = StereoAdmissionSnapshot(session: session, source: "file:///vr180.mp4",
                                            sourceGeneration: 7, acceptanceEpoch: 42,
                                            selectedVideoIndex: -1, uncroppedWidth: 3840,
                                            uncroppedHeight: 1920)
let s7 = verdict(negativeIndex)
check("S7.selectedVideoIndex",
      s7 == .mismatch(.unusableValue(field: .selectedVideoIndex, value: -1)),
      "got=\(s7)")

// S8: a zero width is unusable, and it is reported as the width.
let zeroWidth = StereoAdmissionSnapshot(session: session, source: "file:///vr180.mp4",
                                        sourceGeneration: 7, acceptanceEpoch: 42,
                                        selectedVideoIndex: 0, uncroppedWidth: 0,
                                        uncroppedHeight: 1920)
check("S8.uncroppedWidth",
      verdict(zeroWidth) == .mismatch(.unusableValue(field: .uncroppedWidth, value: 0)),
      "got=\(verdict(zeroWidth))")

// S9: a zero height is unusable, and it is reported as the height.
let zeroHeight = StereoAdmissionSnapshot(session: session, source: "file:///vr180.mp4",
                                         sourceGeneration: 7, acceptanceEpoch: 42,
                                         selectedVideoIndex: 0, uncroppedWidth: 3840,
                                         uncroppedHeight: 0)
check("S9.uncroppedHeight",
      verdict(zeroHeight) == .mismatch(.unusableValue(field: .uncroppedHeight, value: 0)),
      "got=\(verdict(zeroHeight))")

// S10: with several fields wrong, the first in the shipped order is the one named.
let s10 = verdict(session: otherSession, source: "file:///mono.mp4", sourceGeneration: nil,
                  acceptanceEpoch: 41)
check("S10.firstFieldWins",
      s10.mismatch == .valueMismatch(field: .session, expected: session.uuidString,
                                     actual: otherSession.uuidString),
      "got=\(s10)")

// S11: the verdict's Bool is the Bool matches() returns, across the whole matrix.
var equivalence = true
var cases = 0
let generationOptions: [UInt64?] = [nil, 6, 7, 8]
for candidate in [accepted, zeroWidth, zeroHeight, negativeIndex] {
    for generation in generationOptions {
        for candidateSession in [session, otherSession] {
            for candidateSource in ["file:///vr180.mp4", "file:///mono.mp4"] {
                for epoch in [UInt64(41), 42] {
                    let got = stereoAdmissionVerdict(accepted: candidate, session: candidateSession,
                                                     source: candidateSource,
                                                     sourceGeneration: generation,
                                                     acceptanceEpoch: epoch).matched
                    let expected = shippedMatches(candidate, session: candidateSession,
                                                  source: candidateSource,
                                                  sourceGeneration: generation,
                                                  acceptanceEpoch: epoch)
                    cases += 1
                    if got != expected { equivalence = false }
                }
            }
        }
    }
}
check("S11.equivalenceWithShippedRule", equivalence && cases == 128, "cases=\(cases) equal=\(equivalence)")

// S12: a description names the field and, for a mismatch, both values.
let descriptions = StereoAdmissionMismatch.valueMismatch(field: .sourceGeneration, expected: "7",
                                                         actual: "none").description
let unusable = StereoAdmissionMismatch.unusableValue(field: .uncroppedWidth, value: 0).description
check("S12.descriptionNamesField",
      descriptions == "stereo admission sourceGeneration mismatch: expected 7, got none"
      && unusable == "stereo admission uncroppedWidth is unusable: 0",
      "mismatch=\(descriptions) unusable=\(unusable)")

if passed == 0 {
    print("NO_CHECKS_MEASURED")
    exit(1)
}
print("ALL_CHECKS_PASS n=\(passed)")
