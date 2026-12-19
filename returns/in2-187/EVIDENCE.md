# in2-187 - the lab fills this in; the desk does not write the run

command: the schedule test target (paste its command)
target: Sources/GorAVSubtitles/SubtitleSchedule.swift

toolchain: none at the desk - this environment has no Swift toolchain (`which swift swiftc` returns nothing, measured 2026-12-17 17:44 +03)
result: NOT_RUN
file: none installed - the desk cut no patched file for this card
author: the desk, not the lane - this is a status line, not a return
static: SubtitleSchedule.swift 5,786 B, 135 lines; `activeCue(at:)` at :128-134 is one full pass over `cues` per call and holds no index (tip bytes, gorav 935c5c1a)
ruling: no return - the card leaves the desk only on a seat's own run

# The lab adds, one key per line, in this order, above this comment:
#   toolchain: <name and dotted version, e.g. 6.0.3>
#   result: ALL_CHECKS_PASS n=<int>
#   file: <sha256> <file in this directory> -> <product path> [base=<sha256>]
# then runs: python3 tools/check-return-evidence.py returns/in2-187
# A return with no run of its own is not a return: NOT_RUN is not evidence.
