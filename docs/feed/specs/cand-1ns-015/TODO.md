# cand-1ns-015

Gap: Sources/GorAVSubtitles/SRTParser.swift:90

a missing value becomes a plausible default: let endToken = parts[1].split(separator: " ", maxSplits: 1, omittingEmptySubsequences: false).first.map(String.init) ??  [in start]

Module: GorAVSubtitles. Base snapshot:gorav-4b651d8d-modules@4b651d8d, sha256 56613088d5f8eebe1c64e4954c38c2300845627495dd60d16700c9434ea9f179.

Two edits and this is a card:

1. Edit `patched/Sources/GorAVSubtitles/SRTParser.swift` in place. The cut refuses a file identical to the base.
2. Write `tests/ACCEPTANCE-tests.swift`: top-level code in one file, one
   PASS/FAIL line per check, `ALL_CHECKS_PASS n=<count>` at the end, and
   exit 1 with `NO_CHECKS_MEASURED` when nothing ran. The test imports the
   module by name (GorAVSubtitles).

Then run `python3 docs/feed/feed.py cut`.
