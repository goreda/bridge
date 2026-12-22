# implement-ass-packet-refusals-name-their-guard

Project: gorav. Kind: change (one behaviour in `Sources/GorAVSubtitles/EmbeddedCuePacket.swift`).

Base: gorav 3d3be705

The ask, re-cut at the croupier's measurement: the earlier card was cut against `1351be55`, where this file was 161 lines.
At `3d3be705` it is 184 lines, because `964df4ee` ("cues() delegates to cuesChecked, five named refusals") added
`CueDecodeRefusal` at the decode entry. That work named the refusals of `cues()`, not of the ASS packet path: `parseASS`
still answers `[SubtitleCue]?` and returns one `nil` for six different facts, so a caller reading
`CueDecodeRefusal.parserRefused` cannot tell a header without a usable Format line from a payload with a stray newline.
The behaviour is still open, so this is not a duplicate.

Pre-check, as each cut carries one: `grep -rn 'AssPacketRefusal' Sources/GorAVSubtitles` at `3d3be705` answers nothing, and
`parseASS` returns at six sites that each answer `nil` - `:105` (header Format unavailable), `:107` (Text not last, or
repeated), `:109` (more than one event), `:111` (field count), `:124` (the synthetic document did not re-parse as one cue).
The desk's copy of the file is 184 lines, 9,893 bytes, sha256
f646672fbbd79200925e1a8a0397f5c4226f8aa0a42c4a6b6304d3505354a566; croupier should confirm those bytes at the tip, and the
guard text governs if a line number drifts.

## What the change must do

1. Name the refusal. The ASS path carries six refusal facts and the patch names them: the five guards in
   `EmbeddedCueDecoder.AssPacketRefusal` - `headerFormatUnavailable`, `textFieldNotLastOrRepeated`, `moreThanOneEvent`,
   `fieldCountMismatch(Int)` (carrying the count it saw) and `reparseNotOneCue` - and, before the packet path is reached,
   bytes that are not UTF-8, which the decode entry refuses as `CueDecodeRefusal.notUTF8`.
2. `parseASSOutcome(_:) -> Result<[SubtitleCue], AssPacketRefusal>` is the named read: each guard refuses with its own case,
   at the guard that failed.
3. `CueDecodeRefusal` gains `.assRefused(AssPacketRefusal)`, and `cuesChecked` reports that case for the ASS codec instead of
   collapsing the packet refusal into `.parserRefused`. The other codecs keep `.parserRefused`. This adds a case to a public
   enum, so the lab updates any exhaustive switch over `CueDecodeRefusal` in the tree and says where.
4. Keep the shipped reads, with the exception of the doc comment this card corrects: `parseASS(_:) -> [SubtitleCue]?` keeps
   its signature and answers `nil` for a refusal, and `cues(payload:pts:duration:) -> [CueOutputEvent]` keeps answering `[]`
   for a refusal. No caller of either changes behaviour here.

## What it must not break

The guards keep their order and their tests: the Text-field rule, the one-event-per-packet rule and the field-count rule
refuse where they refused, and the synthetic document is still the parser's own input. Nothing here changes cue times, the
slot, the identity or which payload decodes.

## The package

`files/candidate/EmbeddedCuePacket.swift` is the tip file with the named outcome added and `parseASS` routed through it.
`files/witness/main.swift` is the in-module witness with six assertions: a well-formed packet decodes, the one-event guard
names itself, the field-count guard names itself with the count it saw, a Format line that repeats `text` names itself, bytes
that are not UTF-8 are refused as `notUTF8`, and the shipped read answers `[]` for the refusals. The header and reparse
guards are carried in the type and left to the lab's own in-module test, which can build those headers directly. `files/fixture/arm1..arm3` are the three negative arms,
`files/check.py` reads the candidate for the three text properties, `files/arms.tsv` says which check each arm must break.

## What the lab owes

A patch against `EmbeddedCuePacket.swift` on `3d3be705` that adds `AssPacketRefusal`, adds `parseASSOutcome`, routes
`parseASS` through it, adds `.assRefused` to `CueDecodeRefusal` and reports it from `cuesChecked` - rebasing and saying so if
these lines have moved - plus a witness target the lab builds and runs in-module, the three negative arms in the shape this
package uses, and one LEDGER row.

Executable acceptance: the desk runs `bash run.sh` here and its output stands alone - three text checks green with each arm red on its own check only; the lab builds and runs `files/witness/main.swift` in-module and prints `WITNESS CLEAN 6`; the patch lands on `3d3be705` with its LEDGER row, and the tree's own suite stays green.
