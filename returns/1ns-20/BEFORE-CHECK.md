# 1ns-20 BEFORE-CHECK: dry-run of the 1ns-13 BEFORE blocks

Lab 1ns. Row 1ns-20. Source: returns/1ns-13/M1B-WIRING.md. Target: snapshots/LATEST/gorav/Sources. Bridge HEAD 6ecd8344c66c2a72173c763c6afc61f53d799a8b.

Label: EXECUTED on Linux (python3 3.10.12, `python3 returns/1ns-20/check.py` from repo root; read-only comparison, nothing applied, nothing compiled). AFTER blocks not applied. Stayed inside snapshots/LATEST/gorav. No hold file opened.

Method: every fenced block in the doc whose first line starts with `// BEFORE` is taken. Lines up to the `// AFTER` marker (trailing blank lines dropped) are compared whitespace-exact, line by line, with the snapshot file lines named in the header.

Files read (hashes equal the doc's basis hashes for E and P):
- E GorAVEmbeddedShell/GorAVEmbeddedSession.swift sha256 70e71210bb3b6e531cf1f39b2d27bef06cda860b9d2c0a8adc55c30e62c4ce78, 1756 lines
- P GorAVPlaybackCore/PlaybackCore.swift sha256 dbf6764fbcd8a1c2e3980ba6b25a8578c8038192dccc6554f311611566c7ed66, 1612 lines (no BEFORE block targets P with a line range)
- S GorAVSeekComposition/SeekComposition.swift sha256 6c43336c8b29721bf9af9bd501799bf5b9da086c32eec3fc6b4ec92044c4dbeb, 312 lines (not targeted by a BEFORE block)

## Table

| row | file:line | result | detail |
| --- | --- | --- | --- |
| Preconditions (apply once, before the hunks) | E:355 | match | 1 line(s) identical |
| Row 1 | E:1000-1002 | match | 3 line(s) identical |
| Row 4 | E:1023-1038 | match | 16 line(s) identical |
| Row 5 | E:1036 | mismatch | block has 2 line(s), stated range has 1; first diff at block line 2 (snapshot line 1037): BEFORE=`                return nil` SNAPSHOT=`<none>` |
| Row 15 | E:710-712 | match | 3 line(s) identical |
| Row 17 | - | NOT CHECKABLE | header '// BEFORE: no accessor. Counters are `public private(set)` (P:609, 617, 631-633), readable one by one.' has no file:line range; no verbatim text to compare (doc line 168) |
| Row 21 | E:920-922 | match | 3 line(s) identical |

matched 5 of 7

## Notes

- Row 5: the block text is two lines (`self.onEvent?(.failed("seekFrame0Timeout"))` and `return nil`) but the header says E:1036 only. The text is at E:1036-1037 in the snapshot, so the header range is short by one line. The text itself matches at E:1036-1037 (checked by hand with sed; the script reports the strict header range). Counting that as a text match, the real text mismatches are 0. By the strict rule asked for (stated lines), it is a mismatch.
- Row 17: the BEFORE is a prose line ("no accessor"), not code. There is nothing to compare. Counted in m as not checkable, not as a match.
- Rows 4 and 5 overlap (E:1036 is inside E:1023-1038), as the doc intends.
- Lines are snapshot lines. The doc says to recheck on gorav main 48ebddc; this dry-run did not read 48ebddc.
