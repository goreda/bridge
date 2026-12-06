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
///   STYLE and REGION (keyword ALONE on the line; "STYLE foo" is a cue identifier),
///   cue blocks. STYLE/REGION after the first cue refuse.
/// - Cue: optional identifier line (must not contain "-->"), timing line
///   "start --> end [settings]" (separator: whitespace, "-->", whitespace),
///   one or more text lines (no "-->"), kept verbatim (inline tags untouched).
/// - Timestamps: [hh:]mm:ss.ttt, hours >= 2 digits, mm/ss two digits < 60,
///   milliseconds exactly three digits, "." only. end must be > start.
/// - Settings: vertical, line, position, size, align, region. Unknown names,
///   bad values, duplicates and unknown region ids refuse (stricter than the
///   spec, which ignores them; chosen to match SRTParser's no-guessing stance).
/// - Overlapping cues are accepted; file order is preserved. `SubtitleCue.index`
///   is the 1-based position of the cue in file order. Identifiers and settings
///   do not fit the pinned SubtitleCue type (unchanged), so they travel in the
///   parallel `VTTDocument.cueInfo` array.
/// - Malformed-input recovery: refuse the whole document with one typed error
///   (no partial adoption of earlier good cues), consistent with SRTParser.
/// - Bounds: input size, line count, cue count, line length (see `Limits`).
