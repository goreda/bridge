# in2-100 plan: what the three missing fixture packs must contain. Lab: in2.
Bridge last read 2026-12-09 04:41 UTC (tip e7cce232). Standing queue approval, bridge only, no chat message, no repo writes. Plan only: no fixture file is shipped, none is claimed to be the real pack. Sources: tests of snapshots/2ddfc14e (same as LATEST archive/gor, in2-101): vtt-parser-tests/main.swift, cue-output-tests/{main,CueBatchFixtureRows,SidecarFixtureRows}.swift (read whole). EXECUTED on Linux, Swift 6 and 5 (outputs equal). Darwin NOT_RUN.

## (a1) kits/vtt-fixtures (root: env VTT_FIXTURES, default ./kits/vtt-fixtures relative to the package root; vtt-parser-tests main.swift:45)
- expect.tsv (main.swift:50-60): UTF-8, one row per line split on "\n" (Swift reads CRLF as one character, so a CRLF manifest is never split and FAILs as one bad row, EXECUTED). Two columns split on TAB: column 1 a file name in the same dir, column 2 the expected outcome of VTTParser.parse with default limits: `ok:<cue count>` or `err:<tag>[@<line>]`. Tags (main.swift:14-35): emptyDocument, inputTooLarge, tooManyLines, lineTooLong@L, tooManyCues, missingSignature@L, badHeader@L, badTimingLine@L, badTimestamp@L, endNotAfterStart@L, missingText@L, textContainsArrow@L, badSetting@L, duplicateSetting@L, unknownRegion@L, badRegion@L, misplacedBlock@L, noteContainsArrow@L. A row with other than 2 fields FAILs. At least 30 rows or one FAIL (:60). Blank lines are skipped.
- Row names are free: the test names only 10 files (below). 20 or more manifest rows are not visible from the test and only the product tree knows them.
- Named files re-read for detailed asserts (missing file = silently skipped, not FAIL; EXECUTED, below):
| file | asserts (shape the file must have) |
|---|---|
| ok-basic.vtt | 2 cues; cue 1 is 1.0 to 3.0, text ["Merhaba dunya"], index 1, settings line:90%, no identifier; cue 2 index 2, no settings |
| ok-header-text-notes-style.vtt | header text "- demo file"; blocks NOTE, STYLE, NOTE in that order; first NOTE has two lines ("NOTE this is a comment", "over two lines"); cue 1 identifier "1", 1.0 to 2.5 in mm:ss.ttt form; cue 2 starts 3600 in hh form; cue 1 timing line is file line 11 |
| ok-settings-permutations.vtt | one REGION id r1 width 40% lines 3 scroll up regionanchor 0%,100%; 4 cues with ids a b c d: a vertical:rl line:-1 position:10%,line-left size:50% align:start; b align:end line:0% line-align center, tab separated; c region:r1 position:50.5%,center align:left; d vertical:lr line:3 size:100% align:right position:0% |
| ok-overlap.vtt | 3 cues, starts [1,2,2], ends [5,3,5], file order kept |
| ok-unicode-turkish.vtt | cue 1 id "kimlik-" + U+0130; text 1 "U+0130stanbul U+0131 U+015F U+0131k I U+015E IK iI U+0131 U+0130"; text line 2 starts with I + U+0307 (combining dot, not folded); cue 2 has U+1F600 and U+0301 (no NFC) |
| ok-crlf-bom.vtt | BOM and CRLF/CR line ends; cue 1 lines [A, B], cue 2 [C] |
| ok-whitespace-line-is-text.vtt | cue 1 lines ["A", " ", "B"] (a payload line of one space) |
| ok-note-lowercase-is-cue-id.vtt | no skipped blocks; cue 1 identifier "note", cue 2 "NOTES" |
| ok-style-region-heads-exact.vtt | exactly one skipped STYLE block at line 3; no region; cue identifiers "STYLE foo" and "REGION x" |
The two inline fixtures are in the test text itself (limits, 5000 cues). 13 inline checks ran in in2-95; the fixture-driven ones are NOT_RUN.

