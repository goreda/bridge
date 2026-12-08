# in2-77 regression hunt, fixed parser stack vs originals
Bridge last read: 2026-12-08 22:42 UTC (tip 080c6891). Toolchain: Swift 6.0.3 Linux, -O; Swift 5 mode also built. macOS NOT_RUN.

## Stages (one build each, same 10 snapshot files, only parsers differ)
| stage | ASS | SRT | EmbeddedCuePacket |
|---|---|---|---|
| s0 | original | original | in2-65 |
| s1 | in2-67 (R1) | in2-69 (R7) | in2-67 |
| s2 | in2-70 base (R1+R2/R5/R6) | in2-72 (counter) | in2-67 |
| s3 | in2-70 (+dup Text guard) | in2-74 | in2-67 |
JUDGMENT: in2-68's ASS file alone lacks R1 (built on the snapshot), so s2 uses in2-70's base file. Hashes: stages-hashes/.

## EXECUTED (a): differential s0..s3
- 2400 SRT + 2400 ASS generated cases (gen_fuzz.swift, deterministic), 123 probes (in2-66), 1536 cases (in2-67). Swift 6 output == Swift 5 output byte for byte, all stages, all three programs.
- Fuzz files whose result differs s0 to s3: SRT 517/2400, ASS 582/2400. Valid set: SRT 1800 (270 changed), ASS 1614 (164 changed).
- 1536 cases: 0 diffs s0 vs s1/s2/s3. Probes: 14 rows differ s0 vs s3 (7 at s1, 14 at s2/s3 by the listed rows).

## (b) Changed outputs by class (fuzz counts, class-table.tsv)
| class | owner card | n | change |
|---|---|---|---|
| R1 edge whitespace/ZWSP | in2-67 | 154 | valid ASS, cue text edge trimmed |
| R2 Text not last | in2-70 | 41 | refused missingEventsFormat (was parsed, text wrong) |
| R5 fontsize | in2-70 | 141 | nan/inf/neg/hex style skipped, "bad fontsize" |
| R6 PlayRes | in2-70 | 191 | "1920.0" now 1920; bad value recorded (res 1920xnil -> 1920x1080 in ex 511) |
| dup Text | in2-70 | 21 | refused (Text, Text) |
| R7 | in2-69 | 170 | SRT merged cue now missingBlockSeparator |
| counter | in2-72 | 247 | index renumbered 1..n (200 valid, index only; 47 invalid) |
| invalid timing | in2-74 | 136 | digits line + arrow-shaped line refused (66 invalid, 70 valid, see U1) |
| error to other error | R2 guard | 31 | already-invalid ASS files (evfmt4 13, evfmt5 18): badTimestamp/badDialogueFieldCount -> missingEventsFormat. Harmless, label only |
Every other fuzz change: 0 UNCLASSIFIED besides the 31 above (all invalid inputs before and after).

## (c) Valid-set cue lists
- SRT 270 changed: 200 index renumber only (counter card, text and times identical); 70 lose ALL cues (whole file refused), all tagged fp-digits-arrow. Valid ordinary files losing a cue otherwise: 0.
- ASS 164 changed: 154 cue text (R1 trim, all already at s1); 10 res/style-only (PlayRes). Ordinary files losing a cue: 0.

## Unintended findings (class 2) and judgment calls
U1 SRT false positive (known cost, in2-74): cue text line of digits only directly followed by a text line containing "-->" refuses the whole file. Input (id 31): "1 / timing / 5 / A --> B / blank ..." old 4 cues, new ERR missingBlockSeparator(line: 3). SRTParser.swift:65-66 (in2-74). Real subtitles with "A --> B" text after a number line exist (arrows in dialogue). 70 of 1800 valid fuzz files (3.9%), by construction of the generator, not a real-world rate.
U2 ASS blank-looking cue: text that is only `\h` now yields a cue with a lone U+00A0 (probes A13, A16, D09 packet path). Old: ERR missingText / overrideOnlyText / no event. Changed by the "trim only space and tab" edit, ASSParser.swift:309 (NBSP produced at :296). Displays an empty box. Decision for goreda: drop cues whose text is only NBSP after trim.
U3 (judgment 1) Event Format with trailing comma ("..., Effect, Text,"), real exporters do emit it: NOW refused (ASSParser.swift:140, missingEventsFormat). OLD parsed it but cut the text at the first comma ("Hello, world\Nsecond line" -> "Hello", sidecar D2). So old was silently wrong, new fails loud. 3 valid-looking fuzz files; 0 valid-set fuzz losses (those are tagged invalid by the generator). Alternative: strip trailing empty field names. Not applied.
U4 (judgment 2) Duplicate Text in Format (:142) refused, 21 fuzz cases, old kept one. No real-looking sample produced.
Pre-existing, unchanged s0 to s3: D9 a Dialogue with empty Text refuses the whole file (missingText, ASSParser.swift:239). Real sidecars often hold empty Dialogue rows. Not a regression; flagged.

## (d) Real-looking sidecars (sidecars_d.swift, out/sidecars-s0|s3.txt, EXECUTED s0 and s3)
D1 full 10-field Format, ordinary rows: identical, 2 cues. D4 Dialogue ending in comma, ok: identical. D5/D6 Style Format trailing comma: identical (D6 drops the style row, styles [] at both stages, pre-existing). D7 Fontsize 48.5 and D8 CRLF+BOM: identical. D2/D3 Format trailing comma: s0 OK with truncated text, s3 refused (U3). D9 identical (pre-existing refusal).

## NOT_RUN
macOS/Darwin, AVFoundation paths, files from real exporters (all inputs generated or INVENTED), controller-level stages other than the 1536 and D-packet probes.
