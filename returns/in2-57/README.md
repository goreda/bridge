# in2-57 EmbeddedCueDecoder (G-060a)  lab: in2
LAB-BOARD last read: 2026-12-08 12:44 UTC (bridge clone tip 2818cd0d pulled 12:41 UTC).

## Commit read
Sources read: bridge snapshots/LATEST/gorav, SNAPSHOT-MANIFEST source_commit 07091c9c06f7d036f8776d18458429a947b70b92. NOT 58d81302 (the packet's anchor; that tree is not on the bridge, only header stubs at 48ebddc). ASSParser/SRTParser/SubtitleCue sha256 match the 198z exact-source copy and the gorav-d323efd snapshot. Input hashes: INPUT-SHA256S.txt. If 58d81302 differs in ASSParser/SRTParser/CueOutputEvent, re-run the tests there: NOT_RUN.

## Packet-shape answer: READ
grep-evidence.txt (script output). ASSParser.parse(_:) takes WHOLE FILE TEXT only (needs an [Events] section, then a Format line, then Dialogue rows with Start/End). It has no Dialogue-line entry point, and nothing in GorAVSubtitles mentions extradata or ReadOrder. SRTParser.parse and VTTParser.parseThrowing also take whole documents.
So the decoder wraps each packet in a synthetic one-cue document with fixed timing, runs the real parser, then sets cue start/end to pts and pts+duration exactly:
- ass: header (extradata) kept separately, Events Format line read from it; the Matroska packet "ReadOrder,Layer,Style,Name,MarginL,MarginR,MarginV,Effect,Text" is mapped by field name into a Dialogue row (ReadOrder dropped).
- srt, webvtt: payload is cue text only.

## Files
EmbeddedCuePacket.swift, EmbeddedCuePacketTests.swift (main.swift host), log-swift6.txt, log-swift5.txt, grep-evidence.txt, INPUT-SHA256S.txt.

## EXECUTED (Linux swiftc 6.0.3, Swift 6 and Swift 5 modes, prerequisite: the 9 GorAVSubtitles snapshot files in INPUT-SHA256S.txt compiled as module GorAVSubtitles)
- 55 checks, ALL PASS in both modes (log-swift6.txt, log-swift5.txt).
- Covers: per-codec fixture, pts/duration pass-through (exact, incl. sub-centisecond), empty data, invalid UTF-8, truncated ASS line, override-only text, bad pts/duration, purity.
- Fixtures are INVENTED (no real file); shapes follow the Matroska packet layout.
NOT_RUN: macOS, the full Package build, any FFmpeg-fed real packet, comparison with real demuxer output.

## Judgment calls (flagged, goreda decides)
1. Return value is only `.appeared` events. A packet carries no disappear; clearing is left to the clock-side output. Slot defaults to .primary and trackContentID to 0 via two extra defaulted init params (the packet's two-arg init still works). cueIndex is the parser's per-packet index (1). Identity across packets is NOT unique. Needs a goreda rule.
2. srt/webvtt: blank lines inside a payload are dropped (a blank line would end the synthetic cue). webvtt header is ignored (no STYLE/REGION use). VTT payload containing "-->" returns [].
3. ass: nil/empty header falls back to the standard Format line (Layer, Start, End, Style, Name, MarginL, MarginR, MarginV, Effect, Text). Dialogue rows inside the header are dropped. A payload with more than one line returns []. Override-only text and empty text return [] (parser refusals). Override tags are stripped by ASSParser and the UNSUPPORTED report is not surfaced by this API.
4. duration <= 0 or non-finite pts/duration returns []. Negative pts passes through unchanged.
5. ASS Text must be the last Format field (ASS rule); headers breaking it return [].
6. Errors are swallowed to [] as asked; the parser's typed reason is not exposed.

## Integration (not done by lab)
Package.swift: add "EmbeddedCuePacket.swift" to the GorAVSubtitles sources list. Register EmbeddedCuePacketTests.swift as a new executable target (main.swift host) or fold into subtitle-tests. Not mine.
