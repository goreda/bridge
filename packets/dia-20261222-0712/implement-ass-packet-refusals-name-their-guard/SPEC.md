# implement-ass-packet-refusals-name-their-guard

Project: gorav. Kind: change (one behaviour in `Sources/GorAVSubtitles/EmbeddedCuePacket.swift`).

Base: gorav 3d3be705

The base file: `Sources/GorAVSubtitles/EmbeddedCuePacket.swift`, 184 lines, 9,893 bytes, blob `n/a`, sha256
`f646672fbbd79200925e1a8a0397f5c4226f8aa0a42c4a6b6304d3505354a566`.

This packet carries no diff and no product source. No file here is a patch against the product file, and no
line of the base file is copied into it. The base bytes, the desk's own patch, the five negative arms and the
witness travel in one separate bundle on the private channel; the in2 channel may carry that bundle, and the
1ns channel receives no product source from this desk.

The ask, re-cut at the croupier's measurement: the earlier card was cut against `1351be55`, where this file was 161
lines. At `3d3be705` it is 184 lines, because `964df4ee` ("cues() delegates to cuesChecked, five named refusals")
added `CueDecodeRefusal` at the decode entry. That work named the refusals of `cues()`, not of the ASS packet path:
`parseASS` still answers `[SubtitleCue]?` and returns one `nil` for five different facts, so a caller reading
`CueDecodeRefusal.parserRefused` cannot tell a payload with a stray newline from one with a field count that does not
match. The behaviour is still open, so this is not a duplicate.

Pre-check, as each cut carries one: `grep -rn 'AssPacketRefusal' Sources/GorAVSubtitles` at `3d3be705` answers
nothing, and `parseASS` answers `nil` at the four sites that are refusals - `:107` (Text not last, or repeated),
`:109` (more than one event), `:111` (field count), `:124` (the synthetic document did not re-parse as one cue) - plus,
before the packet path is reached, the decode entry's UTF-8 guard.

Measured at these bytes, and this card claims the measured behaviour rather than the reading the earlier cut took:
the header check at `:105` does not refuse a payload without a usable Format line. The decoder adds the default Format
and parses it, so such a payload comes back parsed, and the card states that instead of expecting a refusal that never
fires. FINDING, product side and not this card's change: the default Format the decoder substitutes is unnamed at these
bytes, so a caller cannot tell a payload that carried its own Format from one that was given the default.

## What the change must do

1. Name the refusal. `EmbeddedCueDecoder.AssPacketRefusal` separates the four packet guards -
   `textFieldNotLastOrRepeated`, `moreThanOneEvent`, `fieldCountMismatch(Int)` (carrying the count it saw) and
   `reparseNotOneCue` - and bytes that are not UTF-8 stay the decode entry's own refusal, `CueDecodeRefusal.notUTF8`.
   A payload without a usable Format line is not one of these: it keeps parsing with the default Format the decoder
   adds, exactly as it does today.
2. `parseASSOutcome(_:) -> Result<[SubtitleCue], AssPacketRefusal>` is the named read: each guard refuses with its
   own case, at the guard that failed rather than by inferring a reason afterwards.
3. `CueDecodeRefusal` gains `.assRefused(AssPacketRefusal)` and `.assAccepted`, and `cuesChecked` reports
   `assRefused` for an ASS packet refusal and `assAccepted` for a payload the ASS path parsed, instead of collapsing
   both into `.parserRefused`. The other codecs keep `.parserRefused`. This adds two cases to a public enum, so the lab
   updates the exhaustive switches over `CueDecodeRefusal` in the tree and says where it did.
4. Keep the shipped reads, with the exception of the doc comment this card corrects: `parseASS(_:) -> [SubtitleCue]?`
   keeps its signature and answers `nil` for a refusal, and `cues(payload:pts:duration:) -> [CueOutputEvent]` keeps
   answering `[]` for a refusal. No caller of either changes behaviour here.

## What it must not break

The guards keep their order and their tests: the Text-field rule, the one-event-per-packet rule and the
field-count rule refuse where they refused, and the synthetic document is still the parser's own input. Nothing
here changes cue times, the slot, the identity or which payload decodes.

## The capture the acceptance measures

The packet carries a synthetic capture of one small protocol, written by the desk, containing no product source:
`files/fixtures/correct.txt` is a correct run. Each `CALL` line is one call: the rules the payload breaks, the guard that
answered, the outcome the named read answered with its case, what the shipped read answered, and what the decode entry
reported. One row is the payload with no usable Format line: it is parsed with the default Format and its decode entry
says `assAccepted`, which is the measured behaviour this card claims. `files/check.py` reads the contract from those lines and runs `files/model/guards.py` over a payload that breaks
two rules, so the guard order is measured against the shipped order rather than declared in a line.

`bash run.sh` measures that synthetic capture. `bash run.sh <capture>` measures a product run instead: a capture file, or a
directory holding exactly one capture this card reads (a file named for `ass-parse`), and the receipt says which file and
which sha256 it measured. An arm is then that same capture with one field edited by `files/mutate.py`, so one run carries
the product's own verdict beside the red evidence for a rule: an arm has to add its own check to the capture's failures and
clear none of them. `files/arms.tsv` says which check each arm breaks, `arm4` empties the capture and has to leave the
whole checker red, and an empty or partial capture leaves the arms red as well.

## What the lab owes

A patch against `EmbeddedCuePacket.swift` on `3d3be705` that adds `AssPacketRefusal`, adds `parseASSOutcome`,
routes `parseASS` through it, adds `.assRefused` to `CueDecodeRefusal` and reports it from `cuesChecked` -
rebasing and naming the new sha256 if these lines have moved - plus an in-module witness the lab writes and runs itself,
the six negative arms in the shape this package uses, and one LEDGER row. The witness is the lab's evidence that each of
the five refusal facts reaches its own case, that a payload without a Format line is parsed with the default, and that
the two-rule payloads are refused by the guard that tests first: it prints `WITNESS CLEAN 5`, and the desk does not
accept a capture without it.

Executable acceptance: the desk runs `bash run.sh`, which reads the synthetic capture or the product capture it is given as its first argument, finds that capture green on every check and each arm red on its own check alone, and prints a receipt with zero failures; the lab's patch lands on the base bytes the card names with its in-module witness green and one LEDGER row.
