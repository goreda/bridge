# implement-typecheck-gate-temiz-means-the-compiler-said-nothing

What this image is: `files/card.patch` is the change to `swift-check/swift-typecheck-gate.sh` at `d69a0b53` (sha256
`88a15228...`, 63 lines, 1,915 bytes), the three arms are patches against that post-image, and the five captures the rules
are stated over are in `files/fixture/`. `TEMIZ` here means the compiler said nothing at all: a zero exit status and an
empty output. The base bytes are not in this packet; `bash run.sh --base FILE` measures the file the lab holds against the
sha256 the card names before it applies anything. The product is NOT_RUN.

| file | what it is |
| --- | --- |
| `SPEC.md` | the base identity, the meaning of `TEMIZ`, the five rules and the acceptance sentence |
| `files/card.patch` | the change, applicable to the named base bytes |
| `files/arm1.patch` `arm2.patch` `arm3.patch` | the three negative arms against the post-image |
| `files/fixture/` | five captures: empty, warning only, located error, unlocated error, progress only |
| `files/arms.tsv` | arm to the check it must break |
| `files/check.py` | the five text checks over the patch |
| `files/claim-fields.txt` | the fields this card's claim names |
| `files/pins.tsv` | the base gate's identity and the patch bytes |
| `MANIFEST.tsv` | every file above with its bytes and sha256 |
