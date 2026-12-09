# 1ns-124 second reader: in2-89 (VTTParser fix, three hunks)
EXECUTED: hash checks, all patch forward/reverse cmp, code read of before/ and after/, log recounts. NOT_RUN: Swift, tests, downstream consumers.

## (a) Verification
sha256sum -c: 0 non-OK. before/VTTParser.swift cmp == snapshots/LATEST/gorav/Sources/GorAVSubtitles/VTTParser.swift. h1, h2, h3 each apply alone forward (cmp == hunks/VTTParser.h{1,2,3}.swift) and reverse (cmp == before/). h1+h2+h3 in sequence cmp == after/. FIXES.diff forward cmp == after/, reverse cmp == before/.

## (b) H1 by hand (after/:172, :177)
The check is `head.hasPrefix("STYLE") && head.dropFirst(5).allSatisfy({ $0 == " " || $0 == "\t" })` (REGION: dropFirst(6)), and head is block[0], the first line of a blank-line-delimited block (:167).
- STYLEX: hasPrefix true, dropFirst(5) = "X" fails allSatisfy -> falls through to the cue path. "STYLE x": suffix " x" contains 'x' -> cue path. REGIONS: suffix "S" -> cue path. All three still fall through; on the cue path they become an identifier line (no "-->") and the block then needs a timing line. This matches the spec: 6.1 takes a style block only when the remaining characters are all ASCII whitespace (in2-88 webvtt-index.bs :2709-2712).
- A line "STYLE" inside a cue payload: never checked. Only block[0] is head-checked; payload lines only go through the textContainsArrow loop. A "STYLE" payload line stays cue text, unchanged from before.
- Edge note: a block headed exactly "STYLE" (suffix empty) passes allSatisfy on the empty suffix, so it is a style block before and after; a cue with identifier exactly "STYLE" cannot exist, unchanged and spec-consistent.

## (c) H2 by hand (after/:328-330)
Loop: `guard kv.count == 2, !kv[1].isEmpty else throw badSetting`; then `guard [six names].contains(key) else { continue }`; then `guard seen.insert(key).inserted else throw duplicateSetting`.
- Empty name (":bar"): kv = ["", "bar"], count 2, value non-empty; key "" is not in the six -> continue, the setting is ignored and the file loads.
- Colon only ("align:"): kv[1] empty -> the first guard throws badSetting; unchanged, still refused.
- Unknown name repeated ("foo:a foo:b"): each setting hits `continue` before `seen.insert`, so the seen set is never touched for unknown names; no duplicateSetting; file loads, both ignored. Verified in code that seen.insert sits strictly after the continue.

## (d) H3 by hand (after/:196-202)
With the missingText guard deleted, textLines = Array(block[(k+1)...]) can be empty; the cue is appended with `lines: textLines`, i.e. SubtitleCue lines == []. The textContainsArrow loop still runs over textLines (zero iterations on empty, no throw) and is unchanged for non-empty payloads. tooManyCues and cueInfo append run as before.

## (e) Recount of the logs (before vs all three hunks, s6; s5 identical for every file)
gen85 (64 files): exactly C24, C25, C27 (badTimingLine:4 -> LOADS), C36 (badSetting:3 -> LOADS), U01 (missingText:4 -> LOADS) change; group trailers S 44+4 -> 48 LOADS, U 4/3 -> 5/2. No other row changes.
gen88 (51 files): exactly M46 and M50 (badSetting:3 -> LOADS) change; trailers S 30+1 -> 31, N 19 -> 1 LOADS + 18 REFUSED. M43 stays refused.
probes81 (122 rows): exactly V10 (ERR badSetting -> OK n=1) and V28 (ERR missingText -> OK n=2, cue 1 lines []) change; other 120 rows identical.
tests89: before H1 2/10, H2 0/6, H3 0/6, K 18/0; after 12/0, 6/0, 6/0, 18/0; 42 PASS 0 FAIL. in2-67 issuer suite logs before == all (both modes).
contentID logs: gen85 changed rows = C24, C25, C27, C36, U01; gen88 = M46, M50. New ids d744157f97c881d9 for the five 3-cue files, 5e67f96c36455376 for U01 (n=3 includes the empty cue). Already-loading files: no cid change.

## (f) What the report does not say
1. Before the fix C24/C25/C27 fail as badTimingLine at line 4, not by any style-block check: head "STYLE " becomes the identifier and the CSS line then fails the "-->" guard. Cosmetic; the report's table already lists badTimingLine(line: 4).
2. H1 aligns STYLE/REGION with NOTE: NOTE already accepted trailing whitespace via isKeyword (:250-254, space or tab after the keyword). The report does not mention this asymmetry being closed.
3. M50 (":bar") is grammar-non-conforming (4.1: a setting name is one or more characters); H2 loads it as leniency toward 6.3's tolerance. The report flags M50 as the exception among the refused files, so this is stated, but the G vs P distinction is worth keeping.
4. Nothing contradicts the issuer. Per-hunk logs (gen85/gen88/probes81 -h1/-h2/-h3) exist; spot-checked consistent with the claimed per-hunk attribution (h1 -> C24/25/27, h2 -> C36/M46/M50, h3 -> U01).

Swift NOT_RUN throughout; verification by patch+cmp, code read, and log diff only. Second reader: 1ns-124. Max 90 lines.
