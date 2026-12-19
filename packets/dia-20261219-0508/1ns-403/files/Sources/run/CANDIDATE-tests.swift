import Foundation
import GorAVSubtitles

// Acceptance for 1ns-403: a dropped sidecar candidate says which field was empty.
// Base arm: this file does not compile against the base SubtitleSidecarPlan.swift, because
// CandidateRefusal and make(path:tag:format:) do not exist there - the red arm is by construction.

var pass = 0
var fail = 0

func check(_ name: String, _ ok: Bool, _ detail: @autoclosure () -> String = "") {
    if ok {
        pass += 1
        print("PASS \(name)")
    } else {
        fail += 1
        print("FAIL \(name) \(detail())")
    }
}

// 1. the two refusals are told apart
check("an empty path is named",
      SubtitleSidecarCandidate.make(path: "", tag: nil, format: "srt") == .failure(.emptyPath))
check("an empty format is named",
      SubtitleSidecarCandidate.make(path: "/films/a.srt", tag: nil, format: "") == .failure(.emptyFormat))
check("the empty path wins when both are empty",
      SubtitleSidecarCandidate.make(path: "", tag: nil, format: "") == .failure(.emptyPath))
check("the refusal carries a readable sentence",
      String(describing: SubtitleSidecarCandidate.CandidateRefusal.emptyFormat).contains("format"))

// 2. a good candidate is built with its fields untouched
switch SubtitleSidecarCandidate.make(path: "/films/a.tr.srt", tag: "tr", format: "srt") {
case .success(let c):
    check("the path is kept", c.path == "/films/a.tr.srt")
    check("the tag is kept", c.tag == "tr")
    check("the format is kept", c.format == "srt")
case .failure(let why):
    check("a good candidate is built", false, "refused \(why)")
}

// 3. the old initialiser is unchanged for its callers
check("init? still answers nil for an empty path",
      SubtitleSidecarCandidate(path: "", tag: nil, format: "srt") == nil)
check("init? still answers nil for an empty format",
      SubtitleSidecarCandidate(path: "/films/a.srt", tag: nil, format: "") == nil)
check("init? still builds a good candidate",
      SubtitleSidecarCandidate(path: "/films/a.srt", tag: nil, format: "srt")?.path == "/films/a.srt")

if pass == 0 {
    print("NO_CHECKS_MEASURED")
    exit(1)
}
if fail > 0 {
    print("CHECKS_FAILED n=\(fail)")
    exit(1)
}
print("ALL_CHECKS_PASS n=\(pass)")
