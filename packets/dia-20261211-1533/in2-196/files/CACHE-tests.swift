import Foundation
import GorAVPlaybackCore

// in2-196 (PROP-demuxer-cache-state, PROP-paused-for-cache) tests. Counting
// runner. Eleven top-level check statements, no loop, so the run must print
// ALL_CHECKS_PASS n=11.

enum CACHERunner {
    static var passed = 0
    static var failed = 0
    static func check(_ condition: Bool, _ label: String) {
        if condition { passed += 1 } else { failed += 1; print("FAIL \(label)") }
    }
    static func main() {
        let full = "cache-bytes=1048576 fw-bytes=262144 seekable-ranges=0-100"
        // S1 an absent property is absent, not a zero
        check(readCacheState(cacheState: nil, pausedForCache: "no", generation: 7) == .failure(.absent), "S1 nil state is absent")
        // S2 a blank property is absent too
        check(readCacheState(cacheState: "  ", pausedForCache: "no", generation: 7) == .failure(.absent), "S2 blank state is absent")
        // S3 the two observed values come back as one report
        check(readCacheState(cacheState: full, pausedForCache: "no", generation: 7)
                == .success(CacheStateReport(generation: 7, cacheBytes: 1048576, forwardBytes: 262144, pausedForCache: false)),
              "S3 one report from two properties")
        // S4 a key this report does not read is ignored, not refused
        check(readCacheState(cacheState: "cache-bytes=10 fw-bytes=20 total-bytes=99 raw-input-rate=5", pausedForCache: "no", generation: 1)
                == .success(CacheStateReport(generation: 1, cacheBytes: 10, forwardBytes: 20, pausedForCache: false)),
              "S4 unknown keys ignored")
        // S5 the paused-for-cache flag reads yes as true
        check(readCacheState(cacheState: "cache-bytes=1 fw-bytes=1", pausedForCache: "yes", generation: 2)
                == .success(CacheStateReport(generation: 2, cacheBytes: 1, forwardBytes: 1, pausedForCache: true)),
              "S5 paused yes")
        // S6 and no as false
        check(readCacheState(cacheState: "cache-bytes=1 fw-bytes=1", pausedForCache: " no ", generation: 2)
                == .success(CacheStateReport(generation: 2, cacheBytes: 1, forwardBytes: 1, pausedForCache: false)),
              "S6 paused no")
        // S7 a missing fw-bytes is named as fw-bytes, never read as zero
        check(readCacheState(cacheState: "cache-bytes=1048576", pausedForCache: "no", generation: 3)
                == .failure(.malformed(field: "fw-bytes", reported: "cache-bytes=1048576")),
              "S7 missing fw-bytes named")
        // S8 a non-numeric cache-bytes is malformed, carrying the value token
        check(readCacheState(cacheState: "cache-bytes=12x fw-bytes=1", pausedForCache: "no", generation: 3)
                == .failure(.malformed(field: "cache-bytes", reported: "12x")),
              "S8 non-numeric cache-bytes")
        // S9 a negative cache-bytes is malformed
        check(readCacheState(cacheState: "cache-bytes=-5 fw-bytes=1", pausedForCache: "no", generation: 3)
                == .failure(.malformed(field: "cache-bytes", reported: "-5")),
              "S9 negative cache-bytes")
        // S10 an alias for the flag is malformed rather than accepted
        check(readCacheState(cacheState: "cache-bytes=1 fw-bytes=1", pausedForCache: "1", generation: 3)
                == .failure(.malformed(field: "paused-for-cache", reported: "1")),
              "S10 alias 1 refused")
        // S11 the generation is carried unchanged and two generations are two states
        let g7 = readCacheState(cacheState: "cache-bytes=1 fw-bytes=1", pausedForCache: "no", generation: 7)
        let g8 = readCacheState(cacheState: "cache-bytes=1 fw-bytes=1", pausedForCache: "no", generation: 8)
        check(g7 == .success(CacheStateReport(generation: 7, cacheBytes: 1, forwardBytes: 1, pausedForCache: false)) && g7 != g8,
              "S11 generation carried and part of equality")

        if passed + failed == 0 { print("ALL_CHECKS_PASS n=0"); exit(1) }
        if failed == 0 { print("ALL_CHECKS_PASS n=\(passed)"); exit(0) }
        print("FAILURES=\(failed)"); exit(1)
    }
}

@main
struct Main { static func main() { CACHERunner.main() } }
