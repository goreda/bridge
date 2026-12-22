# implement-ass-packet-refusals-name-their-guard

Project: gorav. Kind: change (one behaviour in the ASS packet path).

Base: gorav 3d3be705

Base bytes: sha256 `f646672fbbd79200925e1a8a0397f5c4226f8aa0a42c4a6b6304d3505354a566`. That digest is the identity this card is held to: the bridge cannot verify a gorav
commit, so the card does not ask it to - the private bundle carries these exact bytes and `git apply --check` runs on them.

This packet carries no diff and no source from the tree this card is cut against. No file here is a patch against the
base file, and no line of it is copied into this packet. The base material, the desk's own patch, the five negative arms and the
witness travel in one separate bundle on the private channel; the in2 channel may carry that bundle, and the
1ns channel receives no file from that tree out of this desk.

The ask: `parseASS` answers `[SubtitleCue]?` and returns one `nil` for five different facts, so a caller reading
`CueDecodeRefusal.parserRefused` cannot tell a payload with a stray newline from one with a field count that does not
match. This card holds that the ASS packet path has no refusal surface of its own, and that the refusals named
elsewhere in the decode entry do not cover it. The card holds the behaviour is still open, so it is not a duplicate.


This card holds that a payload without a usable Format line is not refused: the decoder adds the default Format and
parses it, so such a payload comes back parsed. The card states that instead of expecting a refusal that never fires. Whether the substituted Format is named is a separate question, not this
card's change, and it travels on the private channel rather than here.

## What the change must do

1. Name the refusal. `EmbeddedCueDecoder.AssPacketRefusal` separates the four packet guards -
   `textFieldNotLastOrRepeated`, `moreThanOneEvent`, `fieldCountMismatch(Int)` (carrying the count it saw) and
   `reparseNotOneCue` - and bytes that are not UTF-8 stay the decode entry's own refusal, `CueDecodeRefusal.notUTF8`.
   A payload without a usable Format line is not one of these: it keeps parsing with the default Format the decoder
   adds, and the acceptance's synthetic capture is the measure of that default.
2. `parseASSOutcome(_:) -> Result<[SubtitleCue], AssPacketRefusal>` is the named read: each guard refuses with its
   own case, at the guard that failed rather than by inferring a reason afterwards.
3. `CueDecodeRefusal` gains `.assRefused(AssPacketRefusal)` and `.assAccepted`, and `cuesChecked` reports
   `assRefused` for an ASS packet refusal and `assAccepted` for a payload the ASS path parsed, instead of collapsing
   both into `.parserRefused`. The other codecs keep `.parserRefused`. This adds two cases to a public enum, so the lab
   updates the exhaustive switches over `CueDecodeRefusal` in the tree and says where it did.
4. Keep the shipped reads: `parseASS(_:) -> [SubtitleCue]?` keeps its signature and answers `nil` for a refusal, and
   `cues(payload:pts:duration:) -> [CueOutputEvent]` keeps answering `[]` for a refusal. No caller of either changes
   behaviour here.

## What it must not break

The guards keep their order and their tests: the Text-field rule, the one-event-per-packet rule and the
field-count rule refuse where they refused, and the synthetic document is still the parser's own input. Nothing
here changes cue times, the slot, the identity or which payload decodes.

## The capture the acceptance measures

The packet carries a synthetic capture of one small protocol, written by the desk, containing no file from that tree.
A payload the field-count guard refused carries its own evidence (protocol `/3`): a `PAYLOAD row=<n> text=<fields>` line
and a `FIELDS row=<n> count=<n>` line, keyed by the call's ordinal. `fields` is the comma-separated fields in the payload,
and the guard's reported count must equal that number: a payload of ten fields beside a guard that reported three is red,
and so is a payload of three beside a guard that reported ten. A category is covered by a row whose guard is the one
that answers it, so a copy of another row covers nothing new; and each case carries its own argument and no other - the
guards that take none carry none, and the counting guard carries one number. `fired` and `reason` answer the raw case, each held by its own rule;
the decode entry's `assRefused(..)` wrapper belongs to `checked` alone, whose only unwrapped value is `notUTF8`. The checker counts the payload itself and holds the
declared count, the guard's report, the named read's answer and the decode entry's report to that number; a capture that
carries no payload for such a call cannot measure that rule. A capture that carries fewer categories than this card
names - the five rule categories, the payload with no usable Format line and a clean one - is insufficient for this
acceptance: the card cannot measure it, and it says so instead of reading green on the rules the capture did not have
to test.
`files/fixtures/correct.txt` is a correct run. Each `CALL` line is one call: the rules the payload breaks, the guard that
answered, the outcome the named read answered with its case, what the shipped read answered, and what the decode entry
reported. One row is the payload with no usable Format line: it is parsed with the default Format and its decode entry
says `assAccepted`, which is what this card holds. `files/check.py` reads the contract from those lines and runs `files/model/guards.py` over a payload that breaks
two rules, so the guard order is held as this card states it rather than declared in a line.

`bash run.sh` measures that synthetic capture. `bash run.sh <capture>` measures another capture instead: a capture file, or a
directory holding exactly one capture this card reads (a file named for `ass-parse`), and the receipt says which file and
which sha256 it measured. An arm is then that same capture with one field edited by `files/mutate.py`, so one run carries
that capture's own verdict beside the red evidence for a rule: an arm has to add its own check to the capture's failures and
clear none of them. `files/arms.tsv` says which check each arm breaks, `arm4` empties the capture and has to leave the
whole checker red, and an empty or partial capture leaves the arms red as well.

## What the lab owes

A patch against the base bytes at `3d3be705` that adds `AssPacketRefusal`, adds `parseASSOutcome`, routes `parseASS`
through it, adds `.assRefused` to `CueDecodeRefusal` and reports it from `cuesChecked` - rebasing and naming the new
sha256 if the base bytes have moved - plus an in-module witness the lab writes and runs itself,
the nineteen negative arms in the shape this package uses, and one LEDGER row. The witness is the lab's evidence that each of
the five refusal facts reaches its own case, that a payload without a Format line is parsed with the default, and that
the two-rule payloads are refused by the guard that tests first: it prints `WITNESS CLEAN 5`, and the desk does not
accept a capture without it.

Executable acceptance: the desk runs `bash run.sh`, which reads the synthetic capture or the capture it is given as its first argument, finds that capture green on every check and each arm red on its own check alone, and prints a receipt with zero failures; the lab's patch lands on the base bytes the card names with its in-module witness green and one LEDGER row.
