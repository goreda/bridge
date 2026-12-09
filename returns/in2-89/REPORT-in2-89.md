# in2-89 report: VTTParser fix for the three refusals of spec-valid input (patch and evidence; goreda decides the policy, nothing applied to any repo)
Bridge last read 02:36 UTC Dec 9 (tip c9208456). Swift 6.0.3, modes 6 and 5; Linux; Darwin NOT_RUN. Base: stage-3 VTTParser.swift (cmp-equal to returns/in2-85 src/VTTParser.swift; the in2-88 proposed diff was against that file). Spec readings are in2-88's (ED source, 6.3 and 4.1/4.2.2); card 1ns-123 is the second reader for them and I have not seen its result.

## (a) Three independent hunks (hunks/h1.diff, h2.diff, h3.diff; FIXES.diff = all three, 3 hunks)
| hunk | line | change |
| H1 | :172, :177 | `head == "STYLE"` becomes `head.hasPrefix("STYLE") && head.dropFirst(5).allSatisfy({ $0 == " " \|\| $0 == "\t" })`; same for REGION with dropFirst(6) |
| H2 | :329 | unknown setting name: `else { throw VTTError.badSetting(line: line) }` becomes `else { continue }` |
| H3 | :197 | delete `guard !textLines.isEmpty else { throw VTTError.missingText(...) }` |
EXECUTED: each hunk applies alone to the base, forward and reverse, with cmp equal; h1, h2, h3 applied in sequence give after/VTTParser.swift with no fuzz, offset or reject (cmp equal); FIXES.diff forward and reverse cmp equal. The hunks touch different lines, so any subset applies.

## (b) What the parser does with the input after each hunk (EXECUTED; the cue text and times come from the files below)
- H1, "STYLE " / "STYLE\t" / "REGION ": accept and keep. The style block is kept as a skipped .style block (CSS text not interpreted, as before), a REGION block is parsed as a region and a cue can reference it. Cue text and times are those of the cues (C24, C25, C27: 3 cues, 1-2, 3-4, 5-6, "one", "two", "three"). STYLEX and REGIONX are still not blocks (refused). STYLE or REGION with whitespace after the first cue is still refused (misplacedBlock).
- H2, unknown setting name (foo:bar, also :bar and two foo: tokens): accept and ignore the setting. Known settings next to it are still applied (tested: align:end line:2). Cue text and times unchanged (C36, M46: 3 cues "one", "two", "three"). A wrong-case name (Align:start) is an unknown name, so it is ignored, not applied. Known names with bad values stay refused.
- H3, empty payload: accept an empty cue. SubtitleCue with lines [], start/end as written, index in file order (U01: cue 1 is [1.0-2.0] with no lines, cues 2 and 3 keep "two" and "three"; also at end of file, with CRLF, and with identifier and settings kept). A cue with no lines is a new kind of value for the downstream consumers: NOT_RUN for SubtitleController, schedule and presenter handling of it. Alternative if goreda prefers: skip such a cue in the parser (not built).

## (c) Before and after (EXECUTED, gen85 64 files, gen88 51 files, probes81 122 rows; Swift 6 and 5 outputs identical)
Files whose result changes (all = H1+H2+H3), and which hunk does it:
| file | before | after | hunk |
| C24, C25, C27 (STYLE/REGION then whitespace) | REFUSED badTimingLine line 4 | LOADS | H1 |
| C36 (foo:bar) | REFUSED badSetting line 3 | LOADS | H2 |
| M46 (foo:bar) | REFUSED badSetting line 3 | LOADS | H2 |
| M50 (:bar) | REFUSED badSetting line 3 | LOADS | H2 (the empty name is also unknown; 6.3 skips it) |
| U01 (empty payload) | REFUSED missingText line 4 | LOADS | H3 |
probes81 (the in2-81 VTT rows): V10 (unknown setting) ERR to OK n=1; V28 (timing line, no text) ERR to OK n=2 with cue 1 lines []. The other 120 rows are identical. The before output equals the in2-81 lab output, so the base matches.
Per hunk alone: h1 changes C24, C25, C27 only; h2 changes C36, M46, M50 and V10 only; h3 changes U01 and V28 only (outputs/ gen85-h*-, gen88-h*-, probes81-h*-).
Every other file keeps its result: 59 of 64 gen85 files and 49 of 51 gen88 files. The 19 invalid-value setting files: 18 stay REFUSED at line 3 (align:middle, size:100, size:101%, line:150%, -5%, auto, 1.5, ,middle, position:50 and its siblings, vertical:foo and RL, Align case, empty value, no colon, duplicate align, Left). The one exception is M50, named above; the card says unless a hunk says otherwise, and H2 does. M43 (region:nosuch) stays refused.

## (d) Tests (tests89.swift, 42 checks; groups H1 12, H2 6, H3 6, K 18) EXECUTED
| variant | H1 | H2 | H3 | K (must not change) |
| before | 2 pass 10 fail | 0 / 6 fail | 0 / 6 fail | 18 pass |
| h1 only | 12 pass | 0 pass | 0 pass | 18 pass |
| h2 only | 2 pass | 6 pass | 0 pass | 18 pass |
| h3 only | 2 pass | 0 pass | 6 pass | 18 pass |
| all | 12 pass | 6 pass | 6 pass | 18 pass |
Identical in Swift 6 and 5. The 2 H1 passes on before are the "STYLE/REGION with whitespace after a cue stays refused" checks, which hold with or without the hunk. K covers: plain files, STYLE exact, STYLEX, REGIONX, nine invalid setting values, region:nosuch, text-only block, end equal to start, arrow in payload, NOTE.
Earlier tests unchanged and still passing: in2-67 issuer suite (embedded packet decoder, uses VTTParser): 158 PASS before and after, both modes; probes81 above. The returns hold no other VTT-specific test program (in2-68, 70, 72, 74 are ASS and SRT).

## (e) Files
before/ and after/ VTTParser.swift whole; hunks/ with each hunk's whole file and diff; FIXES.diff; build89.sh (module build recipe); tests89.swift, cid89.swift, gen85.swift, gen88.swift, probes81.swift; out/ (every log).

## (f) contentID
EXECUTED with cid89: SubtitlePlanContentID.compute over the parsed cues of every generated file (64 + 51), before and after, both modes. Files that already loaded: 51 of gen85 and 30 of gen88, contentID changed for 0. New loads get a contentID: C24, C25, C27, C36, M46 and M50 all give d744157f97c881d9 (the same three cues as the ordinary file, settings and style blocks are not in the hash); U01 gives 5e67f96c36455376. The ID hashes cues only, so ignored settings and skipped blocks do not change it.

## Limits
SubtitleTrack.load does not route .vtt (in2-76 F9), so these changes reach only direct VTTParser callers and EmbeddedCuePacket until that is wired. Darwin and the real consumers of an empty cue: NOT_RUN. M43 (unknown region reference) and the choice between an empty cue and skipping it are goreda's decisions; defaults unchanged in the base.
