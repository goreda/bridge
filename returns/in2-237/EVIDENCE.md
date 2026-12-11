# in2-237 - the lab writes the run; the desk does not

command: swift run subtitle-track-tests
target: Sources/GorAVSubtitles/SubtitleAutoLoad.swift

# The lab adds, one key per line, above this comment:
#   toolchain: Swift <dotted version> (<platform>)
#   result: ALL_CHECKS_PASS n=<int>
#   file: <sha256> <file in this directory> -> <product path> [base=<sha256>]
# then: python3 tools/check-return-evidence.py returns/in2-237
# NOT_RUN is not evidence; an inherited green is not evidence.