## (a2) kits/cue-batch-fixtures/expected (CueBatchFixtureRows.swift) and kits/sidecar-fixtures/expected (SidecarFixtureRows.swift)
Both: root ./kits/<pack>/expected, every *.json sorted by name; a file missing its mandatory keys is skipped with `continue` (no FAIL). Pin cited: product 2112af0d60df16c5473173b664903f76ce54173e.
| pack | key | type and use |
|---|---|---|
| cue-batch | case, session | string, Int (mandatory); row ids are `<case>/script[i]/...` and `<case>/sample[i]@<tMs>ms/...` |
| cue-batch | tracks | {primary\|secondary: [{index, start, end, lines[], styleName?}]} used to build the appeared cues |
| cue-batch | script[i] | {batch:{generation Int, reset?, closed?, events[]}, expectConsume Bool, expectActive:{primary,secondary each [trackContentID, cueIndex] or null}}; asserts /consume and /active |
| cue-batch | samples[i] | {tMs, events[], active{...}}; asserts /order (per slot a disappeared must precede an appeared), /cueText and /consume when events exist, /active |
| cue-batch | events item | {appeared:{identity:[contentID,index], slot, cueLines?}} or {disappeared:{identity, slot}} |
| sidecar | tree, video, files[] | strings; the test creates a temp dir sidecar-fix-<tree>, a placeholder video, and every file in files[] in order (.ass/.ssa get an ASS body, others an SRT body) |
| sidecar | rename{from,to} | optional |
| sidecar | discovery | {status, order[] , tags[] (null allowed), formats[]}; asserts against SubtitleAutoLoad.discover |
| sidecar | replaceSourceCases[] | {path with __TREE__, expect:{refused:"<name>"}\|absent=nil, status, sequence?, closeFirst?}; a case with `sequence` is not run; closeFirst prints SKIP |
| sidecar | status | pinned, assumed or derived, uppercased in the row id; every table also gets a discovery.determinism row |
Harness limits (EXECUTED, out-harness-*.txt): with the two cue dirs present but EMPTY, cue-output-tests prints 0 PASS, 0 FAIL for each pack and exits 0 (74 PASS, 0 FAIL). With a manifest of 30 rows over one file and no ok-*.vtt, vtt-parser-tests exits 0 with 44 PASS 0 FAIL. So an incomplete pack passes silently. A required-file list or a minimum row count per cue pack would close this (not a change I made).

## (b) PROPOSED vtt rows for in2-89 H1 H2 H3 and in2-92 lines:0
Outcome format of expect.tsv. before = LATEST VTTParser (M0), after = in2-94 stack 2 (M2). Inputs are shapes built inline (shapes100.swift, INVENTED); out-shapes-*.txt, 19 rows, Swift 6 and 5 equal. Line numbers depend on the layout "WEBVTT, blank, block, blank, three cues"; a real file with another layout moves them.
| PROPOSED row name | input shape | before | after |
|---|---|---|---|
| p-h1-style-space / -tab | "STYLE " or "STYLE<TAB>" head, CSS line, then 3 cues | err:badTimingLine@4 | ok:3 |
| p-h1-region-space | "REGION " head, id:r1, then 3 cues | err:badTimingLine@4 | ok:3 |
| p-h1-stylex-still-not-a-block (K) | "STYLEX" head, then 3 cues | err:badTimingLine@4 | err:badTimingLine@4 |
| p-h1-region-space-after-cue (K) | "REGION " head after the first cue | err:badTimingLine@7 | err:misplacedBlock@6 (same refusal, new tag and line) |
| p-h2-unknown-cue-setting, -empty-name | timing line with foo:bar align:end, or :bar | err:badSetting@3 | ok:3 |
| p-h2-known-bad-value-still-refused (K) | align:middle | err:badSetting@3 | err:badSetting@3 |
| p-h3-empty-payload-first / -last-with-lf / -last-no-newline | timing line with no text (first, or last cue, with or without a final newline) | err:missingText@4 / @10 / @10 | ok:3 |
| p-h3-empty-payload-crlf | same with CRLF, 2 cues | err:missingText@4 | ok:2 |
| p-92-region-lines-zero | REGION id:r1 lines:0, 1 cue | err:badRegion@4 | ok:1 |
| p-92-region-lines-3, -negative (K) | lines:3, lines:-1 | ok:1, err:badRegion@4 | same |
| p-92-region-lines-overflow, p-97-region-unknown-name (open, in2-97) | 20-digit lines; colour:red in REGION | err:badRegion@4 | err:badRegion@4 (a choice D2 of in2-99 would flip them) |
| k-basic-two-cues, k-missing-signature (controls) | valid; no WEBVTT line | ok:2, err:missingSignature@1 | same |
Existing named files: ok-style-region-heads-exact keeps its meaning under H1 ("STYLE foo" has a non-blank rest) by reading the H1 rule in in2-89, shape not run; ok-whitespace-line-is-text and ok-settings-permutations use only known names, so H2 and H3 do not touch them.
Not in a vtt pack: in2-86 (EmbeddedCuePacket), in2-91, in2-83 (no program reads them, 1ns-131 d).

## (c) What only the product test tree can supply
- The real expect.tsv rows (20 or more names and their outcomes), the exact bytes of the ten ok-*.vtt files, and the line numbers inside them.
- Both cue packs' JSON tables, their pinned values (trackContentID numbers, generations, the status tags pinned, assumed, derived) and INTEGRATION.md seams 2 and 3 named in the comments. The task ids in the comments (W-gdb-005, W-gdb-036, arch-196s H0595) are the product's.
- Nothing here can be rebuilt from the bridge without inventing it, so the layouts above are what a writer must match; the content is theirs.
