# 1ns-221 ASS-SCALED-BORDER return (PROP cut, block dia-20261210-1405)

Base: files/base-ASSParser.swift, sha256 753c27796d4a70606b9f7ab6af9e958f2f2450f1d0ba04fb11b104f21b71f549,
byte-verified against the packet's BASE-SHA256.txt (gorav main tip 5cb5d9a, desk read 2026-12-10 13:58 +03).

## Quote verification (EXECUTED)

Fetched https://raw.githubusercontent.com/libass/libass/0.17.5/libass/ass.c and .../ass_render.c at tag 0.17.5
this run. sha256 ass.c c27270c7145c5d7ae0a369ed7e2a719cbaa0cf50121f6f5bb9fb8fd3c5172873 and ass_render.c
20705ef4101c09080f4d27798bf6e04cce0fa40dbebd073c9c7480ca8ab36440 - both byte-identical to the packet's
LIBASS-QUOTE.txt records. Every quoted line range re-read against those bytes: ass.c:575-579 (the
ScaledBorderAndShadow header branch), ass.c:814-821 (absent -> default 'yes'), ass_render.c:1049-1060 (the
scale selection). One extension beyond the packet's quoted ranges, from the SAME verified file: the geometry
needs lines 1040-1048 (font_scr_w/h = frame_content_width/height; screen_scale = font_scr / PlayRes) to say
what screen_scale IS; the packet quote starts at 1049. Consequence the card text does not state but the quote
plus those lines settles: field yes scales by frame/PlayRes (script resolution), field no scales by
frame/layout_res - both numerators are the frame size, the DENOMINATOR changes.

## What changed (ASSParser.swift only, plus the test file)

1. [Script Info] parsing: ScaledBorderAndShadow, case-insensitive key (same infoValue shape as PlayResX/Y),
   yes/no case-insensitive. Any other value is a typed finding in skippedStyles (reason
   "bad ScaledBorderAndShadow") and the quoted default stays in force - never coerced.
2. Document carries scaledBorderAndShadow: Bool; the default (true) sits beside its quote line in the doc
   comment (ass.c:814-821).
3. ASSParser.borderAndShadowScale(playResX:playResY:frameWidth:frameHeight:layoutWidth:layoutHeight:
   scaledBorderAndShadow:) -> Result<BorderShadowScale, ScaleRefusal>: the pure geometry function, computing
   exactly the quoted block (cites ass_render.c:1040-1059); nil = field absent = quoted default yes. Shadow
   scale = border scale. Non-finite or non-positive inputs are a typed refusal.

## Tests (ASSTests.swift, appended S1..S6, no existing case touched)

S1 absent -> quoted default yes, on the document and on the geometry function's nil form; S2 yes -> script
resolution scale (5.0, 3.75 on 384x288 vs 1920x1080); S3 no -> layout resolution scale (1.5, 1.5 on
1280x720); S4 YES/No case-insensitive; S5 garbage -> typed finding (line 2, "bad ScaledBorderAndShadow") and
default in force; S6 the existing fixture parses identically apart from the new field.

## Out-of-file change named, not edited (CALL-SITES.md rule)

TASK.md item 1 also asks for the carry into SubtitleTrack.Track; CALL-SITES.md limits this card to
ASSParser.swift + its test target and says to name out-of-file changes with file:line instead of editing.
Followed CALL-SITES.md; the desk cuts this as its own card. Per snapshots/LATEST/gorav copy (predates main
5cb5d9a; the private tip is not readable from here, line numbers may drift):
- Sources/GorAVSubtitles/SubtitleTrack.swift:27 (after playResY): add
  `public let scaledBorderAndShadow: Bool` with the default 'yes' documented beside the ass.c:814-821 quote.
- SubtitleTrack.swift:29-31: init gains `scaledBorderAndShadow: Bool = true` (the quoted default; existing
  call sites compile unchanged).
- SubtitleTrack.swift:38 and :55: assign and pass `doc.scaledBorderAndShadow`; the SRT branch (:50) passes
  nothing (the default applies, matching playResX/Y nil handling).
The S6 "survives into Track" check cannot be written in this card: it would not compile without that field.

## Sequencing note (chain hazard)

This base is the pre-chain ASSParser.swift: the 213-215 chain (INTEGRATE, desk decision 20261210-1400) is not
in it. If goreda applies 213, 214, 215 first, this whole-file return must be rebased onto 215's output
(returns/1ns-215/1ns-215/ASSParser.swift, sha256 82549e21...). My hunks are in regions the chain does not
touch (Script Info parse block, Document struct tail, new geometry section at file end, test file tail), so a
three-way merge is mechanical. Test base: packets/dia-20261210-1245 export of ASSTests.swift, sha256
d4db322f50de44890d09760e3288990e60d321e06675840190fedd617fe459ec (the pre-chain main-tip copy; same caveat).

## Run

NOT_RUN: swift run subtitle-ass-tests (no Swift toolchain in this lab). Prerequisite: Linux Swift 6.0.3;
goreda or in2 runs it. The Mac visual check is macOS: NOT_RUN here as well.
LEDGER: no row for this field found in the public LEDGER.tsv copies; the card is the renderer-field enabler.

## Scan

  grep -rniE '(api[_-]?key|secret|password|token|private key)' ASSParser.swift ASSTests.swift base-ASSParser.swift base-ASSTests.swift
  (pasted below with its exit code)

No credentials, no user data, no licensed fonts, no private source, no private tree paths in any file.

waiting on: the Linux Swift 6.0.3 run of subtitle-ass-tests, and the desk's SubtitleTrack.swift carry card; since 2026-12-10 21:20 UTC.
