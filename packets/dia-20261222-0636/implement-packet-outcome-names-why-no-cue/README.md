# implement-packet-outcome-names-why-no-cue

What this image is: the change that gives `EmbeddedCueSession.packet` a named refusal - `PacketOutcome.refused(PacketRefusal)`
with `unknownStream`, `unselectedStream` and `decoder(CueDecodeRefusal)` - while the shipped read keeps its signature, its
events and its `[]`. The packet carries the patch, the three arm patches, the witness and the manifest; the base and candidate
bytes travel by private channel.

Run it with `bash run.sh`. It prints one `TEXT CHECK` line per check, one `PASS` line for the patch shape, then
`RECEIPT ... fail=0`.

| file | what it is |
| --- | --- |
| `SPEC.md` | the ask, the four rules, the package and the acceptance sentence |
| `files/card.patch` | the change, one file, applicable to `3d3be705` |
| `files/arm1.patch` | an unknown stream answers as unselected |
| `files/arm2.patch` | the unselected counter stops counting |
| `files/arm3.patch` | the shipped read answers `[]` for events too |
| `files/witness/main.swift` | the in-module witness (eight checks) |
| `files/arms.tsv` | arm to the check it must break |
| `files/check.py` | the patch checks |
| `files/claim-fields.txt` | the fields this card's claim names |
| `files/pins.tsv` | source, bytes and sha256 of each carried file |
| `MANIFEST.tsv` | every file above with its bytes and sha256 |
