# implement-overlay-trace-names-fractional-and-two-edge-overflow

What this image is: the ask and the acceptance for one rig scenario - read a trace of box and screen rects and say which edge
the overlay left and by how much. The packet carries no diff: the desk's reference scenario and the nine negative arms are
one separate bundle on the private channel. The product is NOT_RUN here.

Run it with `bash run.sh`; it needs nothing outside this directory. The run records its command, the sha256 of every input it
read, the environment, its full output and its rc in `files/receipt.txt`. The authoritative rig evidence is a separate
artifact - the rig's own transcript, produced after its push - and the receipt names it rather than standing in for it.

| file | what it is |
| --- | --- |
| `SPEC.md` | the ask, the seven rules, the fixture and the acceptance sentence |
| `files/fixture/rects.tsv` | seven synthetic rows: id, box rect, screen rect - no provenance label |
| `files/fixture/expected.txt` | the seven lines a correct scenario prints |
| `files/fixture/expected-arm1.txt` .. `expected-arm9.txt` | the nine arms as line sets, one file per arm |
| `files/fixture/expected-empty.txt` | a header-only transcript: red on every rule |
| `files/arms.tsv` | arm to the one check it must break |
| `files/check.py` | the eight checks: seven over the rects rows (every row appears once, the edge named, the amount kept, the edge named is one the box leaves, every edge named, the status matching, the boundary inside) and one over the base label |
| `files/claim-fields.txt` | the fields this card's claim names |
| `files/pins.tsv` | the base identity and the bytes of the fixture |
| `files/receipt.txt` | this wrapper's own output for this image, with the command, the input sha256s and the environment |
| `MANIFEST.tsv` | every file above with its bytes and sha256 |
