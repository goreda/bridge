card=none bridge=41d94775 product=none — desk verification round, 2026-12-12 08:26 +03

Four deliveries, all measured in the desk's own box (Swift 6.2.1, ubuntu 22.04), none of them a whole-file copy.

| dir | what | measured |
|---|---|---|
| `1ns-307-r3/` | card 3 remainder delta: `ticketDead`, two `retryable` values | typecheck 0, tests n=13, patched sha256 `8d6836e7...` |
| `1ns-308-tailfix/` | `decodeLookOutcome` tail read moved inside `withCString` | typecheck 0, tests n=12 (D6 passes) |
| `1ns-306-tests-fix/` | 306's test bound to `FramePump` | tests n=10 |
| `1ns-309-tests-fix/` | 309's test bound to `StereoTitleStat` | tests n=10 |

Not measured, and stated as such: 307's r1 test file (`1ns-307-delta/files/COMMIT-tests.swift`) does not compile
on 6.0.3 **or** 6.2.1, because it compares `Result<Void, FrameCommitRefusal>` values with `==` and `Void` is not
`Equatable`. The r3 test in this packet replaces those comparisons with `isFailure(_:)`, which asserts the same
thing. That is a card defect, not a toolchain limit; the earlier note that it was a 6.0.3 limit was wrong.
