import Foundation
import GorAVSubtitles
// in2-91 (a): edge cases of issueLimit. Mode "imax" and "min" are meant to be run as separate processes (a trap ends the process).
func C(_ i: Int, _ s: Double, _ e: Double) -> SubtitleCue { SubtitleCue(index: i, startSeconds: s, endSeconds: e, lines: ["x"]) }
let a = CommandLine.arguments
let two = [C(1, 0, 10), C(2, 5, 15)]
switch a.count > 1 ? a[1] : "" {
case "imax": let s = SubtitleSchedule(cues: two, issueLimit: Int.max); print("imax issues=\(s.issues.count) truncated=\(s.issuesTruncated)")
case "imax-1": let s = SubtitleSchedule(cues: two, issueLimit: Int.max - 1); print("imax-1 issues=\(s.issues.count) truncated=\(s.issuesTruncated)")
case "imax-empty": let s = SubtitleSchedule(cues: [], issueLimit: Int.max); print("imax on an empty list issues=\(s.issues.count) truncated=\(s.issuesTruncated)")
case "neg": for l in [-1, -1000, Int.min] { let s = SubtitleSchedule(cues: two, issueLimit: l); print("limit \(l): issues=\(s.issues.count) truncated=\(s.issuesTruncated)") }
          let z = SubtitleSchedule(cues: two, issueLimit: 0); print("limit 0: issues=\(z.issues.count) truncated=\(z.issuesTruncated)")
case "count": let s = SubtitleSchedule(cues: two); #if COUNT
    print("issueCount=\(s.issueCount)") #else
    print("no issueCount in this module (\(s.issues.count) issues listed)") #endif
default: print("modes: imax imax-1 imax-empty neg count")
}
