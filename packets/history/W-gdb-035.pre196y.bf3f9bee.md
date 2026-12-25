# W-gdb-035 A/V sync boundary decision goldens
state: candidate
solver lab: unclaimed
reviewer lab: unclaimed
id: W-gdb-035

```packet-json
[product source removed 2026-12-25: 96 lines of product code; BLOCK 2536(a)]
```

## problem (what fails for the user)
wait/present/drop decisions at the tolerance boundary are where frame-drop and desync bugs live; the decision function exists but lacks boundary-precision goldens.

## reproducer
- repo: ohal/gorav @ 2112af0d60df16c5473173b664903f76ce54173e (branch ohal/gorav; PR #3 head).
- real source: Sources/GorAVPlaybackCore/PlaybackCore.swift (sha256 0a128f51; FrameDecision + AVSyncDecider.decide below, lines 17-75).
- real test command: the returned checker runs on Linux; existing ledger/pacing suites stay green.

## expected behaviour
goldens at +/-1ms around the thresholds: straddling sequences, drop-burst recovery; expected decision per frame with the tolerance constant named explicitly; JSON fixtures + checker.

## exact call site and interface
AVSyncDecider.decide's signature and FrameDecision's cases (pinned excerpt) are the asserted interface.

## behaviour that must not change
the decision function's semantics at the pin stay; no physical-device claims.

## acceptance test (from the product repo)
goldens replay green against the pinned function; a +/-1ms flip is caught.

## pinned excerpts (gorav-src @ 2112af0d60df16c5473173b664903f76ce54173e)
### Sources/GorAVPlaybackCore/PlaybackCore.swift (sha256 0a128f51, lines 17-75 of 1382)
```swift id=source1
[product source removed 2026-12-25: 54 lines of product code; BLOCK 2536(a)]
```

## roles and state
solver lab: unclaimed. reviewer lab: unclaimed (writes failure cases first, blind to the fix). neither approval is product acceptance; the owner's eyes close it.

secret scan: clean

```json id=fixtures1
{"ticks":[{"pts":1.0,"now":0.981,"frameDuration":0.04,"expect":"show"},{"pts":1.0,"now":1.021,"frameDuration":0.04,"expect":"drop"},{"pts":1.0,"now":0.979,"frameDuration":0.04,"expect":"wait(0.021)"}],"toleranceMs":1}
```

## repair note (arch-196x item 4)
run_recipe.inline_files added by the code owner: avsync-golden-tests target sources + kits/avsync-goldens fixtures vendored on gorav main (arch-196s disposition 3/15, H0593), plus Package.swift from the pin with the product+target wiring lines for avsync-golden-tests added (same wiring as the integrator applied on main).

```text id=rf1
[product source removed 2026-12-25: 39 lines of product code; BLOCK 2536(a)]
```

```text id=rf2
{
 "dropBurstRecovery": [
  {
   "name": "drop-burst-recovery",
   "ticks": [
    {
     "expect": {
      "decision": "drop"
     },
     "fdBits": "3fa47ae147ae147b",
     "frameDuration": 0.04,
     "note": "lag 100ms",
     "now": 4.1,
     "nowBits": "4010666666666666",
     "pts": 4.0,
     "ptsBits": "4010000000000000"
    },
    {
     "expect": {
      "decision": "drop"
     },
     "fdBits": "3fa47ae147ae147b",
     "frameDuration": 0.04,
     "note": "lag 90ms",
     "now": 4.13,
     "nowBits": "4010851eb851eb85",
     "pts": 4.04,
     "ptsBits": "401028f5c28f5c29"
    },
    {
     "expect": {
      "decision": "drop"
     },
     "fdBits": "3fa47ae147ae147b",
     "frameDuration": 0.04,
     "note": "lag 80ms",
     "now": 4.16,
     "nowBits": "4010a3d70a3d70a4",
     "pts": 4.08,
     "ptsBits": "401051eb851eb852"
    },
    {
     "expect": {
      "decision": "drop"
     },
     "fdBits": "3fa47ae147ae147b",
     "frameDuration": 0.04,
     "note": "lag 70ms",
     "now": 4.19,
     "nowBits": "4010c28f5c28f5c3",
     "pts": 4.12,
     "ptsBits": "40107ae147ae147b"
    },
    {
     "expect": {
      "decision": "drop"
     },
     "fdBits": "3fa47ae147ae147b",
     "frameDuration": 0.04,
     "note": "lag 60ms",
     "now": 4.22,
     "nowBits": "4010e147ae147ae1",
     "pts": 4.16,
     "ptsBits": "4010a3d70a3d70a4"
    },
    {
     "expect": {
      "decision": "drop"
     },
     "fdBits": "3fa47ae147ae147b",
     "frameDuration": 0.04,
     "note": "lag 50ms",
     "now": 4.25,
     "nowBits": "4011000000000000",
     "pts": 4.2,
     "ptsBits": "4010cccccccccccd"
    },
    {
     "expect": {
      "decision": "drop"
     },
     "fdBits": "3fa47ae147ae147b",
     "frameDuration": 0.04,
     "note": "lag 40ms",
     "now": 4.28,
     "nowBits": "40111eb851eb851f",
     "pts": 4.24,
     "ptsBits": "4010f5c28f5c28f6"
    },
    {
     "expect": {
      "decision": "drop"
     },
     "fdBits": "3fa47ae147ae147b",
     "frameDuration": 0.04,
     "note": "lag 30ms",
     "now": 4.3100000000000005,
     "nowBits": "40113d70a3d70a3e",
     "pts": 4.28,
     "ptsBits": "40111eb851eb851f"
    },
    {
     "expect": {
      "decision": "show"
     },
     "fdBits": "3fa47ae147ae147b",
     "frameDuration": 0.04,
     "note": "lag 20ms",
     "now": 4.34,
     "nowBits": "40115c28f5c28f5c",
     "pts": 4.32,
     "ptsBits": "401147ae147ae148"
    },
    {
     "expect": {
      "decision": "show"
     },
     "fdBits": "3fa47ae147ae147b",
     "frameDuration": 0.04,
     "note": "lag 10ms",
     "now": 4.37,
     "nowBits": "40117ae147ae147b",
     "pts": 4.36,
     "ptsBits": "401170a3d70a3d71"
    },
    {
     "expect": {
      "decision": "show"
     },
     "fdBits": "3fa47ae147ae147b",
     "frameDuration": 0.04,
     "note": "lag 0ms",
     "now": 4.4,
     "nowBits": "401199999999999a",
     "pts": 4.4,
     "ptsBits": "401199999999999a"
    },
    {
     "expect": {
      "decision": "show"
     },
     "fdBits": "3fa47ae147ae147b",
     "frameDuration": 0.04,
     "note": "lag -10ms",
     "now": 4.430000000000001,
     "nowBits": "4011b851eb851eb9",
     "pts": 4.44,
     "ptsBits": "4011c28f5c28f5c3"
    }
   ]
  }
 ],
 "maxWaitSeconds": 1.0,
 "straddlingSequences": [
  {
   "name": "late-edge+early-edge",
   "ticks": [
    {
     "expect": {
      "decision": "show"
     },
     "fdBits": "3fa47ae147ae147b",
     "frameDuration": 0.04,
     "note": "late edge -3ms",
     "now": 1.0170000000000001,
     "nowBits": "3ff045a1cac08313",
     "pts": 1.0,
     "ptsBits": "3ff0000000000000"
    },
    {
     "expect": {
      "decision": "show"
     },
     "fdBits": "3fa47ae147ae147b",
     "frameDuration": 0.04,
     "note": "late edge -2ms",
     "now": 1.018,
     "nowBits": "3ff049ba5e353f7d",
     "pts": 1.0,
     "ptsBits": "3ff0000000000000"
    },
    {
     "expect": {
      "decision": "show"
     },
     "fdBits": "3fa47ae147ae147b",
     "frameDuration": 0.04,
     "note": "late edge -1ms",
     "now": 1.0190000000000001,
     "nowBits": "3ff04dd2f1a9fbe8",
     "pts": 1.0,
     "ptsBits": "3ff0000000000000"
    },
    {
     "expect": {
      "decision": "drop"
     },
     "fdBits": "3fa47ae147ae147b",
     "frameDuration": 0.04,
     "note": "late edge +0ms",
     "now": 1.02,
     "nowBits": "3ff051eb851eb852",
     "pts": 1.0,
     "ptsBits": "3ff0000000000000"
    },
    {
     "expect": {
      "decision": "drop"
     },
     "fdBits": "3fa47ae147ae147b",
     "frameDuration": 0.04,
     "note": "late edge +1ms",
     "now": 1.021,
     "nowBits": "3ff05604189374bc",
     "pts": 1.0,
     "ptsBits": "3ff0000000000000"
    },
    {
     "expect": {
      "decision": "drop"
     },
     "fdBits": "3fa47ae147ae147b",
     "frameDuration": 0.04,
     "note": "late edge +2ms",
     "now": 1.022,
     "nowBits": "3ff05a1cac083127",
     "pts": 1.0,
     "ptsBits": "3ff0000000000000"
    },
    {
     "expect": {
      "decision": "drop"
     },
     "fdBits": "3fa47ae147ae147b",
     "frameDuration": 0.04,
     "note": "late edge +3ms",
     "now": 1.023,
     "nowBits": "3ff05e353f7ced91",
     "pts": 1.0,
     "ptsBits": "3ff0000000000000"
    },
    {
     "expect": {
      "decision": "show"
     },
     "fdBits": "3fa47ae147ae147b",
     "frameDuration": 0.04,
     "note": "early edge -3ms",
     "now": 0.983,
     "nowBits": "3fef74bc6a7ef9db",
     "pts": 1.0,
     "ptsBits": "3ff0000000000000"
    },
    {
     "expect": {
      "decision": "show"
     },
     "fdBits": "3fa47ae147ae147b",
     "frameDuration": 0.04,
     "note": "early edge -2ms",
     "now": 0.982,
     "nowBits": "3fef6c8b43958106",
     "pts": 1.0,
     "ptsBits": "3ff0000000000000"
    },
    {
     "expect": {
      "decision": "show"
     },
     "fdBits": "3fa47ae147ae147b",
     "frameDuration": 0.04,
     "note": "early edge -1ms",
     "now": 0.981,
     "nowBits": "3fef645a1cac0831",
     "pts": 1.0,
     "ptsBits": "3ff0000000000000"
    },
    {
     "expect": {
      "decision": "wait",
      "waitBits": "3f947ae147ae1480",
      "waitSeconds": 0.020000000000000018
     },
     "fdBits": "3fa47ae147ae147b",
     "frameDuration": 0.04,
     "note": "early edge +0ms",
     "now": 0.98,
     "nowBits": "3fef5c28f5c28f5c",
     "pts": 1.0,
     "ptsBits": "3ff0000000000000"
    },
    {
     "expect": {
      "decision": "wait",
      "waitBits": "3f95810624dd2f20",
      "waitSeconds": 0.02100000000000002
     },
     "fdBits": "3fa47ae147ae147b",
     "frameDuration": 0.04,
     "note": "early edge +1ms",
     "now": 0.979,
     "nowBits": "3fef53f7ced91687",
     "pts": 1.0,
     "ptsBits": "3ff0000000000000"
    },
    {
     "expect": {
      "decision": "wait",
      "waitBits": "3f96872b020c49c0",
      "waitSeconds": 0.02200000000000002
     },
     "fdBits": "3fa47ae147ae147b",
     "frameDuration": 0.04,
     "note": "early edge +2ms",
     "now": 0.978,
     "nowBits": "3fef4bc6a7ef9db2",
     "pts": 1.0,
     "ptsBits": "3ff0000000000000"
    },
    {
     "expect": {
      "decision": "wait",
      "waitBits": "3f978d4fdf3b6460",
      "waitSeconds": 0.02300000000000002
     },
     "fdBits": "3fa47ae147ae147b",
     "frameDuration": 0.04,
     "note": "early edge +3ms",
     "now": 0.977,
     "nowBits": "3fef4395810624dd",
     "pts": 1.0,
     "ptsBits": "3ff0000000000000"
    }
   ]
  }
 ],
 "thresholdRows": [
  {
   "expect": {
    "decision": "show"
   },
   "fdBits": "3fa47ae147ae147b",
   "frameDuration": 0.04,
   "group": "threshold-late",
   "now": 1.019,
   "nowBits": "3ff04dd2f1a9fbe7",
   "offsetMs": -1,
   "pts": 1.0,
   "ptsBits": "3ff0000000000000"
  },
  {
   "expect": {
    "decision": "drop"
   },
   "fdBits": "3fa47ae147ae147b",
   "frameDuration": 0.04,
   "group": "threshold-late",
   "now": 1.02,
   "nowBits": "3ff051eb851eb852",
   "offsetMs": 0,
   "pts": 1.0,
   "ptsBits": "3ff0000000000000"
  },
  {
   "expect": {
    "decision": "drop"
   },
   "fdBits": "3fa47ae147ae147b",
   "frameDuration": 0.04,
   "group": "threshold-late",
   "now": 1.021,
   "nowBits": "3ff05604189374bc",
   "offsetMs": 1,
   "pts": 1.0,
   "ptsBits": "3ff0000000000000"
  },
  {
   "expect": {
    "decision": "show"
   },
   "fdBits": "3fa47ae147ae147b",
   "frameDuration": 0.04,
   "group": "threshold-early",
   "now": 0.981,
   "nowBits": "3fef645a1cac0831",
   "offsetMs": -1,
   "pts": 1.0,
   "ptsBits": "3ff0000000000000"
  },
  {
   "expect": {
    "decision": "wait",
    "waitBits": "3f947ae147ae1480",
    "waitSeconds": 0.020000000000000018
   },
   "fdBits": "3fa47ae147ae147b",
   "frameDuration": 0.04,
   "group": "threshold-early",
   "now": 0.98,
   "nowBits": "3fef5c28f5c28f5c",
   "offsetMs": 0,
   "pts": 1.0,
   "ptsBits": "3ff0000000000000"
  },
  {
   "expect": {
    "decision": "wait",
    "waitBits": "3f95810624dd2f20",
    "waitSeconds": 0.02100000000000002
   },
   "fdBits": "3fa47ae147ae147b",
   "frameDuration": 0.04,
   "group": "threshold-early",
   "now": 0.979,
   "nowBits": "3fef53f7ced91687",
   "offsetMs": 1,
   "pts": 1.0,
   "ptsBits": "3ff0000000000000"
  },
  {
   "expect": {
    "decision": "show"
   },
   "fdBits": "3fa5555555555555",
   "frameDuration": 0.041666666666666664,
   "group": "threshold-late",
   "now": 1.0198333333333334,
   "nowBits": "3ff0513cc1e098eb",
   "offsetMs": -1,
   "pts": 1.0,
   "ptsBits": "3ff0000000000000"
  },
  {
   "expect": {
    "decision": "show"
   },
   "fdBits": "3fa5555555555555",
   "frameDuration": 0.041666666666666664,
   "group": "threshold-late",
   "now": 1.0208333333333333,
   "nowBits": "3ff0555555555555",
   "offsetMs": 0,
   "pts": 1.0,
   "ptsBits": "3ff0000000000000"
  },
  {
   "expect": {
    "decision": "drop"
   },
   "fdBits": "3fa5555555555555",
   "frameDuration": 0.041666666666666664,
   "group": "threshold-late",
   "now": 1.0218333333333334,
   "nowBits": "3ff0596de8ca11c0",
   "offsetMs": 1,
   "pts": 1.0,
   "ptsBits": "3ff0000000000000"
  },
  {
   "expect": {
    "decision": "show"
   },
   "fdBits": "3fa5555555555555",
   "frameDuration": 0.041666666666666664,
   "group": "threshold-early",
   "now": 0.9801666666666666,
   "nowBits": "3fef5d867c3ece2a",
   "offsetMs": -1,
   "pts": 1.0,
   "ptsBits": "3ff0000000000000"
  },
  {
   "expect": {
    "decision": "wait",
    "waitBits": "3f95555555555560",
    "waitSeconds": 0.02083333333333337
   },
   "fdBits": "3fa5555555555555",
   "frameDuration": 0.041666666666666664,
   "group": "threshold-early",
   "now": 0.9791666666666666,
   "nowBits": "3fef555555555555",
   "offsetMs": 0,
   "pts": 1.0,
   "ptsBits": "3ff0000000000000"
  },
  {
   "expect": {
    "decision": "wait",
    "waitBits": "3f965b7a32847000",
    "waitSeconds": 0.02183333333333337
   },
   "fdBits": "3fa5555555555555",
   "frameDuration": 0.041666666666666664,
   "group": "threshold-early",
   "now": 0.9781666666666666,
   "nowBits": "3fef4d242e6bdc80",
   "offsetMs": 1,
   "pts": 1.0,
   "ptsBits": "3ff0000000000000"
  },
  {
   "expect": {
    "decision": "show"
   },
   "fdBits": "3fa1111111111111",
   "frameDuration": 0.03333333333333333,
   "group": "threshold-late",
   "now": 1.0156666666666667,
   "nowBits": "3ff0402bb0cf87da",
   "offsetMs": -1,
   "pts": 1.0,
   "ptsBits": "3ff0000000000000"
  },
  {
   "expect": {
    "decision": "show"
   },
   "fdBits": "3fa1111111111111",
   "frameDuration": 0.03333333333333333,
   "group": "threshold-late",
   "now": 1.0166666666666666,
   "nowBits": "3ff0444444444444",
   "offsetMs": 0,
   "pts": 1.0,
   "ptsBits": "3ff0000000000000"
  },
  {
   "expect": {
    "decision": "drop"
   },
   "fdBits": "3fa1111111111111",
   "frameDuration": 0.03333333333333333,
   "group": "threshold-late",
   "now": 1.0176666666666667,
   "nowBits": "3ff0485cd7b900af",
   "offsetMs": 1,
   "pts": 1.0,
   "ptsBits": "3ff0000000000000"
  },
  {
   "expect": {
    "decision": "show"
   },
   "fdBits": "3fa1111111111111",
   "frameDuration": 0.03333333333333333,
   "group": "threshold-early",
   "now": 0.9843333333333333,
   "nowBits": "3fef7fa89e60f04c",
   "offsetMs": -1,
   "pts": 1.0,
   "ptsBits": "3ff0000000000000"
  },
  {
   "expect": {
    "decision": "wait",
    "waitBits": "3f91111111111120",
    "waitSeconds": 0.01666666666666672
   },
   "fdBits": "3fa1111111111111",
   "frameDuration": 0.03333333333333333,
   "group": "threshold-early",
   "now": 0.9833333333333333,
   "nowBits": "3fef777777777777",
   "offsetMs": 0,
   "pts": 1.0,
   "ptsBits": "3ff0000000000000"
  },
  {
   "expect": {
    "decision": "wait",
    "waitBits": "3f921735ee402bc0",
    "waitSeconds": 0.01766666666666672
   },
   "fdBits": "3fa1111111111111",
   "frameDuration": 0.03333333333333333,
   "group": "threshold-early",
   "now": 0.9823333333333333,
   "nowBits": "3fef6f46508dfea2",
   "offsetMs": 1,
   "pts": 1.0,
   "ptsBits": "3ff0000000000000"
  },
  {
   "expect": {
    "decision": "show"
   },
   "fdBits": "3f91111111111111",
   "frameDuration": 0.016666666666666666,
   "group": "threshold-late",
   "now": 1.0073333333333334,
   "nowBits": "3ff01e098ead65b8",
   "offsetMs": -1,
   "pts": 1.0,
   "ptsBits": "3ff0000000000000"
  },
  {
   "expect": {
    "decision": "show"
   },
   "fdBits": "3f91111111111111",
   "frameDuration": 0.016666666666666666,
   "group": "threshold-late",
   "now": 1.0083333333333333,
   "nowBits": "3ff0222222222222",
   "offsetMs": 0,
   "pts": 1.0,
   "ptsBits": "3ff0000000000000"
  },
  {
   "expect": {
    "decision": "drop"
   },
   "fdBits": "3f91111111111111",
   "frameDuration": 0.016666666666666666,
   "group": "threshold-late",
   "now": 1.0093333333333334,
   "nowBits": "3ff0263ab596de8d",
   "offsetMs": 1,
   "pts": 1.0,
   "ptsBits": "3ff0000000000000"
  },
  {
   "expect": {
    "decision": "show"
   },
   "fdBits": "3f91111111111111",
   "frameDuration": 0.016666666666666666,
   "group": "threshold-early",
   "now": 0.9926666666666667,
   "nowBits": "3fefc3ece2a53491",
   "offsetMs": -1,
   "pts": 1.0,
   "ptsBits": "3ff0000000000000"
  },
  {
   "expect": {
    "decision": "show"
   },
   "fdBits": "3f91111111111111",
   "frameDuration": 0.016666666666666666,
   "group": "threshold-early",
   "now": 0.9916666666666667,
   "nowBits": "3fefbbbbbbbbbbbc",
   "offsetMs": 0,
   "pts": 1.0,
   "ptsBits": "3ff0000000000000"
  },
  {
   "expect": {
    "decision": "wait",
    "waitBits": "3f831d5acb6f4640",
    "waitSeconds": 0.009333333333333305
   },
   "fdBits": "3f91111111111111",
   "frameDuration": 0.016666666666666666,
   "group": "threshold-early",
   "now": 0.9906666666666667,
   "nowBits": "3fefb38a94d242e7",
   "offsetMs": 1,
   "pts": 1.0,
   "ptsBits": "3ff0000000000000"
  }
 ],
 "toleranceConstant": "AVSYNC_TOLERANCE_MS",
 "toleranceMs": 1
}

```

```text id=rf0
[product source removed 2026-12-25: 197 lines of product code; BLOCK 2536(a)]
```

```text id=rfR
import Foundation

// Runner for the vendored AVSyncGoldenChecker (arch-196x item 4 repair):
// replays the pinned goldens, then proves the +/-1ms negative control bites.
let goldensPath = "kits/avsync-goldens/goldens.json"
let base = runAVSyncGoldens(path: goldensPath, flipMs: 0)
print("avsync-golden-tests: \(base.pass) PASS, \(base.fail) FAIL")
let flipped = runAVSyncGoldens(path: goldensPath, flipMs: 1)
if flipped.fail == 0 {
    print("NEGATIVE-CONTROL-ERROR: +1ms flip did not fail any boundary row")
    exit(1)
}
print("negative-control +1ms flip caught \(flipped.fail) row(s) as required")
exit(base.fail == 0 ? 0 : 1)

```

```text id=actual_run_log
warning: 'tree': found 4 file(s) which are unhandled; explicitly declare them as resources or exclude from the target
    /tmp/packet-proof-hawy90gs/tree/Sources/subtitle-tests/SubtitlePlanTests.swift
    /tmp/packet-proof-hawy90gs/tree/Sources/subtitle-tests/SubtitleControllerTests.swift
    /tmp/packet-proof-hawy90gs/tree/Sources/subtitle-tests/ASSTests.swift
    /tmp/packet-proof-hawy90gs/tree/Sources/subtitle-tests/SRTTests.swift
warning: 'tree': found 4 file(s) which are unhandled; explicitly declare them as resources or exclude from the target
    /tmp/packet-proof-hawy90gs/tree/Sources/subtitle-tests/SubtitlePlanTests.swift
    /tmp/packet-proof-hawy90gs/tree/Sources/subtitle-tests/SubtitleControllerTests.swift
    /tmp/packet-proof-hawy90gs/tree/Sources/subtitle-tests/ASSTests.swift
    /tmp/packet-proof-hawy90gs/tree/Sources/subtitle-tests/SubtitleTrackTests.swift
warning: 'tree': found 4 file(s) which are unhandled; explicitly declare them as resources or exclude from the target
    /tmp/packet-proof-hawy90gs/tree/Sources/subtitle-tests/SRTTests.swift
    /tmp/packet-proof-hawy90gs/tree/Sources/subtitle-tests/SubtitleControllerTests.swift
    /tmp/packet-proof-hawy90gs/tree/Sources/subtitle-tests/ASSTests.swift
    /tmp/packet-proof-hawy90gs/tree/Sources/subtitle-tests/SubtitleTrackTests.swift
warning: 'tree': found 4 file(s) which are unhandled; explicitly declare them as resources or exclude from the target
    /tmp/packet-proof-hawy90gs/tree/Sources/subtitle-tests/SubtitlePlanTests.swift
    /tmp/packet-proof-hawy90gs/tree/Sources/subtitle-tests/SRTTests.swift
    /tmp/packet-proof-hawy90gs/tree/Sources/subtitle-tests/ASSTests.swift
    /tmp/packet-proof-hawy90gs/tree/Sources/subtitle-tests/SubtitleTrackTests.swift
warning: 'tree': found 4 file(s) which are unhandled; explicitly declare them as resources or exclude from the target
    /tmp/packet-proof-hawy90gs/tree/Sources/subtitle-tests/SubtitlePlanTests.swift
    /tmp/packet-proof-hawy90gs/tree/Sources/subtitle-tests/SubtitleControllerTests.swift
    /tmp/packet-proof-hawy90gs/tree/Sources/subtitle-tests/SRTTests.swift
    /tmp/packet-proof-hawy90gs/tree/Sources/subtitle-tests/SubtitleTrackTests.swift
Building for debugging...
[0/12] Write sources
[4/12] Compiling GorAVCAtomics gorav_atomics.c
[5/12] Write swift-version--9C6B84B6E025C5B.txt
[7/15] Emitting module GorAVCore
[8/15] Compiling GorAVCore AdmissionTable.swift
[9/15] Compiling GorAVCore Boundary.swift
[10/16] Compiling GorAVCore OpenURLRouter.swift
[11/17] Wrapping AST for GorAVCore for debugging
[13/21] Emitting module GorAVNativeProbeKit
[14/23] Compiling GorAVNativeProbeKit NativeProbe.swift
[15/23] Compiling GorAVNativeProbeKit PacketFeedMachine.swift
[16/23] Compiling GorAVNativeProbeKit DemuxerPolicy.swift
[17/23] Compiling GorAVNativeProbeKit GorAVSeekContract.swift
[18/23] Compiling GorAVNativeProbeKit LeaseTable.swift
[19/24] Wrapping AST for GorAVNativeProbeKit for debugging
[21/41] Emitting module GorAVPlaybackCore
[22/57] Compiling GorAVPlaybackCore AudioTrackPlan.swift
/tmp/packet-proof-hawy90gs/tree/Sources/GorAVPlaybackCore/CoreSeekDriver.swift:80:103: warning: code after 'return' will never be executed
        catch SeekRefusal.legacyRejected(let r) { return .admissionRefused(reason: .legacyRejected) ; _ = r }
                                                                                                      ^
[23/57] Compiling GorAVPlaybackCore ColorStage.swift
/tmp/packet-proof-hawy90gs/tree/Sources/GorAVPlaybackCore/CoreSeekDriver.swift:80:103: warning: code after 'return' will never be executed
        catch SeekRefusal.legacyRejected(let r) { return .admissionRefused(reason: .legacyRejected) ; _ = r }
                                                                                                      ^
[24/57] Compiling GorAVPlaybackCore ControlBus.swift
/tmp/packet-proof-hawy90gs/tree/Sources/GorAVPlaybackCore/CoreSeekDriver.swift:80:103: warning: code after 'return' will never be executed
        catch SeekRefusal.legacyRejected(let r) { return .admissionRefused(reason: .legacyRejected) ; _ = r }
                                                                                                      ^
[25/57] Compiling GorAVPlaybackCore CoreSeekDriver.swift
/tmp/packet-proof-hawy90gs/tree/Sources/GorAVPlaybackCore/CoreSeekDriver.swift:80:103: warning: code after 'return' will never be executed
        catch SeekRefusal.legacyRejected(let r) { return .admissionRefused(reason: .legacyRejected) ; _ = r }
                                                                                                      ^
[26/57] Compiling GorAVPlaybackCore CropStage.swift
/tmp/packet-proof-hawy90gs/tree/Sources/GorAVPlaybackCore/CoreSeekDriver.swift:80:103: warning: code after 'return' will never be executed
        catch SeekRefusal.legacyRejected(let r) { return .admissionRefused(reason: .legacyRejected) ; _ = r }
                                                                                                      ^
[27/57] Compiling GorAVPlaybackCore DecodeHeartbeat.swift
/tmp/packet-proof-hawy90gs/tree/Sources/GorAVPlaybackCore/CoreSeekDriver.swift:80:103: warning: code after 'return' will never be executed
        catch SeekRefusal.legacyRejected(let r) { return .admissionRefused(reason: .legacyRejected) ; _ = r }
                                                                                                      ^
[28/57] Compiling GorAVPlaybackCore DecodedFrameLeaseBridge.swift
/tmp/packet-proof-hawy90gs/tree/Sources/GorAVPlaybackCore/CoreSeekDriver.swift:80:103: warning: code after 'return' will never be executed
        catch SeekRefusal.legacyRejected(let r) { return .admissionRefused(reason: .legacyRejected) ; _ = r }
                                                                                                      ^
[29/57] Compiling GorAVPlaybackCore DecodedFrameTap.swift
/tmp/packet-proof-hawy90gs/tree/Sources/GorAVPlaybackCore/CoreSeekDriver.swift:80:103: warning: code after 'return' will never be executed
        catch SeekRefusal.legacyRejected(let r) { return .admissionRefused(reason: .legacyRejected) ; _ = r }
                                                                                                      ^
[30/57] Compiling GorAVPlaybackCore DecoderInventory.swift
/tmp/packet-proof-hawy90gs/tree/Sources/GorAVPlaybackCore/CoreSeekDriver.swift:80:103: warning: code after 'return' will never be executed
        catch SeekRefusal.legacyRejected(let r) { return .admissionRefused(reason: .legacyRejected) ; _ = r }
                                                                                                      ^
[31/57] Compiling GorAVPlaybackCore FrameLeaseStore.swift
/tmp/packet-proof-hawy90gs/tree/Sources/GorAVPlaybackCore/CoreSeekDriver.swift:80:103: warning: code after 'return' will never be executed
        catch SeekRefusal.legacyRejected(let r) { return .admissionRefused(reason: .legacyRejected) ; _ = r }
                                                                                                      ^
[32/57] Compiling GorAVPlaybackCore FrameUniformABI.swift
/tmp/packet-proof-hawy90gs/tree/Sources/GorAVPlaybackCore/CoreSeekDriver.swift:80:103: warning: code after 'return' will never be executed
        catch SeekRefusal.legacyRejected(let r) { return .admissionRefused(reason: .legacyRejected) ; _ = r }
                                                                                                      ^
[33/57] Compiling GorAVPlaybackCore HostTransform.swift
/tmp/packet-proof-hawy90gs/tree/Sources/GorAVPlaybackCore/CoreSeekDriver.swift:80:103: warning: code after 'return' will never be executed
        catch SeekRefusal.legacyRejected(let r) { return .admissionRefused(reason: .legacyRejected) ; _ = r }
                                                                                                      ^
[34/57] Compiling GorAVPlaybackCore Lane0Contract.swift
/tmp/packet-proof-hawy90gs/tree/Sources/GorAVPlaybackCore/CoreSeekDriver.swift:80:103: warning: code after 'return' will never be executed
        catch SeekRefusal.legacyRejected(let r) { return .admissionRefused(reason: .legacyRejected) ; _ = r }
                                                                                                      ^
[35/57] Compiling GorAVPlaybackCore LifetimeRegistry.swift
/tmp/packet-proof-hawy90gs/tree/Sources/GorAVPlaybackCore/CoreSeekDriver.swift:80:103: warning: code after 'return' will never be executed
        catch SeekRefusal.legacyRejected(let r) { return .admissionRefused(reason: .legacyRejected) ; _ = r }
                                                                                                      ^
[36/57] Compiling GorAVPlaybackCore ObservationSurface.swift
/tmp/packet-proof-hawy90gs/tree/Sources/GorAVPlaybackCore/CoreSeekDriver.swift:80:103: warning: code after 'return' will never be executed
        catch SeekRefusal.legacyRejected(let r) { return .admissionRefused(reason: .legacyRejected) ; _ = r }
                                                                                                      ^
[37/57] Compiling GorAVPlaybackCore PlayArguments.swift
/tmp/packet-proof-hawy90gs/tree/Sources/GorAVPlaybackCore/CoreSeekDriver.swift:80:103: warning: code after 'return' will never be executed
        catch SeekRefusal.legacyRejected(let r) { return .admissionRefused(reason: .legacyRejected) ; _ = r }
                                                                                                      ^
[38/57] Compiling GorAVPlaybackCore PlaybackCore.swift
[39/57] Compiling GorAVPlaybackCore PlayerControlPlane.swift
[40/57] Compiling GorAVPlaybackCore PlayheadObservers.swift
[41/57] Compiling GorAVPlaybackCore PlayheadPosition.swift
[42/57] Compiling GorAVPlaybackCore PreparedAdoption.swift
[43/57] Compiling GorAVPlaybackCore PreparedShotSession.swift
[44/57] Compiling GorAVPlaybackCore PreparedVideoFrameSource.swift
[45/57] Compiling GorAVPlaybackCore ReadinessAnchorSession.swift
[46/57] Compiling GorAVPlaybackCore RenderGraph.swift
[47/57] Compiling GorAVPlaybackCore SPSC.swift
[48/57] Compiling GorAVPlaybackCore ShellSeekBridge.swift
[49/57] Compiling GorAVPlaybackCore StageGeometry.swift
[50/57] Compiling GorAVPlaybackCore TapCropDetector.swift
[51/57] Compiling GorAVPlaybackCore TimingLedger.swift
[52/57] Compiling GorAVPlaybackCore UniformPacking.swift
[53/57] Compiling GorAVPlaybackCore WindowModePlan.swift
[54/58] Wrapping AST for GorAVPlaybackCore for debugging
[56/60] Compiling avsync_golden_tests AVSyncGoldenChecker.swift
[57/60] Emitting module avsync_golden_tests
[58/61] Compiling avsync_golden_tests main.swift
[59/62] Wrapping AST for avsync-golden-tests for debugging
[60/62] Write Objects.LinkFileList
[61/62] Linking avsync-golden-tests
Build complete! (6.19s)
avsync-golden-tests: 50 PASS, 0 FAIL
FAIL threshold[4] threshold-early 0ms: pts=1.0 now=0.981 fd=0.04 want=wait(0.020000000000000018) got=show
FAIL threshold[5] threshold-early 1ms: pts=1.0 now=0.98 fd=0.04 want=wait(0.02100000000000002) got=wait(0.020000000000000018)
FAIL threshold[7] threshold-late 0ms: pts=1.0 now=1.0218333333333331 fd=0.041666666666666664 want=show got=drop
FAIL threshold[10] threshold-early 0ms: pts=1.0 now=0.9801666666666666 fd=0.041666666666666664 want=wait(0.02083333333333337) got=show
FAIL threshold[11] threshold-early 1ms: pts=1.0 now=0.9791666666666666 fd=0.041666666666666664 want=wait(0.02183333333333337) got=wait(0.02083333333333337)
FAIL threshold[13] threshold-late 0ms: pts=1.0 now=1.0176666666666665 fd=0.03333333333333333 want=show got=drop
FAIL threshold[16] threshold-early 0ms: pts=1.0 now=0.9843333333333333 fd=0.03333333333333333 want=wait(0.01666666666666672) got=show
FAIL threshold[17] threshold-early 1ms: pts=1.0 now=0.9833333333333333 fd=0.03333333333333333 want=wait(0.01766666666666672) got=wait(0.01666666666666672)
FAIL threshold[19] threshold-late 0ms: pts=1.0 now=1.0093333333333332 fd=0.016666666666666666 want=show got=drop
FAIL threshold[23] threshold-early 1ms: pts=1.0 now=0.9916666666666667 fd=0.016666666666666666 want=wait(0.009333333333333305) got=show
FAIL late-edge+early-edge[2] late edge -1ms: pts=1.0 now=1.02 fd=0.04 want=show got=drop
FAIL late-edge+early-edge[10] early edge +0ms: pts=1.0 now=0.981 fd=0.04 want=wait(0.020000000000000018) got=show
FAIL late-edge+early-edge[11] early edge +1ms: pts=1.0 now=0.98 fd=0.04 want=wait(0.02100000000000002) got=wait(0.020000000000000018)
FAIL late-edge+early-edge[12] early edge +2ms: pts=1.0 now=0.979 fd=0.04 want=wait(0.02200000000000002) got=wait(0.02100000000000002)
FAIL late-edge+early-edge[13] early edge +3ms: pts=1.0 now=0.978 fd=0.04 want=wait(0.02300000000000002) got=wait(0.02200000000000002)
FAIL drop-burst-recovery[8] lag 20ms: pts=4.32 now=4.341 fd=0.04 want=show got=drop
negative-control +1ms flip caught 16 row(s) as required
```
