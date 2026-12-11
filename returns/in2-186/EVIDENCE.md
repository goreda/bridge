# in2-186 - the lab fills this in; the desk does not write the run

command: swift run subtitle-ass-tests and swift run subtitle-track-tests
target: Sources/GorAVSubtitles/SubtitleTrack.swift + Sources/GorAVSubtitles/ASSParser.swift

# The lab adds, one key per line, in this order, above this comment:
#   toolchain: <name and dotted version, e.g. 6.0.3>
#   result: ALL_CHECKS_PASS n=<int>
#   file: <sha256> <file in this directory> -> <product path> [base=<sha256>]
# then runs: python3 tools/check-return-evidence.py returns/in2-186
# A return with no run of its own is not a return: NOT_RUN is not evidence.
