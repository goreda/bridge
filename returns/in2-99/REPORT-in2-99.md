# in2-99 plan: what wiring WebVTT into the track loader would touch. Lab: in2.
Bridge last read 2026-12-09 04:07 UTC (tip adc2dd47). Standing queue approval, bridge only, no chat message, no repo writes. Reading and planning, no patch, no code.
Source: snapshots/LATEST/gorav/Sources/GorAVSubtitles (file:line below are LATEST; the four loader files are byte-identical in stack 2). EmbeddedCuePacket.swift is NOT in LATEST: it comes from in2-86 (stack), its lines are the stack's.
EXECUTED: probe99.swift on the stack 2 module, Swift 6, output probe99-out.txt (P1-P8, below). NOT_RUN: Darwin, the presenter, the embedded shell at run time, any real player.

## (a) Every place a format is chosen or named, and what a VTT track needs
| # | where | today | VTT needs | state |
|---|---|---|---|---|
| 1 | SubtitleTrack.swift:44 `ext == srt/ass/ssa` | .vtt throws unknownFormat (P1, in2-76 F9) | add "vtt" to the guard | missing |
| 2 | SubtitleTrack.swift:48-56 branch per ext | srt branch, else ASS | a vtt branch: VTTParser.parseDocument, Track(format:"vtt", cues, styles [], overrides [], skipped [], playRes nil). parseThrowing gives cues only; the Document also holds regions and cue settings | missing; the parser works |
| 3 | SubtitleTrack.swift:15 doc `"srt" or "ass"`, Track.format String | P8: controller accepts a Track whose format is "vtt" | comment update only | works |
| 4 | SubtitleCue.swift:7-22 (index, times, lines, styleName) | no field for cue settings, region or identifier | nothing, if positioning is dropped at load; otherwise a new field or side table | owner decision (D5) |
| 5 | SubtitleAutoLoad.swift:11 `extensions` | ["ass","srt","ssa"] (P2); movie.vtt is not discovered (P3) | add "vtt" | missing |
| 6 | SubtitleAutoLoad.swift:67 `ssa` to `ass`, else ext | vtt would pass through as "vtt" | none | works once 5 is done |
| 7 | SubtitleSidecarPlan.swift:87, 98, 105, 127 `format == "srt"` | vtt candidate: .auto gives noExactSidecar (P4); .path and .tag give unsupportedASS (P5, P6) | accept "vtt" in four places; a misnamed refusal: the case name unsupportedASS is used for any non-srt format | missing; refusal name is a decision (D6) |
| 8 | SubtitleSidecarPlan.swift:57, 70 `unsupportedASS` and SubtitleSidecarSession.swift:4 | the refusal that the shell prints as "subtitleSidecar:unsupportedASS" (GorAVEmbeddedSession.swift:334) | keep the name for ASS only, or rename; renaming changes a public enum | D6 |
| 9 | SubtitleSidecarSession.swift:68, 71, 77 (loadExactPrimary, select) | srt only; exact .ass refuses | accept vtt next to srt; order if both exist (D7) | missing |
| 10 | SubtitleSidecarSession.swift:88-89 and 116-117 (post-load gate and setController) | `track.format == "srt"` and styles, overrides, skipped all empty | accept "vtt" (a vtt Track has all three empty) | missing; tests that pin the gate need an owner look |
| 11 | EmbeddedCuePacket.swift:18, 76-78 (stack, in2-86) | codec .webvtt already parses a packet body with VTTParser | nothing for the loader | works (in2-86, EXECUTED then) |
| 12 | SubtitleController, SubtitleSchedule, SubtitlePlan, CueOutput, CueDelivery | grep: no format, vtt or srt tests in them (SubtitlePlan.swift:146 is a comment) | nothing | works |
| 13 | SubtitlePlanContentID (SubtitlePlan.swift:132 on) | hashes cues, styles, PlayRes; not the format, not regions or settings (in2-97) | nothing; an srt and a vtt with the same cues get the same id | works; note it |
Outside the module, named so nothing is missed: GorAVPlaybackCore/OpenIntentClassification.swift:53 already classifies "vtt" as .subtitle, so a dropped .vtt is treated as a subtitle and then refused by row 1 (what the shell shows: NOT_RUN). GorAVEmbeddedShell/GorAVEmbeddedSession.swift:309-335 calls the session; it needs no change unless row 8 renames.

## What already works (EXECUTED, Swift 6 and 5, in2-89/92/94/97)
VTTParser loads valid WebVTT incl. BOM, CRLF, STYLE/REGION/NOTE, settings, empty payload; the cue index is file order; lines carry text verbatim (P7: `<v Bob>hi</v>` stays literal). SRTParser also keeps tags (no tag handling found by grep), so the tag question is not new, but VTT adds <v>, <c>, timestamp tags.

## (c) Open owner decisions, and the step each blocks
| id | decision (source) | blocks |
|---|---|---|
| D1 | empty cue: A leave, B skip in overlay/activeCue, C refuse at load (in2-93 E08, in2-96, no pick) | order step 2 (whether an empty-payload vtt loads); presenter hunk of in2-93 |
| D2 | REGION unknown name: leave or ignore; lines overflow: leave, saturate, named error (in2-92, in2-97, no pick) | order step 2 (which real files load) |
| D3 | unknown region reference in a cue (M43 of in2-89) and region without id, duplicate region id (in2-92 findings 2 and 4) | order step 2 |
| D4 | presenter hunk for an empty label (in2-93, proposed, not applied; in2-98 reads it) | order step 4; needs a Mac |
| D5 | positioning and regions: drop at load, or carry them (in2-92 finding 3 and the 6.4 tag parsing that never runs) | order step 2 (design of the vtt branch, row 4) |
| D6 | refusal name for a non-srt format (row 7, 8) | order step 3 |
| D7 | when srt and vtt both exist for one video: srt first, or vtt first | order step 3 |
In the stack as patches for goreda to integrate, not applied to any repo: in2-89 (three refusals fixed), in2-92 lines:0. I did not find an owner ruling on D1 to D7 in the bridge files read.

## (d) Order
1. Settle D1, D2, D3 (parser behaviour). No wiring change, tests of in2-89 and vtt-parser-tests (fixture dir needed, in2-95) stay as they are.
2. Rows 1 to 3: SubtitleTrack.swift:44 and a vtt branch. Add track-test rows for vtt next to the srt and ass rows (new tests, not edits).
3. D6 and D7, then rows 5 to 10: AutoLoad extension, plan, session gates. Run the cue-output sidecar fixture rows (in2-95: kits dir missing, NOT_RUN) and the controller tests.
4. D4, then a presenter check on a Mac with a real vtt and an empty-cue file. Not possible on Linux.
5. Only after step 3: let a dropped .vtt reach the loader (row in OpenIntentClassification already routes it).
Smallest single change that makes load work and nothing else: rows 1 and 2 (SubtitleTrack only); the sidecar path would still refuse (P4-P6).

## Could not check on Linux (NOT_RUN)
Presenter and AppKit, what the shell does with a refused .vtt, any real playback, Darwin builds, the fixture dirs (kits/vtt-fixtures, cue fixtures: absent from the bridge). The spec lines 3790-4027 remain unread line by line (in2-92 limit).
