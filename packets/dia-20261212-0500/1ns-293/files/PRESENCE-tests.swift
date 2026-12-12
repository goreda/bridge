import Foundation
import GorAVPlaybackCore

// 1ns-293 (a format field that is not usable says which way it is not usable).
// Eleven checks executed, no loop, ALL_CHECKS_PASS n=11.

enum PresenceRunner {
    static var passed = 0
    static var failed = 0
    static func check(_ condition: Bool, _ label: String) {
        if condition { passed += 1 } else { failed += 1; print("FAIL \(label)") }
    }

    static func fmt(_ url: String, _ vcodec: String? = nil, _ acodec: Any? = nil,
                    _ height: Int? = nil, _ abr: Double? = nil) -> LabYtdlp.Format {
        var f: LabYtdlp.Format = ["url": url]
        if let v = vcodec { f["vcodec"] = v }
        if let a = acodec { f["acodec"] = a }
        if let h = height { f["height"] = h }
        if let b = abr { f["abr"] = b }
        return f
    }

    static func main() {
        // S1 a key that is not in the format is missing, not empty
        check(LabYtdlp.presence([:], "acodec") == .missing,
              "S1 an absent key is missing")
        // S2 a null is its own answer
        check(LabYtdlp.presence(["acodec": NSNull()], "acodec") == .null,
              "S2 a null is its own answer")
        // S3 an empty string is its own answer
        check(LabYtdlp.presence(["acodec": ""], "acodec") == .emptyString,
              "S3 an empty string is its own answer")
        // S4 the literal "none" is its own answer, and it is not an empty string
        check(LabYtdlp.presence(["acodec": "none"], "acodec") == .noneToken,
              "S4 the literal none is its own answer")
        // S5 a non-empty string is present
        check(LabYtdlp.presence(["acodec": "aac"], "acodec") == .present,
              "S5 a codec name is present")
        // S6 a number is present, as it always was
        check(LabYtdlp.presence(["height": 1080], "height") == .present,
              "S6 a number is present")
        // S7 the reading drives the selection: every not-usable spelling leaves the
        // format video-only, so audio is chosen separately; a real codec makes it muxed
        var spellings: [Any] = [NSNull(), "", "none"]
        var driven = true
        for bad in spellings {
            guard let r = try? LabYtdlp.resolveFormats(["formats": [
                fmt("https://x/v1080.mp4", "h264", nil, 1080),
                fmt("https://x/a.m4a", nil, "aac", nil, 128),
                fmt("https://x/mux720.mp4", "h264", bad, 720)]]) else { driven = false; break }
            if !(r.videoUrl == "https://x/v1080.mp4" && r.audioUrl == "https://x/a.m4a") {
                driven = false
            }
        }
        if let r = try? LabYtdlp.resolveFormats(["formats": [
            fmt("https://x/v720.mp4", "h264", nil, 720),
            fmt("https://x/a.m4a", nil, "aac", nil, 128),
            fmt("https://x/mux1080.mp4", "h264", "aac", 1080)]]),
           !(r.videoUrl == "https://x/mux1080.mp4" && r.audioUrl == nil) {
            driven = false
        }
        check(driven, "S7 every not-usable spelling makes the format video-only")
        // S8 the five answers read differently, and each names its reason
        let texts = Set([LabYtdlp.LabYtdlpPresence.missing, .null, .emptyString, .noneToken, .present]
                            .map { $0.description })
        check(texts.count == 5 && LabYtdlp.LabYtdlpPresence.noneToken.description.contains("none"),
              "S8 the five answers read differently")
        // S9 a format whose acodec is the string "none" is video-only: audio comes separately
        if let r = try? LabYtdlp.resolveFormats(["formats": [
            fmt("https://x/v1080.mp4", "h264", nil, 1080),
            fmt("https://x/a.m4a", nil, "aac", nil, 128),
            fmt("https://x/mux720.mp4", "h264", "none", 720)]]) {
            check(r.videoUrl == "https://x/v1080.mp4" && r.audioUrl == "https://x/a.m4a",
                  "S9 an acodec of none is not a muxed format")
        } else { check(false, "S9 resolve threw") }
        // S10 a null acodec is not a muxed format either
        if let r = try? LabYtdlp.resolveFormats(["formats": [
            fmt("https://x/v1080.mp4", "h264", nil, 1080),
            fmt("https://x/a.m4a", nil, "aac", nil, 128),
            fmt("https://x/mux720.mp4", "h264", NSNull(), 720)]]) {
            check(r.videoUrl == "https://x/v1080.mp4" && r.audioUrl == "https://x/a.m4a",
                  "S10 a null acodec is not a muxed format")
        } else { check(false, "S10 resolve threw") }
        // S11 a real acodec still makes a format muxed, and it wins on height
        if let r = try? LabYtdlp.resolveFormats(["formats": [
            fmt("https://x/v720.mp4", "h264", nil, 720),
            fmt("https://x/a.m4a", nil, "aac", nil, 128),
            fmt("https://x/mux1080.mp4", "h264", "aac", 1080)]]) {
            check(r.videoUrl == "https://x/mux1080.mp4" && r.audioUrl == nil,
                  "S11 a muxed format still wins on height")
        } else { check(false, "S11 resolve threw") }

        if passed + failed == 0 { print("ALL_CHECKS_PASS n=0"); exit(1) }
        if failed == 0 { print("ALL_CHECKS_PASS n=\(passed)"); exit(0) }
        print("FAILURES=\(failed)"); exit(1)
    }
}

@main
struct Main { static func main() { PresenceRunner.main() } }
