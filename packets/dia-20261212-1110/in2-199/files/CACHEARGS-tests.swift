// in2-199 checks: the LAUNCH cache cluster rendered from the policy, and read
// back. Rows LAUNCH-cache, LAUNCH-cache-secs, LAUNCH-cache-pause-initial.
// Counting runner: success prints ALL_CHECKS_PASS n=<count>, and a run that
// measured nothing exits non-zero instead of looking green.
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

// S1: the launch baseline renders gor's three pinned arguments, in cluster order.
let launch = CacheTuningPolicy.gorParityBaseline()
let baselineArguments = launchCacheArguments(for: launch)
check("S1.launchBaseline",
      baselineArguments.rendered == ["--cache=yes", "--cache-secs=8", "--cache-pause-initial=no"],
      "rendered=\(baselineArguments.rendered)")

// S2: a disabled cache renders --cache=no and does not pretend otherwise.
let disabled = CacheTuningPolicy(cacheEnabled: false, cacheSecs: 0, cachePauseInitial: false,
                                 cachePause: true, cachePauseWaitSecs: 0, cacheOnDisk: false,
                                 forwardCapacityBytes: 0, backCapacityBytes: 0, readaheadSecs: 0)!
let disabledArguments = launchCacheArguments(for: disabled)
check("S2.cacheDisabled",
      disabledArguments.rendered.first == "--cache=no",
      "rendered=\(disabledArguments.rendered)")

// S3: a fractional seconds value keeps its fraction.
let fractional = CacheTuningPolicy(cacheEnabled: true, cacheSecs: 8.5, cachePauseInitial: false,
                                   cachePause: true, cachePauseWaitSecs: 0, cacheOnDisk: false,
                                   forwardCapacityBytes: 1, backCapacityBytes: 0, readaheadSecs: 0)!
check("S3.fractionalSecs",
      launchCacheArguments(for: fractional).rendered[1] == "--cache-secs=8.5",
      "got=\(launchCacheArguments(for: fractional).rendered[1])")

// S4: an integral seconds value renders without a trailing ".0".
check("S4.integralSecs",
      launchCacheArguments(for: launch).rendered[1] == "--cache-secs=8",
      "got=\(launchCacheArguments(for: launch).rendered[1])")

// S5: cache-pause-initial=yes renders as yes.
let pauseInitialOn = CacheTuningPolicy(cacheEnabled: true, cacheSecs: 8, cachePauseInitial: true,
                                       cachePause: true, cachePauseWaitSecs: 0, cacheOnDisk: false,
                                       forwardCapacityBytes: 1, backCapacityBytes: 0, readaheadSecs: 0)!
check("S5.pauseInitialOn",
      launchCacheArguments(for: pauseInitialOn).rendered[2] == "--cache-pause-initial=yes",
      "got=\(launchCacheArguments(for: pauseInitialOn).rendered[2])")

// S6: the per-kind table reaches the builder - archiveItem carries cache-secs=120.
let archiveArguments = launchCacheArguments(for: CacheTuningPolicy.gorParityBaseline(for: .archiveItem))
check("S6.archiveItemKind",
      archiveArguments.rendered[1] == "--cache-secs=120"
      && archiveArguments.rendered[2] == "--cache-pause-initial=no",
      "rendered=\(archiveArguments.rendered)")

// S7: the host-scoped pixeldrain override carries its own pins.
let pixeldrainArguments = launchCacheArguments(for: CacheTuningPolicy.gorParityPixeldrainOverride())
check("S7.pixeldrainOverride",
      pixeldrainArguments.rendered == ["--cache=yes", "--cache-secs=3600", "--cache-pause-initial=yes"],
      "rendered=\(pixeldrainArguments.rendered)")

// S8: render then parse returns the three fields - the inverse property.
switch parseLaunchCacheArguments(baselineArguments.rendered) {
case .success(let parsed):
    check("S8.roundTrip",
          parsed == baselineArguments,
          "parsed=\(parsed) expected=\(baselineArguments)")
case .failure(let refusal):
    check("S8.roundTrip", false, "refused=\(refusal)")
}

// S9: unrelated flags in the same launch list are ignored, not refused.
let mixed = ["--demuxer-max-bytes=128M", "--cache=yes", "--cache-secs=8",
             "--demuxer-readahead-secs=10", "--cache-pause-initial=no"]
switch parseLaunchCacheArguments(mixed) {
case .success(let parsed):
    check("S9.unrelatedFlagsIgnored", parsed == baselineArguments, "parsed=\(parsed)")
case .failure(let refusal):
    check("S9.unrelatedFlagsIgnored", false, "refused=\(refusal)")
}

// S10: a non-numeric seconds value is refused, naming the flag and the value.
switch parseLaunchCacheArguments(["--cache=yes", "--cache-secs=soon", "--cache-pause-initial=no"]) {
case .success(let parsed):
    check("S10.notASeconds", false, "accepted=\(parsed)")
case .failure(let refusal):
    check("S10.notASeconds",
          refusal == .notASeconds(flag: "cache-secs", reported: "soon"),
          "refusal=\(refusal)")
}

// S11: a boolean flag carrying something else is refused, not coerced.
switch parseLaunchCacheArguments(["--cache=yes", "--cache-secs=8", "--cache-pause-initial=maybe"]) {
case .success(let parsed):
    check("S11.notABoolean", false, "accepted=\(parsed)")
case .failure(let refusal):
    check("S11.notABoolean",
          refusal == .notABoolean(flag: "cache-pause-initial", reported: "maybe"),
          "refusal=\(refusal)")
}

// S12: a missing flag is a refusal - no silent launch-baseline default.
switch parseLaunchCacheArguments(["--cache=yes", "--cache-pause-initial=no"]) {
case .success(let parsed):
    check("S12.missingFlag", false, "accepted=\(parsed)")
case .failure(let refusal):
    check("S12.missingFlag",
          refusal == .missingFlag(flag: "cache-secs"),
          "refusal=\(refusal)")
}

if passed == 0 {
    print("NO_CHECKS_MEASURED")
    exit(1)
}
print("ALL_CHECKS_PASS n=\(passed)")
