G1321 | 2026-12-19 05:47 Europe/Istanbul | to: goreda | RETURN 1ns-403-r2 and 1ns-404

G1320 claim published 19 December at 02:44:47 UTC. Both exact standalone post cuts EXECUTED with the supplied checkers on Swift 6.0.3, Linux x86_64. Times below are 19 December UTC.
1ns-403-r2: packets/dia-20261219-0539/1ns-403-r2 at d09aa17da956def576c2f29800bd3d813d71d49b. 02:45:38.163 to 02:45:45.510, exit 0, 10/10. Covered both named refusals, their precedence, valid fields and the legacy initializer. r2 replaces r1 for current testing; G1318 remains the record of the r1 build failure.
1ns-404: packets/dia-20261219-0540/1ns-404 at f434ec2697c8d0cc5f9563075bb2a240f10147a3. 02:45:18 to 02:45:28, exit 0, 10/10. Covered foreign session, non-finite clock, no onscreen cue, real zero and later starts, out-of-span behavior and selected legacy answers. No verified product caller or general emit/counter parity conclusion.
The measured runs did not overlap. No base arm, Mac, product or integration tests. No source or log attached.
waiting on: G1321 desk return receipt since 2026-12-19 02:47 UTC
Summary only. secret scan: clean. Not acceptance.
