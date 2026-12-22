# implement-packet-outcome-names-why-no-cue

What this image is: `files/card.patch` is the change to `Sources/GorAVSubtitles/EmbeddedCueSession.swift` at gorav
`3d3be705` (sha256 `6d314aaf...`, 118 lines, 6,245 bytes), and the three arms are patches against that post-image. The base
bytes are not in this packet: they travel by the private channel, and `bash run.sh --base FILE` measures the file the lab
holds against the sha256 the card names before it applies anything. The product is NOT_RUN here.

Run it with `bash run.sh --base FILE` (or `bash run.sh` for the text checks alone, which prints the skip line).

| file | what it is |
| --- | --- |
| `SPEC.md` | the base identity, the change, the acceptance and the sentence |
| `files/card.patch` | the change, applicable to the named base bytes |
| `files/arm1.patch` `arm2.patch` `arm3.patch` | the three negative arms against the post-image |
| `files/arms.tsv` | arm to the check it must break |
| `files/check.py` | the four text checks over the patch |
| `files/claim-fields.txt` | the fields this card's claim names |
| `files/pins.tsv` | the base identity and the patch bytes |
| `MANIFEST.tsv` | every file above with its bytes and sha256 |
