# in2-32 SeekLandingStateMachine r4 (exact-time landing deadline)
Whole files. Built and run on Linux with swiftc 6.0.3: `swiftc -o t ExactElapsed.swift SeekLandingStateMachine.swift SeekTagAdapter.swift main.swift`.
Result: 164 PASS, 0 FAIL (123 earlier PASS lines unchanged, incl. the machine's own 97, plus 41 new). LAB-BOARD last read 14:00 UTC, tip 353ccbba.

## Change
- New ExactElapsed.swift: (seconds: Int64, attoseconds: Int64) pair, refuses negative, attoseconds outside 0..<1e18, and for Double input negative/non-finite/>=9.2e18. Strict compare is integer only.
- Machine: landing deadline (rearmedLanding, awaitingAudioLanding) compares the pair. `.tick(elapsedSeconds:)` is a wrapper that splits the Double exactly (10.0 -> (10,0); next Double above 10.0 -> (10,1776) so it fails, same as old `>`).
- New public `advanceExactTick(seconds:attoseconds:taggedGeneration:)` -> ExactTickResult(effects, refused). Same tag rule as advance; no effect in other phases. No new stored property, no new event case, event/state types unchanged.
- Fixtures: 10 s+1 as fails, 10 s+0 waits, 9 s+.999..9 waits, 10 s+1 ns fails, both phases, Duration.components, wrapper equals old compare on 3012 values, refused inputs, tag/phase drops, custom window 2.5, bad window.

## Judgment calls (flagged, not decided for the owner)
1. Behaviour change: +inf elapsed via .tick used to fail the seek; now refused (keeps waiting), like NaN/negative. Revert = one line if goreda wants it.
2. Gate poll at line ~223 still uses >= (r3 behaviour), left alone as scoped. Deadline is strict, gate is not: inconsistency exists.
3. Unusable injected window (NaN/negative): waits, never fails on a guess (old code with NaN window also never failed; negative window used to fail).
4. Double fraction split truncates to attoseconds. Sweep of 3012 values showed no mismatch with the old compare.

## EXECUTED vs NOT_RUN
EXECUTED: Linux swiftc build and run, above. NOT_RUN: wiring into the app, Darwin/Xcode build, a real clock or Duration source in the app.
sha256s in SHA256SUMS.
