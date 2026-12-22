# implement-packet-outcome-names-why-no-cue

Project: gorav. Kind: change (one behaviour in `Sources/GorAVSubtitles/EmbeddedCueSession.swift`).

Base: gorav 3d3be705

The base file: `Sources/GorAVSubtitles/EmbeddedCueSession.swift`, 118 lines, 6,245 bytes, blob `5f35410b`, sha256
`6d314aaf3daaef67aced52b4c789f143a6095e8081a60ce45f9bbc38b5b533ae`.

Cut against main `7da0b656e`, pinned at `21f4bb9fd`. The base bytes travel by the private channel and are not in
this packet; `bash run.sh` with `--base FILE` checks the file the lab holds against that sha256 and then runs `git apply --check`
on it.

The ask, from the desk's read of these bytes: `packet(streamIndex:payload:pts:duration:)` answers `[]` for two different
facts - no stream with that index is registered, and a stream that is registered but not selected - and the only trace of
which one happened is a counter a later packet overwrites. This base has no decoder-refusal surface of its own: `cues` on
the selected decoder answers events, so the two facts above are the whole of it.

Pre-check, as each cut carries one: at these bytes `grep -n 'PacketRefusal\|PacketOutcome\|packetOutcome'` answers nothing,
and the shipped `packet` has one answer for both facts. The earlier cut of this card was made against different bytes and its
patch does not apply to these - `git apply --check` stops at line 74 - which is why this cut exists; the base is now named by
its sha256, and the patch is measured against those bytes rather than described as applicable to a version.

## What the change must do

1. Name the refusal. `EmbeddedCueSession.PacketRefusal` separates `unknownStream(Int)` and `unselectedStream(Int)`, each
   carrying the index it was asked for.
2. `packetOutcome(streamIndex:payload:pts:duration:) -> PacketOutcome` is the named read: `.events([CueOutputEvent])` or
   `.refused(PacketRefusal)`, refusing at the guard that failed.
3. Keep the shipped read: `packet(streamIndex:payload:pts:duration:) -> [CueOutputEvent]` keeps its signature, answers the
   same events and answers `[]` for a refusal.
4. Keep the counters counting what they count today: `packetsUnknownStream`, `packetsUnselected`, `packetsSelected` and
   `cuesAppeared`, at the same places.

## What it must not break

The cue identity rule stays: a packet-fed cue still takes its index from that stream's `SubtitlePacketSequencer`, under the
selected slot, with the stream's own `trackContentID`. A refusal does not consume a sequence index.

## The package

`files/card.patch` is the change, one file, and `git apply --check` accepts it on the base bytes named above.
`files/arm1.patch`, `files/arm2.patch` and `files/arm3.patch` are the three negative arms as patches against that post-image.
`files/check.py` reads the patch for the declarations, the delegating shipped read and the four counters, and
`files/arms.tsv` says which check each arm must break. The witness the lab builds in-module is described in the
acceptance below and is not carried here.

## What the lab owes

A patch against those bytes - rebasing and saying so if the bytes have moved, and naming the new sha256 if they have - that
carries the change and the lab's own in-module witness, plus the three negative arms in the shape this package uses and one
LEDGER row.

Executable acceptance: the desk runs `bash run.sh` and its output stands alone - the base's sha256 is the one the card names, `git apply --check` accepts `files/card.patch` on it, each of the three arms applies to the post-image and changes it, and the four text checks are green; the lab's patch lands on those bytes with its in-module witness green and one LEDGER row.
