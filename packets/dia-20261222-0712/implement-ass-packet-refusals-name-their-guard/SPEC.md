# implement-ass-packet-refusals-name-their-guard

Project: gorav. Kind: change (one behaviour in `Sources/GorAVSubtitles/EmbeddedCuePacket.swift`).

Base: gorav 3d3be705

The base file: `Sources/GorAVSubtitles/EmbeddedCuePacket.swift`, 184 lines, 9,893 bytes, blob `n/a`, sha256
`f646672fbbd79200925e1a8a0397f5c4226f8aa0a42c4a6b6304d3505354a566`.

This packet carries no diff and no product source. No file here is a patch against the product file, and no
line of the base file is copied into it. The base bytes, the desk's own patch, the three negative arms and the
witness travel in one separate bundle on the private channel; the in2 channel may carry that bundle, and the
1ns channel receives no product source from this desk.

The ask, re-cut at the croupier's measurement: the earlier card was cut against `1351be55`, where this file was 161
lines. At `3d3be705` it is 184 lines, because `964df4ee` ("cues() delegates to cuesChecked, five named refusals")
added `CueDecodeRefusal` at the decode entry. That work named the refusals of `cues()`, not of the ASS packet path:
`parseASS` still answers `[SubtitleCue]?` and returns one `nil` for six different facts, so a caller reading
`CueDecodeRefusal.parserRefused` cannot tell a header without a usable Format line from a payload with a stray
newline. The behaviour is still open, so this is not a duplicate.

Pre-check, as each cut carries one: `grep -rn 'AssPacketRefusal' Sources/GorAVSubtitles` at `3d3be705` answers
nothing, and `parseASS` returns at six sites that each answer `nil` - `:105` (header Format unavailable), `:107`
(Text not last, or repeated), `:109` (more than one event), `:111` (field count), `:124` (the synthetic document
did not re-parse as one cue) - and, before the packet path is reached, the decode entry's UTF-8 guard.

## What the change must do

1. Name the refusal. `EmbeddedCueDecoder.AssPacketRefusal` separates the five packet guards -
   `headerFormatUnavailable`, `textFieldNotLastOrRepeated`, `moreThanOneEvent`, `fieldCountMismatch(Int)` (carrying
   the count it saw) and `reparseNotOneCue` - and bytes that are not UTF-8 stay the decode entry's own refusal,
   `CueDecodeRefusal.notUTF8`.
2. `parseASSOutcome(_:) -> Result<[SubtitleCue], AssPacketRefusal>` is the named read: each guard refuses with its
   own case, at the guard that failed rather than by inferring a reason afterwards.
3. `CueDecodeRefusal` gains `.assRefused(AssPacketRefusal)`, and `cuesChecked` reports that case for the ASS codec
   instead of collapsing the packet refusal into `.parserRefused`. The other codecs keep `.parserRefused`. This adds
   a case to a public enum, so the lab updates the exhaustive switches over `CueDecodeRefusal` in the tree and says
   where it did.
4. Keep the shipped reads, with the exception of the doc comment this card corrects: `parseASS(_:) -> [SubtitleCue]?`
   keeps its signature and answers `nil` for a refusal, and `cues(payload:pts:duration:) -> [CueOutputEvent]` keeps
   answering `[]` for a refusal. No caller of either changes behaviour here.

## What it must not break

The guards keep their order and their tests: the Text-field rule, the one-event-per-packet rule and the
field-count rule refuse where they refused, and the synthetic document is still the parser's own input. Nothing
here changes cue times, the slot, the identity or which payload decodes.

## The capture the acceptance measures

The packet carries four synthetic captures of one small protocol, written by the desk, containing no product
source. `files/fixtures/correct.txt` is a correct run; `files/fixtures/arm1.txt`, `arm2.txt` and `arm3.txt` are
the three negative arms as captures. Each `CALL` line is one call: the fact the payload carries, the outcome the
named read answered with its case, what the shipped read answered, and what the decode entry reported. The
`ORDER` line says the order the three payload guards test in. `files/check.py` reads the contract from those
lines, and `files/arms.tsv` says which check each arm capture must break and no other.

## What the lab owes

A patch against `EmbeddedCuePacket.swift` on `3d3be705` that adds `AssPacketRefusal`, adds `parseASSOutcome`,
routes `parseASS` through it, adds `.assRefused` to `CueDecodeRefusal` and reports it from `cuesChecked` -
rebasing and naming the new sha256 if these lines have moved - plus an in-module witness the lab writes and runs itself,
the three negative arms in the shape this package uses, and one LEDGER row. The witness is the lab's evidence that each of
the six refusal facts reaches its own case and that the two-rule payloads are refused by the guard that tests first: it
prints `WITNESS CLEAN 6`, and the desk does not accept a capture without it.

Executable acceptance: the desk runs `bash run.sh`, which reads the four synthetic captures, finds the correct one green on every check and each arm capture red on its own check alone, and prints a receipt with zero failures; the lab's patch lands on the base bytes the card names with its in-module witness green and one LEDGER row.
