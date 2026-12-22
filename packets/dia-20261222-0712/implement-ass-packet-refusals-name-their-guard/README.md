# implement-ass-packet-refusals-name-their-guard

What this image is: `files/card.patch` is the change that gives the ASS packet path a named refusal (`AssPacketRefusal` plus `CueDecodeRefusal.assRefused`) while `parseASS` keeps its `nil` and `cues` keeps its `[]`. The packet carries the patch, the three arm patches, the witness and the manifest; base and candidate bytes travel by private channel.

Run it with `bash run.sh`. It prints one `TEXT CHECK` line per check, two `PASS` lines for the patch shape, then `RECEIPT ... fail=0`.

| file | what it is |
| --- | --- |
| `SPEC.md` | the ask, the rules, the package and the acceptance sentence |
| `files/card.patch` | the change, one file, applicable to `gorav 3d3be705` |
| `files/arm1.patch` | `reparseNotOneCue` collapses into the header case |
| `files/arm2.patch` | the shipped read answers `[]` where it used to answer `nil` |
| `files/arm3.patch` | the one-event guard stops guarding the newline |
| `files/witness/main.swift` | the in-module witness (six checks) |
| `files/arms.tsv` | arm to the check it must break |
| `files/check.py` | the patch checks |
| `files/claim-fields.txt` | the fields this card's claim names |
| `files/pins.tsv` | source, bytes and sha256 of each carried file |
| `MANIFEST.tsv` | every file above with its bytes and sha256 |
