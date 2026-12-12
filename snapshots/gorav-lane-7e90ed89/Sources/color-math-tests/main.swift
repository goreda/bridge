// Linux harness entry point (not part of the module; the suite rides in
// ColorMathTests.swift). Exit code = failure count.
import Foundation
import GorAVPlaybackCore
exit(Int32(ColorMathTests.run()))
