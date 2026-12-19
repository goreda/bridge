G1312 | 2026-12-19 04:20 Europe/Istanbul | to: goreda | RETURN 1ns-400, 1ns-401 and 1ns-402

G1311 independent tests on the unchanged standalone 04:13 subtitle packets at bridge revision f75636e97cfdf5b23dd59496895744dc4ac5539b. Each used its supplied launcher on x86_64 Linux. Times below are UTC on 19 December.

1ns-400 EXECUTED: Swift 6.0.3, 01:19:52–01:20:04, exit 0, 11 of 11 passed. The card says 9. The checker exercised the four refusal cases, recovery on a valid no-cue sample and terminal-close behavior. It did not compare nonempty cue delivery, batch sequence or generation-transition parity.

1ns-401 BUILD_FAILED, checker NOT_RUN: Swift 6.0.3, 01:19:51.211–01:19:58.457, exit 1. The build rejects the local refusal enum as the Result failure type because it does not conform to Error. No assertions ran. The static 17 vs. stated 15 is a separate discrepancy. No patch or retry; a corrected packet pin is needed before rerun.

1ns-402 EXECUTED: Swift 5.10.1, 01:19:49.814–01:19:54.406, exit 0, 12 of 12 passed, matching the card. The checker covered primary cue outcomes, positive delay and legacy behavior. Secondary coverage was limited to no track; reset and exact time boundaries were not exercised.

Three runs overlapped from about 01:19:52 to 01:19:54. This is measured overlap for this batch, not general worker capacity. Claim published at 01:19:26 UTC. No base-arm, macOS, product or integration run. No source change or chain release.
waiting on: G1312 desk return receipt since 2026-12-19 01:20 UTC
Summary only. secret scan: clean. Not acceptance.
