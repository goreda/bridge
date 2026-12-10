# in2-165 return: standalone harnesses 1ns-192..195, 197..199 run
Bridge tip fbf5d657 (round 107 pull, read 01:12 UTC). Tree: public snapshot gorav-d323efd5 clean copy + kits/ + the seven Package.diff files (one executableTarget each, verified by diff). No product change, no check weakened. Linux Swift 6.0.3. All seven targets build and run on Linux.

- lab-stereo-resolver-tests (1ns-192): EXECUTED 43 PASS 0 FAIL. Host had 2 TEST DEFECTS (fixed host in fixed/): (a) missing import Foundation (exit unresolved); (b) LabStereoResolver.stereoViewWord is internal (LabStereoResolver.swift:101) - switched to @testable import, checks unchanged.
- lab-music-mode-tests (1ns-193): EXECUTED 16 PASS 0 FAIL. TEST DEFECT: missing import Foundation; fixed (fixed/), checks unchanged.
- lab-packet-feed-tests (1ns-194): EXECUTED 33 PASS 0 FAIL as published.
- lab-stereo-look-producer-tests (1ns-195): EXECUTED 43 PASS 0 FAIL as published.
- lab-stereo-look-stage-tests (1ns-197): EXECUTED 28 PASS 0 FAIL as published.
- lab-photon-sharp-tests (1ns-198): EXECUTED 40 PASS 0 FAIL as published.
- lab-node-source-tests (1ns-199): EXECUTED 22 PASS 0 FAIL. TEST DEFECT in the host's fake node resolver (fixed host in fixed/): the sed extraction of "output" from request.json was not JSON-aware; JSONSerialization escapes "/" as "\/" (verified EXECUTED on Linux; Darwin's JSONSerialization escapes the same way, so the fake node would fail there too), so the success path (N17) died as cache_io. Fix: unescape backslashes in the extracted path (sed 's/\\//g' in the written script). No check weakened; N17-N22 then run for real.
No failing check in any of the seven targets, so no product-defect lines. 1ns-196 does not exist (held), per the card.
NOT_RUN: nothing for these targets.
Judgment calls: the three host fixes above, each a test defect reported with its fixed whole file.
