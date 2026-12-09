# REPORT in2-80 (fix card for in2-76 F4, F5, F7)
Bridge last read: 2026-12-08 23:47 UTC, tip 13f7c65f (round 64). Nothing applied to any repo.
Base: stage-3 SubtitlePlan.swift and SubtitleController.swift (cmp-equal to the in2-72 src).

## Changes (FIXES.diff, 51 lines; whole files in after/)
- (a) F4 SubtitlePlan.swift: the generation guard in SubtitlePlanProducer.updateTrack now runs before the track assignment. A throw leaves the held track unchanged.
- (b) F5 SubtitlePlan.swift: private usablePlayResX/Y (value > 0, else nil) feed effectivePlayResX/Y and usedDefaultPlayRes. 0 or negative counts as unset. Per axis: 1920x0 gives X 1920, Y 288.
- (c) F7 SubtitleController.swift: `@discardableResult setDelay(...) -> Bool`, false for non-finite, delay unchanged.

## EXECUTED (Linux, Swift 6.0.3, modes 6 and 5)
- patch forward and reverse + cmp, per file: OK.
- tests80.swift, after: 19 PASS, 0 FAIL in Swift 6 and 5 (outputs byte-identical across modes).
- tests80.swift, before: 10 PASS, 5 FAIL (a2, a5, b1, b2, b3), same in both modes. c1-c4 are compiled out (-DSETDELAY_BOOL only for after) because the old Void setDelay cannot compile them; that is the API change, not a pass.
- Correction to my expectation: a3 and b6 PASS on before too (lastGeneration and raw properties were already fine). They are regression guards.
- contentID table (6 CID rows): identical before and after, both modes. Existing contentID values: no change for a to c.
- probes76 rerun (89 lines): only P06 (held cue index 1 -> stays 1, was 9) and P35 (eff 0x-5 used=false -> 384x288 used=true) change. Swift 6 and 5 identical.
- Callers of the old Void setDelay in the module: none (grep). Source-compatible since the result is discardable.

## Judgment calls
- Raw playResX/Y and contentID stay raw, so PlayRes 0 and nil remain distinct identities (test b8). Merging them is a goreda decision, default unchanged.
- Guard placement in (a) is the minimal reorder; no new error case.

## NOT_RUN
- Darwin/Xcode build, the app call sites outside the module, any renderer behavior with the defaulted PlayRes.

Files: after/, before/, FIXES.diff, tests80.swift, out/*, SHA256SUMS.
