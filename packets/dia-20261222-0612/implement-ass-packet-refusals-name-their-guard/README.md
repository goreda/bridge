# implement-ass-packet-refusals-name-their-guard

What this image is: `files/candidate/EmbeddedCuePacket.swift` is `Sources/GorAVSubtitles/EmbeddedCuePacket.swift` at gorav main
`3d3be705` (184 lines, sha256 f646672f...) with one behaviour added - the ASS packet path answers
`CueDecodeRefusal.assRefused(AssPacketRefusal)` naming the guard that refused it, instead of the single `.parserRefused` that
today stands for six different facts. The shipped reads `parseASS` and `cues` keep their signatures and their `nil` / `[]`.
`files/witness/main.swift` is the in-module witness the lab builds; `files/fixture/arm1..arm3` are the three negative arms.

Run it with `bash run.sh`. It prints one `TEXT CHECK` line per check, one `REVERSE` line per arm, then `RECEIPT ... fail=0`.

| file | what it is |
| --- | --- |
| `SPEC.md` | the ask, the four rules, the package and the acceptance sentence |
| `files/candidate/EmbeddedCuePacket.swift` | the candidate: the tip file with the named ASS refusals |
| `files/witness/main.swift` | the in-module witness (six assertions) |
| `files/fixture/arm1/` | `reparseNotOneCue` collapses into the header case |
| `files/fixture/arm2/` | the shipped read answers `[]` where it used to answer `nil` |
| `files/fixture/arm3/` | the one-event guard stops guarding the newline |
| `files/arms.tsv` | arm to the check it must break |
| `files/check.py` | the three text checks |
| `files/claim-fields.txt` | the fields this card's claim names |
| `files/pins.tsv` | source, bytes and sha256 of each carried file |
| `MANIFEST.tsv` | every file above with its bytes and sha256 |
