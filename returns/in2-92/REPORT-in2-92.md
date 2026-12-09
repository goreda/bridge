# in2-92 WebVTT 6.2 (region settings parsing) and 6.4 (cue text parsing rules) against VTTParser after in2-89. Lab: in2.
Bridge last read 2026-12-09 03:07 UTC (tip 4cc3acd6). Standing queue approval, bridge only, no chat message, no repo writes.
Inputs: returns/in2-88/webvtt-index.bs (Editor's Draft copy), returns/in2-89 after/VTTParser.swift on snapshots/LATEST (module = LATEST 13 files + that VTTParser). Swift 6.0.3 Linux, Swift 6 and 5, outputs identical. Darwin NOT_RUN.

## (a) What was read
- 6.2 (index.bs 2819-2948, region settings parsing and "parse a percentage string"): read in full. Also the syntax side it pairs with: region settings list, percentage (1504-1520, 1641-1652, 1890-2026).
- 6.4 (index.bs 3334-4027, cue text parsing rules and tokenizer): read in full to line 3790; lines 3790-4027 (tokenizer states for tag, annotation, class, end tag, timestamp) were searched for every fail, abort, error, ignore and return path, not read line by line. Result of that search: no step fails or refuses; every token is appended or ignored. NOT_READ line by line: 3790-4027.
- The algorithms never fail on bad region values; they skip the setting. The syntax (what is valid) is stricter. Classes used below: V = valid per syntax, I = invalid per syntax but tolerated by the algorithm, P = parser limit.

## (b) What VTTParser does (file:line in in2-89 after/VTTParser.swift)
Region (parseRegion, lines 378-411; REGION block dispatch 177-183): every bad token throws badRegion: no colon or empty value (386), duplicate key (388), bad percent (392), lines not digits or n <= 0 (395), bad anchor (398, 401), scroll not "up" (404), unknown name (406), no id or empty id or id with --> (410), duplicate region id (180). Region after a cue: misplacedBlock (178). Undefined region in a cue setting: unknownRegion (363). Tokens split on space and tab only (260), settings may sit on several lines of one block.
Cue text: kept verbatim, no tag parsing at all (202 area). The only text refusals are "-->" in a payload line (textContainsArrow, line 198) and the line length limit (maxLineScalars 65536, lineTooLong). So 6.4 is never applied and cannot refuse anything.

## (c) Probes, 40 files (probes/, PROBE-TABLE.md, out-swift6.txt, out-swift5.txt) EXECUTED
Fixtures INVENTED. 20 load, 20 refuse.
- Refusal of valid input (class V), 2 found: G02 lines:0 (syntax: one or more ASCII digits; line 395 demands n > 0). G04 lines with 20 digits (Int overflow, line 395 Int(...) fails).
- Valid input that loads: all six settings, leading zeros, tabs, CRLF, multi-line settings, percentages 0, 0.5, 100.0, 00040, non-ASCII and colon in id, cue with region:id, id only, REGION header with trailing blanks.
- Invalid input that is refused although the algorithm tolerates it (class I): 17 rows, G14 to G29 and T10 (out of range width, unknown name, duplicate setting, no colon, empty value, scroll:down, one-percent anchor, duplicate id, no id, REGION alone, upper-case name, +3 and 3.5, .5%, id with -->, undefined cue region, REGION after a cue, "-->" in payload).
- 6.4 rows T01 to T09, T12: all load (tags, unknown tags, unclosed and stray end tags, timestamp tags good and bad, character references, lone < and &, tag-only payload, voice without annotation, NOTE/STYLE/REGION/WEBVTT as payload lines, whitespace-only payload line, U+0000 U+2028 U+00A0). T11 (65537 scalars) refuses, T12 (65536) loads: a parser limit, not a spec rule.

## (d) Patch: one hunk, FIXES-92.diff (1 line, VTTParser.swift:395)
n > 0 becomes n >= 0 so "lines:0" loads (l=0). Forward and reverse cmp equal (EXECUTED). With the hunk: probes differ from before only in G02 (refuse to load), Swift 6 and 5. in2-89 tests89 42 PASS 0 FAIL before and after, both modes. No fixture, test or comment in the bridge mentions lines:0. Nothing in the module reads Region.lines. The after file is after/VTTParser.swift. A 0-line region may be useless to a renderer; the algorithm and syntax allow it, so this only fixes the refusal.
Not patched (left to goreda, default unchanged): G04 overflow (a saturate to Int.max would load it; a cap is a policy choice); every class I refusal (the in2-89 policy was to refuse malformed input, but note the inconsistency below).

## Findings to flag
1. Inconsistent leniency after in2-89: an unknown name in CUE settings is now ignored (H2), an unknown name in a REGION block still refuses (G15, line 406). Algorithm 6.2 ignores it. One flagged choice for the owner.
2. Region without an id (G22, G23) refuses. The syntax sentence that says the identifier "must be present" names the cue settings list (looks like a draft typo); the algorithm gives an empty id. Undecided, no patch.
3. 6.4 never runs here: no DOM or tag handling. If a renderer needs tags later, that is new code, not a refusal fix.
4. Region definitions are not checked against 6.1's replace rule for duplicate ids (G21 refuses; the algorithm replaces).
NOT_RUN: macOS, any renderer. EXECUTED: all parser probes and hunk checks above.
