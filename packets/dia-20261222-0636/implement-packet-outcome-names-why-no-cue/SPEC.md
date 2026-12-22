# implement-packet-outcome-names-why-no-cue

Project: gorav. Kind: change (one behaviour in `Sources/GorAVSubtitles/EmbeddedCueSession.swift`).

Base: gorav 3d3be705

The ask, from the desk's read of the tip: `packet(streamIndex:payload:pts:duration:)` answers `[]` for three different facts -
no stream with that index, a registered stream that is not selected, and a selected packet the decoder refused. The session
keeps the distinction only in mutable counters and in `lastRefusal`, so a caller that wants to know why a packet produced no
cue has to read state a later packet overwrites. `cuesChecked` already names the decoder's reasons; the session's own two
refusals are the ones still unnamed.

Pre-check, as each cut carries one: `grep -rn 'PacketRefusal\|PacketOutcome\|packetOutcome' Sources/GorAVSubtitles` at
`3d3be705` answers nothing, and `packet` has one answer for the three facts.

base and candidate bytes travel by private channel; the packet carries the patch, the witness and the manifest only.

## What the change must do

1. Name the refusal. `EmbeddedCueSession.PacketRefusal` separates `unknownStream(Int)`, `unselectedStream(Int)` and
   `decoder(EmbeddedCueDecoder.CueDecodeRefusal)`, the last carrying the decoder's own reason.
2. `packetOutcome(streamIndex:payload:pts:duration:) -> PacketOutcome` is the named read: `.events([CueOutputEvent])` or
   `.refused(PacketRefusal)`, refusing at the guard that failed.
3. Keep the shipped read: `packet(streamIndex:payload:pts:duration:) -> [CueOutputEvent]` keeps its signature, answers the
   same events and answers `[]` for a refusal.
4. Keep the counters and `lastRefusal` counting what they count today, including `packetsSelected` on a selected packet and
   `cuesAppeared` on the events it returns.

## What it must not break

The cue identity rule stays: a packet-fed cue still takes its index from that stream's `SubtitlePacketSequencer`, under the
selected slot, with the stream's own `trackContentID`. A refusal does not consume a sequence index.

## The package

`files/card.patch` is the change, one file, applicable to `3d3be705`. `files/arm1.patch`, `files/arm2.patch` and
`files/arm3.patch` are the three negative arms as patches against that post-image. `files/witness/main.swift` is the in-module
witness: an unknown stream names itself and is counted, a registered but unselected stream names itself and is counted, a
decoder refusal carries the decoder's reason and lands in `lastRefusal`, and a good packet answers its events with the shipped
read returning the same count. `files/check.py` reads the patches, never product source, and `files/arms.tsv` says which check
each arm must break.

## What the lab owes

A patch against `EmbeddedCueSession.swift` on `3d3be705` that adds `PacketRefusal` and `PacketOutcome`, adds `packetOutcome`,
and routes `packet` through it without changing its signature or its answers - rebasing and saying so if these lines have
moved - plus a witness target the lab builds and runs in-module, the three negative arms in the shape this package uses, and
one LEDGER row.

Executable acceptance: the desk runs `bash run.sh` here and its output stands alone - the patch checks are green and each arm patch drops the line its own check reads; the lab builds and runs `files/witness/main.swift` in-module and prints `WITNESS CLEAN 8`; the patch lands on `3d3be705` with its LEDGER row, and the tree's own suite stays green.
