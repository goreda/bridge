import Foundation
import GorAVSubtitles

// 1ns-233 (CONF-global-sub-margin-x and CONF-global-sub-margin-y) counting runner, built from the card's fragment
// files/B05-tests.swift per packets/dia-20261211-0105/COUNTING-RUNNER.md.
// The 8 assertions and their explanatory comments below are the fragment's
// lines byte for byte, at their original indentation; the fragment's
// "to append to / check(_:_:) assumed" header is replaced by this runner
// header. The wrapper - imports, @main, the check(_:_:) helper, the
// counters - is new. ALL_CHECKS_PASS n=8 and exit 0 on success,
// FAILURES=n and exit 1 on failure, FAILURES=0-but-no-checks and exit 1
// when no check ran.
@main
struct B05Tests {
    static var passed = 0
    static var failures = 0
    static func check(_ cond: Bool, _ name: String) {
        if cond { passed += 1 } else { failures += 1; FileHandle.standardError.write(Data(("FAIL: \(name)\n").utf8)) }
    }

    static func main() {
// M1: the row's own combination carries: x=100, y=5 scaled pixels against a
//     1280x720 extent leaves usable area on both axes (200 < 1280, 10 < 720).
check(SubtitleTypography.margins(configuredX: 100, configuredY: 5, screenWidth: 1280, screenHeight: 720) == .success(SubtitleTypography.SubtitleMargins(x: 100, y: 5)), "M1 the row's pair carries against an ordinary extent")
// M2: the boundary is screen-relative and REPORTED: doubled x reaching the
//     width refuses as .noUsableAreaX, never clamped.
check(SubtitleTypography.margins(configuredX: 640, configuredY: 5, screenWidth: 1280, screenHeight: 720) == .failure(.noUsableAreaX), "M2 2x == width is the reported boundary")
check(SubtitleTypography.margins(configuredX: 700, configuredY: 5, screenWidth: 1280, screenHeight: 720) == .failure(.noUsableAreaX), "M2b beyond the boundary also refuses")
// M3: the y axis has the same rule.
check(SubtitleTypography.margins(configuredX: 25, configuredY: 360, screenWidth: 1280, screenHeight: 720) == .failure(.noUsableAreaY), "M3 2y == height refuses on its own axis")
// M4: non-finite inputs refuse, on any parameter.
check(SubtitleTypography.margins(configuredX: .nan, configuredY: 5, screenWidth: 1280, screenHeight: 720) == .failure(.nonFinite), "M4a non-finite x refused")
check(SubtitleTypography.margins(configuredX: 25, configuredY: 5, screenWidth: .infinity, screenHeight: 720) == .failure(.nonFinite), "M4b non-finite extent refused")
// M5: a non-positive extent is refused before the boundary rule.
check(SubtitleTypography.margins(configuredX: 25, configuredY: 5, screenWidth: 0, screenHeight: 720) == .failure(.nonPositiveExtent), "M5 zero width refused as nonPositiveExtent")
// M6: negative margins carry (mpv accepts them; not reinterpreted here).
check(SubtitleTypography.margins(configuredX: -10, configuredY: -5, screenWidth: 1280, screenHeight: 720) == .success(SubtitleTypography.SubtitleMargins(x: -10, y: -5)), "M6 negatives carry")

        if failures == 0 && passed == 0 { FileHandle.standardError.write(Data(("FAILURES=0-but-no-checks\n").utf8)); exit(1) }
        if failures == 0 { print("ALL_CHECKS_PASS n=\(passed)") } else { print("FAILURES=\(failures)") }
        exit(failures == 0 ? 0 : 1)
    }
}
