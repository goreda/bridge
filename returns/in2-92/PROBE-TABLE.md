| id | class | probe | result |
|---|---|---|---|
| G01 | V | region with all six settings | LOAD |
| G02 | V | lines:0 (one or more ASCII digits, syntax-valid) | REFUSE badRegion |
| G03 | V | lines:00003 leading zeros | LOAD |
| G04 | V | lines with 20 digits (fits no Int) | REFUSE badRegion |
| G05 | V | settings on separate lines of one block | LOAD |
| G06 | V | settings separated by tabs | LOAD |
| G07 | V | REGION header followed by spaces and a tab | LOAD |
| G08 | V | region block with CRLF line ends | LOAD |
| G09 | V | percentages 0%, 100%, 0.5%, 100.0%, 00040% | LOAD |
| G10 | V | id only | LOAD |
| G11 | V | id containing a colon, non-ASCII | LOAD |
| G12 | V | cue uses the region by id | LOAD |
| G14 | I | width:100.5% (out of range, algorithm ignores) | REFUSE badRegion |
| G15 | I | unknown region setting name (algorithm ignores) | REFUSE badRegion |
| G16 | I | duplicate region setting, last wins in the algorithm | REFUSE badRegion |
| G17 | I | region setting without a colon (algorithm skips) | REFUSE badRegion |
| G18 | I | empty value width: (colon last, algorithm skips) | REFUSE badRegion |
| G19 | I | scroll:down (algorithm ignores) | REFUSE badRegion |
| G20 | I | regionanchor with one percentage (algorithm ignores) | REFUSE badRegion |
| G21 | I | duplicate region id (later definition replaces in the algorithm) | REFUSE badRegion |
| G22 | I | region block without an id setting (empty identifier in the algorithm) | REFUSE badRegion |
| G23 | I | REGION header alone, no settings line | REFUSE badRegion |
| G24 | I | upper-case setting name ID:r1 (case-sensitive, unknown) | REFUSE badRegion |
| G25 | I | lines:+3 and lines:3.5 (not ASCII digits only, algorithm skips) | REFUSE badRegion |
| G26 | I | percentage .5% and 5.% (not WebVTT percentages) | REFUSE badRegion |
| G27 | I | id containing --> | REFUSE badRegion |
| G28 | I | cue refers to an undefined region id (6.3 tolerates) | REFUSE unknownRegion |
| G29 | I | REGION block after the first cue (not a region in the algorithm) | REFUSE misplacedBlock |
| T01 | V | cue text with c, i, b, u, v, lang, ruby, rt tags | LOAD |
| T02 | V | unknown tag, unclosed tags, stray end tags | LOAD |
| T03 | V | timestamp tags, one valid, one invalid | LOAD |
| T04 | V | character references and a lone ampersand and less-than | LOAD |
| T05 | V | payload that is only tags | LOAD |
| T06 | V | voice tag without annotation, class with empty names | LOAD |
| T07 | V | payload line that starts with NOTE, STYLE, REGION, WEBVTT | LOAD |
| T08 | V | whitespace-only payload line (not a blank line) | LOAD |
| T09 | V | payload with U+0000, U+2028, U+00A0 | LOAD |
| T10 | I | payload line containing --> (algorithm: ends the cue) | REFUSE textContainsArrow |
| T11 | P | payload line of 65537 scalars (parser limit maxLineScalars 65536) | REFUSE lineTooLong |
| T12 | V | payload line of exactly 65536 scalars | LOAD |
