# implement-packet-outcome-names-why-no-cue

Project: gorav. Kind: change (one behaviour in `Sources/GorAVSubtitles/EmbeddedCueSession.swift`).

Base: gorav 3d3be705

The base file: `Sources/GorAVSubtitles/EmbeddedCueSession.swift`, 118 lines, 6,245 bytes, blob `5f35410b`, sha256
`6d314aaf3daaef67aced52b4c789f143a6095e8081a60ce45f9bbc38b5b533ae`.

This packet carries no diff and no product source. No file here is a patch against the product file, and no line of the
base file is copied into it: the desk measured the overlap at 0 of the base's 96 non-empty lines, and the same measurement
against the product file is what the public-side gate repeats for every cut. The base bytes, the desk's own patch, the
nine negative arms and the witness travel in a separate bundle on the private channel; the in2 channel may carry that
bundle, the 1ns channel receives no product source from this desk.

The ask: `packet(streamIndex:payload:pts:duration:)` answers `[]` for two different facts - no stream with that index is
registered, and a stream that is registered but not selected - and the only trace of which one happened is a counter a
later packet overwrites. This base has no decoder-refusal surface of its own: `cues` on the selected decoder answers
events, so the two facts above are the whole of it.

Pre-check, as each cut carries one: at these bytes `grep -n 'PacketRefusal\|PacketOutcome\|packetOutcome' Sources/GorAVSubtitles`
answers nothing, and the shipped `packet` has one answer for both facts.

## What the change must do

1. Name the refusal. `EmbeddedCueSession.PacketRefusal` separates `unknownStream(Int)` and `unselectedStream(Int)`, each
   carrying the index it was asked for.
2. `packetOutcome(streamIndex:payload:pts:duration:) -> PacketOutcome` is the named read: `.events([CueOutputEvent])` or
   `.refused(PacketRefusal)`, refusing at the guard that failed rather than inferring a reason afterwards.
3. Keep the shipped read: `packet(streamIndex:payload:pts:duration:) -> [CueOutputEvent]` keeps its signature, answers the
   same events and answers `[]` for a refusal.
4. Keep the counters counting what they count today: `packetsUnknownStream`, `packetsUnselected`, `packetsSelected` and
   `cuesAppeared`, at the same places.

## What it must not break

The cue identity rule stays: a packet-fed cue still takes its index from that stream's `SubtitlePacketSequencer`, under the
selected slot, with the stream's own `trackContentID`. A refusal does not consume a sequence index.

## The capture the acceptance measures

The packet carries a synthetic capture of one small protocol, written by the desk, containing no product source:
`files/fixtures/correct.txt` is a correct run. Each `CALL` line is one call: the index asked, whether that stream is
registered and selected, the outcome the named read answered with its reason, what the shipped read answered, and which
counters moved. A `SEQ` line says how many sequence indices the stream consumed. `files/check.py` reads the contract from
those lines.

`bash run.sh` measures that synthetic capture. `bash run.sh <capture>` measures a product run instead: a capture file, or
a directory holding exactly one capture this card reads (a file named for `cue-session`), and the receipt says which file
and which sha256 it measured. An arm is then that same capture with one field edited by `files/mutate.py`, so one run
carries the product's own verdict beside the red evidence for a rule: an arm has to add its own check to the capture's
failures and clear none of them. `files/arms.tsv` says which check each arm breaks, `arm4` empties the capture and has to
leave the whole checker red, and an empty or partial capture leaves the arms red as well.

A product capture prints the cue's track identity in the harness's own spelling - the number the cue carries, `track=2`
for `sub-1` - while the desk's synthetic capture prints the stream id. The rule measured here is the identity, not its
spelling: a served call carries one, one stream keeps the same one across its calls, two streams do not share one, and a
refusal carries none. Measured on the harness capture at `41034ffefa`, a served call that answers no events moves
`packetsSelected` and adds no cues, and a stream that became unselected still resolves to its own id.

## What the lab owes

A patch against those base bytes - rebasing and naming the new sha256 if the bytes have moved - that carries the change, an
in-module witness the lab writes and runs itself, and the nine negative arms in the shape this package uses, plus one
LEDGER row. The witness is the lab's evidence that the refusal state, the counters, the track identity and the consumed
index are what the capture says: it prints `WITNESS CLEAN 5`, one line per fact, and the desk does not accept a capture
without it.

Executable acceptance: the desk runs `bash run.sh`, which reads the synthetic capture or the product capture it is given as its first argument, finds that capture green on every check and each arm red on its own check alone, and prints a receipt with zero failures; the lab's patch lands on the base bytes the card names, its own in-module witness prints `WITNESS CLEAN 5`, and one LEDGER row lands with it.
