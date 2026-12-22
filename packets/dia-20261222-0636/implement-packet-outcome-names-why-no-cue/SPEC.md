# implement-packet-outcome-names-why-no-cue

Project: gorav. Kind: change (one behaviour in the embedded cue session's packet path).

Base: gorav 3d3be705

Base bytes: sha256 `6d314aaf3daaef67aced52b4c789f143a6095e8081a60ce45f9bbc38b5b533ae`. That digest is the identity this card is held to: the bridge cannot verify a gorav
commit, so the card does not ask it to - the private bundle carries these exact bytes and `git apply --check` runs on them.

This packet carries no diff and no source from the tree this card is cut against. No file here is a patch against the base
file, and no line of it is copied into this packet. The base material, the desk's own patch, the twelve negative arms and
the witness travel in a separate bundle on the private channel; the in2 channel may carry that bundle, the 1ns channel
receives no file from that tree out of this desk.

The ask: `packet(streamIndex:payload:pts:duration:)` answers `[]` for two different facts - no stream with that index is
registered, and a stream that is registered but not selected - and the only trace of which one happened is a counter a
later packet overwrites. This base has no decoder-refusal surface of its own: `cues` on the selected decoder answers
events, so the two facts above are the whole of it.


## What the change must do

1. Name the refusal. `EmbeddedCueSession.PacketRefusal` separates `unknownStream(Int)` and `unselectedStream(Int)`, each
   carrying the index it was asked for.
2. `packetOutcome(streamIndex:payload:pts:duration:) -> PacketOutcome` is the named read: `.events([CueOutputEvent])` or
   `.refused(PacketRefusal)`, refusing at the guard that failed rather than inferring a reason afterwards.
3. Keep the shipped read: `packet(streamIndex:payload:pts:duration:) -> [CueOutputEvent]` keeps its signature, answers the
   same events and answers `[]` for a refusal.
4. The card changes no counter: `packetsUnknownStream`, `packetsUnselected`, `packetsSelected` and
   `cuesAppeared` keep their names and their places, and the acceptance's synthetic capture is the measure of
   what each counts.

## What it must not break

The cue identity rule stays: a packet-fed cue still takes its index from that stream's `SubtitlePacketSequencer`, under the
selected slot, with the stream's own `trackContentID`. A refusal does not consume a sequence index.

## The capture the acceptance measures

The packet carries a synthetic capture of one small protocol, written by the desk, containing no file from that tree:
`files/fixtures/correct.txt` is a correct run. A `STREAM` line declares the identity one registered stream's cues carry
(protocol `/3`): a served call's track is held to the declaration for the stream it resolved to, and this card's own
synthetic capture is held to the mapping the card declares - `sub-0` carries `1` and `sub-1` carries `2` - so an identity
that agrees with itself but not with the card is red as well. A `/2` capture carries no `STREAM` line, and this rule is
then red on it: `capture-cue-session-48c31ab4` is a `/2` capture, so that one rule is red there until a `/3` capture is
taken. Each `CALL` line is one call: the index asked, whether that stream is
registered and selected, the outcome the named read answered with its reason, what the shipped read answered, and which
counters moved. A `SEQ` line says how many sequence indices the stream consumed. `files/check.py` reads the contract from
those lines.

`bash run.sh` measures that synthetic capture. `bash run.sh <capture>` measures another capture instead: a capture file,
or a directory holding exactly one capture this card reads (a file named for `cue-session`), and the receipt says which
file and which sha256 it measured. An arm is then that same capture with one field edited by `files/mutate.py`, so one run
carries that capture's own verdict beside the red evidence for a rule: an arm has to add its own check to the capture's
failures and clear none of them. `files/arms.tsv` says which check each arm breaks, `arm4` empties the capture and has to
leave the whole checker red, and an empty or partial capture leaves the arms red as well.

A capture may print the cue's track identity in its own spelling - the number the cue carries rather than the stream id -
while the desk's synthetic capture prints the stream id. The rule this card holds to is the identity, not its spelling: a
served call carries one, one stream keeps the same one across its calls, two streams do not share one, and a refusal
carries none. The card holds as well that a served call which answers no events moves `packetsSelected` and adds no cues,
and that a stream that became unselected resolves to its own id.

## What the lab owes

A patch against those base bytes - rebasing and naming the new sha256 if the bytes have moved - that carries the change, an
in-module witness the lab writes and runs itself, and the twelve negative arms in the shape this package uses, plus one
LEDGER row. The witness is the lab's evidence that the refusal state, the counters, the track identity and the consumed
index are what the capture says: it prints `WITNESS CLEAN 5`, one line per fact, and the desk does not accept a capture
without it.

Executable acceptance: the desk runs `bash run.sh`, which reads the synthetic capture or the capture it is given as its first argument, finds that capture green on every check and each arm red on its own check alone, and prints a receipt with zero failures; the lab's patch lands on the base bytes the card names, its own in-module witness prints `WITNESS CLEAN 5`, and one LEDGER row lands with it.
