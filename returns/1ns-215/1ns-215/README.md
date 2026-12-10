# 1ns-215 CONF-global-sub-border-color (PROP/CONF cut, 2026-12-10)

Chain: builds on 1ns-214's ASSParser.swift (which builds on 213's). Apply 213
and 214 first, or take this whole file.

Files:
- ASSParser.swift (module file; base = 214's output; the only product change)
- ASSTests.swift (full test file: base + F213-* + C214-* (incl. the v2
  C214-6 correction) + B215-*)
- base-ASSParser.swift (214's output, for the diff)

Product change (small): the Style value type gains `borderColour` of 214's ONE
colour type (SubtitleColour?; init defaults nil, existing call sites compile
unchanged). parseStyle fills it from the ASS OutlineColour Format field when
present and parseable (decoded via 214's ASS conversion); a missing or
unparsable field leaves it nil and never skips the style.
resolveBorderColour(style:configured:) -> Result<BorderColourResolution,
MpvColourRefusal>: the style's own border colour wins (source .styleProvided,
the configured value is not even parsed); otherwise the configured mpv r/g/b/a
value (the row's sub-border-color=0.25/0.2/0.15/0.9) is parsed by 214's rule
(source .configuredDefault). Refusals are the parser's own and pass through.
No second colour type: SubtitleColour is the only one in the module.

Tests B215-1..6 (no existing case touched): style-provided border decoded via
214's conversion; style-provided wins over an invalid configured value; style
without OutlineColour carries nil; row default used with source reported;
MpvColourRefusal passthrough.

EXECUTED here: construction; call-site arity re-grepped across the chain
(parent's note): no single-arg parseStyle anywhere in the test file, the v2
C214-6 correction is present, and every resolve*/parseMpv call matches its
signature. NOT_RUN: swift build + swift run subtitle-ass-tests (no toolchain);
prerequisite: Linux Swift 6.0.3; goreda or in2 runs it.

secret scan: clean (originals preserved at /tmp/secret-scan-1ns-215.txt).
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
