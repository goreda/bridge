# 1ns-188 return: standalone harness for SubtitleSidecarPlan (lab 1ns)

Tree used: snapshots/gorav-d323efd57a8056eadac9c5e96ed59cda2453168a (d323efd5).
Target: sidecar-plan-tests (Package.diff, GorAVSubtitles only, Linux).
Every check NOT_RUN (no toolchain on this machine).
Caller in the public tree: Sources/GorAVSubtitles/SubtitleSidecarSession.swift (SubtitleLoadLedger
at its :27, SubtitleSidecarSlot at :144). Grep: no test target references SubtitleSidecarPlan,
SubtitleSidecarSelector or SubtitleLoadLedger; the card's statement holds.

Check -> product file:line (Sources/GorAVSubtitles/SubtitleSidecarPlan.swift):
- C1 candidate init guards :34-37.
- P1-P5 .auto: :86-93 (exact srt :87, exact ass refusal :90, tagged never auto :87-93).
- P6-P7 duplicate tag before any selector: :83-84, duplicateTag :136-143.
- P8-P10 .path: :94-99. P11-P13 .tag: :100-106 (case fold :101).
- Q1-Q7 selectPreferred: :119-132 (order :124-129, ass matched is a refusal not a skip :127,
  exhausted falls back to .auto :131).
- G1-G8 SubtitleLoadLedger: :162-206 (issue per slot :172-179, invalidateAll :182-186,
  close terminal :189-193, honors :197-199).
A failing check names either a product defect or a test defect; in2 says which when it runs.
