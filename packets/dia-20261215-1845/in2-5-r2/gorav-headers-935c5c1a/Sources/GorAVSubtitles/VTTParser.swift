/// Strict, bounded WebVTT parser. Same role as SRTParser: whole-document text
/// in, `SubtitleCue` values out, typed refusals on malformed input, no guessing
/// and no partial adoption of a broken block.
///
/// Scope (documented boundaries):
/// - Signature line: "WEBVTT" alone or followed by a space/tab and free text.
///   Keywords (WEBVTT, NOTE, STYLE, REGION, setting names) are case-sensitive and
///   matched on Unicode scalars, so no locale or case folding (Turkish dotted /
///   dotless i) can change what a keyword means.
/// - A blank line is an EMPTY line (WebVTT rule, unlike SRT): a whitespace-only
///   line is cue text. Tolerates a UTF-8 BOM and CR/LF/CRLF endings.
/// - Blocks: header block, then NOTE (skipped, typed; keyword + space/tab/EOL),
///   STYLE and REGION (keyword alone, or followed only by space/tab; "STYLE foo" is a
///   cue identifier), cue blocks. STYLE/REGION after the first cue refuse.
/// - Cue: optional identifier line (must not contain "-->"), timing line
///   "start --> end [settings]" (separator: whitespace, "-->", whitespace),
///   then text lines (no "-->"), kept verbatim (inline tags untouched). An
///   empty payload is a valid cue that renders nothing; it keeps its index
///   and timing.
/// - Timestamps: [hh:]mm:ss.ttt, hours >= 2 digits, mm/ss two digits < 60,
///   milliseconds exactly three digits, "." only. end must be > start.
/// - Settings: vertical, line, position, size, align, region. Unknown names
///   are ignored and the cue still loads (WebVTT parsing rule); a token
///   without name:value shape is not a setting and is skipped the same way.
///   Bad values, duplicates and unknown region ids on known names refuse.
/// - Overlapping cues are accepted; file order is preserved. `SubtitleCue.index`
///   is the 1-based position of the cue in file order. Identifiers and settings
///   do not fit the pinned SubtitleCue type (unchanged), so they travel in the
///   parallel `VTTDocument.cueInfo` array.
/// - Malformed-input recovery: refuse the whole document with one typed error
///   (no partial adoption of earlier good cues), consistent with SRTParser.
/// - Bounds: input size, line count, cue count, line length (see `Limits`).
