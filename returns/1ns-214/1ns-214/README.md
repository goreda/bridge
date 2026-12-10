# 1ns-214 CONF-global-sub-color (PROP/CONF cut, 2026-12-10)

Chain: builds on 1ns-213's ASSParser.swift (apply 213 first, or take this
whole file; 1ns-215 chains on this one).

Files:
- ASSParser.swift (module file; base = 213's output; the only product change)
- ASSTests.swift (full test file, 213's plus C214-*)
- base-ASSParser.swift (213's output, for the diff)

Product change (small): the module's ONE colour type, named here once:
`SubtitleColour` (RGBA, channels Double in 0...1, alpha as OPACITY, matching
mpv's r/g/b/a). Conversions with ASS AARRGGBB (Style.primaryColourARGB) both
ways live on the type; ASS alpha 0 = opaque, mpv a = opacity, so
a_mpv = 1 - A/255. `parseMpv(_:)` parses four `/`-separated decimals in 0...1
with typed refusals: empty, wrongComponentCount, nonNumeric, nonFinite,
outOfRange (payload = 1-based component index where one applies).

Tests C214-1..6 (no existing case touched): every refusal kind; the row's
value 0.85/0.8/0.75/0.95 parses to its channels; alpha preserved; conversion
to 0x0DD9CCBF (ASS &H0DBFCCD9); round trip within half the 8-bit ASS channel
step (1/510, tolerance stated); the same colour in both encodings agrees.
Expected values independently re-derived with a second implementation (Python):
0.85/0.8/0.75/0.95 -> A=13 B=191 G=204 R=217 -> 0x0DD9CCBF; round trip max
error 0.00098 < 1/510.

EXECUTED here: construction + independent expectation re-derivation. NOT_RUN:
swift build + swift run subtitle-ass-tests (no toolchain); prerequisite: Linux
Swift 6.0.3; goreda or in2 runs it.

secret scan: clean (originals preserved at /tmp/secret-scan-1ns-214.txt).
No private tree paths; module/symbol names only. Not pushed.

REVISION (2026-12-11 00:18 desk run, round 155): card defect fixed. The
ops run on goreda/gorav main 5d90e4a7 (Linux Swift 6.0.3) rejected this
card's ASSTests.swift at compile time ("unlabeled 'break' is only allowed
inside a loop or switch", first errors at :147, :148, :149, :200, :204).
Every do-block in the test file now carries a label and every break names
its block; the sed-roundtrip diff against the rejected file shows ONLY the
labels added, no semantic change. Product code untouched, as the desk
recorded. Run stays NOT_RUN here (no toolchain); the labelled file is the
re-send for the ops batch route.
