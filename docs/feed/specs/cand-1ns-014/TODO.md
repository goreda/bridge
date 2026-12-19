# cand-1ns-014

Gap: Sources/GorAVSubtitles/EmbeddedCueSession.swift:116

absence is indistinguishable from failure: guard let c = EmbeddedCueSession.codec(avcodecName: name) else { return nil } [in name]

Module: GorAVSubtitles. Base snapshot:gorav-4b651d8d-modules@4b651d8d, sha256 6d314aaf3daaef67aced52b4c789f143a6095e8081a60ce45f9bbc38b5b533ae.

Two edits and this is a card:

1. Edit `patched/Sources/GorAVSubtitles/EmbeddedCueSession.swift` in place. The cut refuses a file identical to the base.
2. Write `tests/ACCEPTANCE-tests.swift`: top-level code in one file, one
   PASS/FAIL line per check, `ALL_CHECKS_PASS n=<count>` at the end, and
   exit 1 with `NO_CHECKS_MEASURED` when nothing ran. The test imports the
   module by name (GorAVSubtitles).

Then run `python3 docs/feed/feed.py cut`.
