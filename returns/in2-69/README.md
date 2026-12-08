# in2-69 return: SRTParser R7 + SubtitleSchedule R8

Input: snapshot source_commit 07091c9c (nine files hash-checked, 0 bad) plus SubtitleCueDelivery.swift and in2-65 EmbeddedCuePacket.swift.
ASSParser and R3 not touched. Bridge last read 2026-12-08 18:10 UTC, tip 14179450.

## Changed whole files
- SRTParser.swift (R7), SubtitleSchedule.swift (R8). FIXES.diff covers both (+70/-4).

## R7: number line + timing line inside cue text
Decision: REFUSE, not "next block". The parser's contract is strict typed refusal with no guessing; treating the line as a header would guess.
New error: `SRTParser.ParseError.missingBlockSeparator(line:)` (line = the number line, 1-based). The check is on every text line (also the first): digits-only line, a next line exists, and the next line parses as a timing line.
Before/after (executed, r7-before-after-*.txt):
- S20 shape (text, `2`, timing, text; no blank line): old parsed ONE cue with lines [hello][2][00:00:03,000 --> ...][world]; new refuses missingBlockSeparator(line: 4).
- digits-only text line followed by plain text (`101` / `is open`), or `1999` then blank: unchanged, parsed as text.
- normal file: unchanged.
Tests: SRTR7Tests.swift (S20 shape, CRLF, CR-only, normal file, digits line not followed by timing, timing-looking line in text, coordinate tail, leading zeros, decoder). 24 PASS, 0 FAIL, Swift 6 and Swift 5, logs byte-identical (log-srtr7-swift6/5.txt).
Unfixed product (old-product-srtr7.txt): 16 PASS, 8 FAIL (a1, a1b, a1c, a1d, a4e, a5, a5b, a7c). The old enum has no missingBlockSeparator, so that file runs a variant whose isSep() is forced false: the 7 refusal checks fail by construction, a7c fails on behaviour. Treat as "old product does not refuse", not 8 independent findings.
Snapshot SRTTests on old and new product: ALL_CHECKS_PASS both (snapshot-SRTTests-*-product.txt).

## R8: SubtitleSchedule build
Old (SubtitleSchedule.swift:29): for every cue i, compares it against every earlier cue j (`for j in 0..<i where ...`), O(n^2) always.
New: private `OverlapIndex`, a max-end segment tree over cues sorted by start. For cue i: the cues with start < end_i form a prefix of the sorted order; inside it the tree finds positions with end > start_i; keep j < i, sort ascending. O((1+k) log n) per cue, k = overlaps reported. The outOfOrder logic and per-cue issue order are unchanged. If any start/end is NaN or infinite the old loop runs instead, so output is identical by construction.
Differential: 2530 generated lists (11 kinds x 230 seeds: back-to-back, random overlaps, shuffled, equal starts, duplicates, nested, zero-length built directly, negative, integer grid with ties/touching, NaN, infinity; sizes 0-39 and some 200-499), SplitMix64 generator shared in generator-shared.swift.txt. the old-product and new-product outputs are byte-equal (cmp identical, 46,556,949 bytes, 2530 lines each, sha256 e9b69de5... for both, see cmp-evidence.txt; they also print activeCue(at: 5/10)). To keep the archive small only the old-product output is included, as schedule-differential-old-product.txt.gz (it equals the new one byte for byte); regenerate either with schedule-differential-main.swift. SubtitleScheduleTests.swift: 24 PASS, Swift 6 and 5 (logs identical), and the same file passes 24/24 on the OLD product too (reference algorithm = old loop copied).
Hand-checked cases s1-s12 included.

## Timing (Linux x86_64, Intel Xeon Platinum 8375C 2.90GHz, 1 CPU, swiftc 6.0.3; -swift-version 6 -wmo, optimised adds -O)
Seconds, SubtitleSchedule(cues:) on generated back-to-back cues (label "non-overlapping" in the in2-66 probe is loose: fp drift gives a few overlaps, issues counts shown in the logs, identical old/new):
| cues | old unopt | new unopt (4 runs) | old -O (4 runs) | new -O (4 runs) |
|---|---|---|---|---|
| 2000 | 0.20 | 0.01 | 0.00 | 0.00 |
| 4000 | 0.79 | 0.02 | 0.01 | 0.00 |
| 8000 | 3.15 | 0.04 | 0.03 | 0.00 |
| 16000 | 12.97 | 0.08-0.09 | 0.12 | 0.00 |
| 25926 | 33.95 | 0.14-0.16 | 0.33 | 0.01 |
| hostile 1 MB file (25,926 cues, parse unchanged, 0.31-0.71 s) | 33.97 | 0.13-0.14 | 0.33 | 0.01 |
Old unopt was run ONCE (about 85 s per run, one CPU); it matches the in2-66 baseline (13.0 s at 16000, 33.6 s hostile). The other columns ran 4 times; raw: timing-*.txt. Fixture hostile-1MB.srt sha256 fed5ad17...(hostile-1MB.sha256), not included in the archive (1 MB; it is the in2-66 file).

## Judgment calls for goreda
1. Refuse vs next-block, and the new enum case: the private tree may have an exhaustive switch on ParseError; the public snapshot has none. Private tree NOT_RUN.
2. Decoder consequence: an SRT packet whose text is a number line plus a valid timing line now decodes to [] (test a7c, CHANGED).
3. Real text that is a digits-only line followed by a line that merely STARTS with a valid timing (parseTiming tolerates a coordinate tail) is refused too, e.g. `9` then `00:00:30,000 --> 00:00:40,000 is not a time`. Rare; accepted as the cost of no guessing.
4. Non-finite times fall back to the quadratic loop (identical output, no speedup for those lists).
5. The R8 gain is mostly an unoptimised-build effect: -O was already 0.33 s for 1 MB.

## EXECUTED vs NOT_RUN
EXECUTED: all logs above on Linux, Swift 6.0.3 (language mode 6 and 5).
NOT_RUN: macOS, Package build, the real gorav tree 58d81302, SubtitleControllerTests (needs SubtitleAutoLoad.swift, not among the inputs).
