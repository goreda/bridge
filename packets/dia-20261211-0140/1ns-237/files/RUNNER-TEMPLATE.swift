// 1ns-237: the required return shape. A return that is only the bare assertions
// cannot compile in the card's own tree, which is why 1ns-232 to 236 had to be
// re-cut. Ship THIS shape: import, a counting check, the assertions unchanged,
// a printed count, and exit codes that mean something.

import Foundation
import GorAVSubtitles

enum B11Runner {
    static var passed = 0
    static var failed = 0

    static func check(_ condition: Bool, _ label: String) {
        if condition { passed += 1 } else { failed += 1; print("FAIL \(label)") }
    }

    static func main() {
        // ... the 10 assertions from B11-tests.swift, byte for byte, each one
        //     calling check(...) as above ...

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
    static func main() { B11Runner.main() }
}
