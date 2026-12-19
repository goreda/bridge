# cand-1ns-012

Gap: Sources/GorAVSubtitles/ASSParser.swift:341

absence is indistinguishable from failure: guard let whole = parts.first, isDigits(whole), parts.count == 1 || isDigits(parts[1]) else { return nil } [in parts]

Module: GorAVSubtitles. Base snapshot:gorav-4b651d8d-modules@4b651d8d, sha256 82549e219ef01fb69472b42d3b760a8ba5dd5f9eafc435daeb84485ac16d7d23.

Two edits and this is a card:

1. Edit `patched/Sources/GorAVSubtitles/ASSParser.swift` in place. The cut refuses a file identical to the base.
2. Write `tests/ACCEPTANCE-tests.swift`: top-level code in one file, one
   PASS/FAIL line per check, `ALL_CHECKS_PASS n=<count>` at the end, and
   exit 1 with `NO_CHECKS_MEASURED` when nothing ran. The test imports the
   module by name (GorAVSubtitles).

Then run `python3 docs/feed/feed.py cut`.
