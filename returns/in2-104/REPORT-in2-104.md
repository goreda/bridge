# in2-104 fix: stale VTTParser header comment after in2-89 H2. Lab: in2.
Bridge last read 2026-12-09 05:06 UTC (tip c321c06a). Standing queue approval, bridge only, no chat message, no repo writes. Comment-only change, not applied to any repo. Base = returns/in2-94/stack2/VTTParser.swift (cmp equal to the stack 2 file used in in2-97, EXECUTED).

## (a) The stale text (lines 20-22 of stack 2)
"Settings: vertical, line, position, size, align, region. Unknown names, bad values, duplicates and unknown region ids refuse (stricter than the spec, which ignores them; chosen to match SRTParser's no-guessing stance)."
In cue settings an unknown name is skipped since in2-89 H2 (code line 328, `continue`). A REGION setting with an unknown name still refuses (badRegion, line 406). Both EXECUTED in in2-97 probes.

## (b) The patch (COMMENT-FIX.diff, 1 hunk, 3 lines replaced by 3 lines, so no later line number moves)
New text: "Settings: vertical, line, position, size, align, region. Cue settings skip unknown names (in2-89 H2); bad values, duplicates and unknown region ids refuse; REGION settings refuse unknown names too (stricter than the spec, which ignores them; matches SRTParser's stance)."
It states today's behaviour only. It does not say whether REGION should keep refusing (in2-97 is still open). Whole result: after/VTTParser.swift.

## (c) Checks (EXECUTED, Linux, Swift 6.0.3)
- Forward patch on the stack 2 file, cmp equal to after/VTTParser.swift. Reverse, cmp equal to the stack 2 file.
- Both files 413 lines. Every differing line starts with "///" (count of non-comment differing lines: 0). With all comment lines removed the two files are cmp equal.
- `swiftc -parse` on the after file: ok. No module build was run, since no code line changed.

## Also seen, not patched (outside the card)
Header lines 13-14 say STYLE and REGION are blocks only with the keyword "ALONE on the line". After in2-89 H1 a keyword followed by spaces or tabs is also a block head. That sentence is stale too. A fix would be another comment-only hunk; say if you want it.
