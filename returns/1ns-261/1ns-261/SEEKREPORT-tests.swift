import Foundation
import GorAVPlaybackCore

// 1ns-261 (PROP-seeking) tests. Counting runner. Ten top-level check statements,
// no loop, so the run must print ALL_CHECKS_PASS n=10.

enum SEEKREPORTRunner {
    static var passed = 0
    static var failed = 0

    static func check(_ condition: Bool, _ label: String) {
        if condition { passed += 1 } else { failed += 1; print("FAIL \(label)") }
    }

    static func main() {
        // S1 the absent property is .unavailable, not "not seeking"
        check(seekReport(reported: nil, returnTo: nil) == .success(.unavailable), "S1 absent is unavailable")

        // S2 mpv's "no" is idle, with no origin carried
        check(seekReport(reported: "no", returnTo: nil) == .success(.idle), "S2 no is idle")

        // S3 "false" is the same answer as "no"
        check(seekReport(reported: "false", returnTo: nil) == .success(.idle), "S3 false is idle")

        // S4 the bool token is case-insensitive and the origin is carried
        check(seekReport(reported: "YES", returnTo: "paused") == .success(.seeking(returnTo: .paused)), "S4 YES carries paused origin")

        // S5 the playing origin is a distinct case, not the same one
        check(seekReport(reported: "true", returnTo: "playing") == .success(.seeking(returnTo: .playing)), "S5 true carries playing origin")

        // S6 the origin is trimmed before the comparison
        check(seekReport(reported: "1", returnTo: " paused ") == .success(.seeking(returnTo: .paused)), "S6 padded origin trimmed")

        // S7 seeking with no origin is refused, never defaulted to playing
        check(seekReport(reported: "yes", returnTo: nil) == .failure(.returnStateMissing), "S7 seeking without origin refused")

        // S8 an origin while idle is a contradiction and is refused
        check(seekReport(reported: "no", returnTo: "paused") == .failure(.returnStateOnIdle(reported: "paused")), "S8 origin on idle refused")

        // S9 a non-bool token carries the string as passed
        check(seekReport(reported: "Maybe", returnTo: nil) == .failure(.notABool(reported: "Maybe")), "S9 Maybe refused as notABool")

        // S10 an unknown origin is refused, never mapped to the nearest state
        check(seekReport(reported: "yes", returnTo: "rewinding") == .failure(.returnStateUnrecognised(reported: "rewinding")), "S10 rewinding refused")

        if passed + failed == 0 {
            print("ALL_CHECKS_PASS n=0")
            exit(1)
        }
        if failed == 0 {
            print("ALL_CHECKS_PASS n=\(passed)")
            exit(0)
        }
        print("FAILURES=\(failed)")
        exit(1)
    }
}

@main
struct Main {
    static func main() { SEEKREPORTRunner.main() }
}
