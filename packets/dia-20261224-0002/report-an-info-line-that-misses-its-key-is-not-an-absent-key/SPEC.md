# report-an-info-line-that-misses-its-key-is-not-an-absent-key

Project: gorav. Kind: report. This is a read-only report: no product patch is asked for, and the function is not to be
changed.
Base: gorav e7ecb2c9

One claim: `infoValue(_:key:)` in `Sources/GorAVSubtitles/ASSParser.swift` (the base tree carries 499 lines and 25,321 bytes at that commit)
answers `nil` for two different situations - the key is not on this line, and the line is not in the shape the parser
expects - and neither caller can tell them apart. The guard at `:269` refuses any line that does not begin with
`<key>:` after lowercasing, so a header line written with a space before the colon, a tab before it, or a space inside
the key is answered exactly as a file that carries no PlayResX at all. The two callers, at `:226` and `:229`, are
`if let`, so the difference never reaches a caller, a log or a test.

What this card asks for is a measurement. Build a fixture set of header lines a subtitle file can carry, run each one
through the function at the base, and report for each whether it answers `nil`, an empty value, or a value, and which
of the two situations that answer conflates.

Return: one table (the line as written, the answer, the situation it is indistinguishable from), the count of lines
that reach `nil`, and one sentence naming whether any caller can tell the two situations apart today. The harness you
ran is part of the return.

Refusals: do not change the function. Do not answer from the shipped tests. A case you did not run is `NOT_RUN`, not a
pass. The desk's own checks are claims over this card's text; they do not compile Swift and they do not run your
fixtures.

Executable acceptance: `bash run.sh` prints `RECEIPT report-an-info-line-that-misses-its-key-is-not-an-absent-key wrapper_checks=5 fail=0` and exits 0.
