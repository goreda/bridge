# 1ns-32 MACHINE-DIFF: SeekLandingStateMachine r4 (returns/in2-32) against r3 (returns/in2-18)

Lab 1ns, read-only review. Bridge repo goreda/bridge at 13c3804b5843c50f9c3ec99aaea3d5a571d055b2.
Command run (READ-ONLY, executed on Linux, text diff only):
`diff -u returns/in2-18/SeekLandingStateMachine.swift returns/in2-32/SeekLandingStateMachine.swift` (75 lines).

Inputs, sha256 recomputed on Linux (EXECUTED):
- in2-18/SeekLandingStateMachine.swift (r3, 663 lines) a34dc6ee21b28bab9b4879cb1f4fe8490763b595479dd6b17f78842c2f71ce89
- in2-32/SeekLandingStateMachine.swift (r4, 705 lines) 313aa5c0a153946ef4f16f517927d9737ba6bdf76abefc07bb9d6d5d54e4fa11 (matches in2-32/SHA256SUMS; all 6 entries of that file verified OK)

## Hunk table

Line numbers: r3 = in2-18 file, r4 = in2-32 file. "Added" ranges are the changed lines only, not the 3 context lines.

| # | Diff header | r3 lines | r4 lines | Change | Deadline compare | Event or state types | Embedded tests |
| --- | --- | --- | --- | --- | --- | --- | --- |
| 1 | @@ -31,6 +31,8 @@ | none removed | added 34-35 | Two header comment lines describing r4 | no (comment only) | no | no |
| 2 | @@ -148,6 +150,46 @@ | none removed | added 153-192 | New nested struct ExactTickResult (153-158), computed property gateWindowExact (162), private landingDeadline (165-173), public advanceExactTick (179-191) | yes: new strict compare `w < e` on the integer pair at 167 | no change to SeekLegEvent, SeekLegEffect or phase. Adds one new nested result type, ExactTickResult. No stored property added (gateWindowExact is computed) | no |
| 3 | @@ -279,11 +321,11 @@ | removed 282-286 | added 324-328 | .tick landing case: Double compare `elapsed > gateWindowSeconds` and failure block replaced by `guard let e = ExactElapsed(double: elapsed) else { return [] }` (327) and `return landingDeadline(e)` (328) | yes: the old Double `>` is gone | no | no |

Also outside this file: r4 adds ExactElapsed.swift (new, 38 lines) and a larger main.swift; they are not in this diff and were not diffed here.

Embedded tests: the module's test extension (`SeekLandingTests`) starts at r4 line 360 (extension) and 369 (SeekLandingTests enum). No hunk reaches it: the diff has no change at or after r4 line 332 (last hunk ends at 331). The new r4 checks live in in2-32/main.swift (e.g. 214-217 wrapper refusals, 229-234 window cases), outside this file.

Count line: 3 hunks, 3 touch r4 lines (2 added blocks plus 1 replaced block), 1 comment-only, 2 touch the deadline compare, 0 touch event or state types (hunk 2 adds one new result struct only), 0 touch embedded tests. Added 47 lines (2 + 40 + 5), removed 5.

## Flagged points

1. +inf through .tick is refused now: CONFIRMED by reading.
   - r3 (in2-18/SeekLandingStateMachine.swift:282): `elapsed > gateWindowSeconds`; +inf is greater than 10, so r3 fails the seek with "landingTimeout".
   - r4: .tick hits SeekLandingStateMachine.swift:327, `guard let e = ExactElapsed(double: elapsed) else { return [] }`. ExactElapsed.swift:27 `guard d.isFinite, d >= 0, d < 9.2e18 else { return nil }` returns nil for +inf, so .tick returns no effects and phase stays (keeps waiting).
   - Same refusal for NaN, negative, and values >= 9.2e18 (same line, ExactElapsed.swift:27). -0.0 passes (0 >= 0) and splits to (0, 0).
   - Through the new pair API: advanceExactTick (SeekLandingStateMachine.swift:179-191) returns refused: true at 184-186 (line 185) for a bad pair. Note the two paths differ: .tick has no refused flag (returns [] only), advanceExactTick does.
   - Behaviour change, not a refactor: a +inf elapsed used to fail the seek and now waits forever. Author flagged this (README judgment call 1).
   - Author's test for it: in2-32/main.swift:214-217 ("+inf" included). Label: NOT_RUN by 1ns (no Swift toolchain here); the author's TEST-LOG.txt reports ALL PASS (r4), unverified by 1ns.

2. Gate poll near line 223 still uses >=: CONFIRMED, but the line moved.
   - r3: in2-18/SeekLandingStateMachine.swift:223 `if elapsed >= gateWindowSeconds {`.
   - r4: in2-32/SeekLandingStateMachine.swift:265 (frame0Timeout at 268-269), same text, same Double compare, shifted +42 lines by hunk 2 (+40) and hunk 1 (+2). Hunk 3 is after it and adds net 0. The gate poll is not in any hunk (unchanged).
   - Effect: failure reason "frame0Timeout" at 268-269 fires at elapsed == window, while the landing deadline (167) fires only strictly past the window. The inconsistency is real (author's judgment call 2). Author's test at main.swift:235-237 only checks the phase is still .gating before any poll; it does not exercise the >= boundary. Label: read-only.
   - Also note in r4 the gate poll still compares against the raw Double gateWindowSeconds, so a NaN or negative window behaves differently there than at the landing deadline (NaN: `elapsed >= NaN` is false, waits; negative window: any elapsed >= 0 fails). Not tested by the author. Read-only inference from the lines, not run.

3. NaN or negative window waits at the landing deadline: CONFIRMED by reading.
   - r4: gateWindowExact (SeekLandingStateMachine.swift:162) is `ExactElapsed(double: gateWindowSeconds)`, which is nil for NaN, negative, infinite, or >= 9.2e18 (ExactElapsed.swift:27). landingDeadline (165-173) at line 167: `if let w = gateWindowExact { past = w < e } else { past = false }`, so an unusable window never fails the seek.
   - r3 for comparison: NaN window waited (`elapsed > NaN` false, line 282); negative window failed (any elapsed 0 or more is greater than a negative window). So r4 changes the negative-window case only (fail to wait), matching README judgment call 3.
   - Side effect worth knowing: a +inf window is also "unusable" in r4 (nil) and waits. In r3 a +inf window also never failed, so no change there.
   - Author's tests: in2-32/main.swift:232 (NaN window), 233 (-1 window). Label: NOT_RUN by 1ns; author log says PASS.

## What is not done or not measured
- Nothing was compiled or run: no Swift toolchain here. The 164 PASS count in in2-32/README.md and TEST-LOG.txt is the author's claim, not verified by 1ns.
- Darwin/Xcode build, app wiring, and a real clock source: not run.
- ExactElapsed.swift, SeekTagAdapter.swift and main.swift were not diffed (outside the row). SeekTagAdapter.swift has the same size (8623 bytes) in r3 and r4 but its content was not compared.
- The truncating Double split (author's judgment call 4) was not re-swept.
- No security findings or deletion proposals (not asked).
