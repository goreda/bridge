# in2-259 - the lab writes the run; the desk does not

command: swift run subtitle-typography-tests (paste the target you use)
target: Sources/GorAVSubtitles/SubtitleTypography.swift

# The lab adds, one key per line, above this comment:
#   toolchain: Swift <dotted version> (<platform>)
#   result: ALL_CHECKS_PASS n=<int>
#   file: <sha256> <file in this directory> -> <product path> [base=<sha256>]
# then: python3 tools/check-return-evidence.py returns/in2-259
# NOT_RUN is not evidence; an inherited green is not evidence.
