# implement-overlay-trace-names-fractional-and-two-edge-overflow

What this image is: the ask and the acceptance for one rig scenario - read a trace of box and screen rects and say which edge
the overlay left and by how much. The packet carries no diff: the desk's reference scenario and the three negative arms are
one separate bundle on the private channel. The product is NOT_RUN here.

Run it with `bash run.sh`; it needs nothing outside this directory.

| file | what it is |
| --- | --- |
| `SPEC.md` | the ask, the four rules, the fixture and the acceptance sentence |
| `files/fixture/rects.tsv` | seven synthetic rows: id, box rect, screen rect - no provenance label |
| `files/fixture/expected.txt` | the seven lines a correct scenario prints |
| `files/fixture/expected-arm1.txt` .. `expected-arm7.txt` | the seven arms as line sets |
| `files/fixture/expected-empty.txt` | a header-only transcript: red on every rule |
| `files/arms.tsv` | arm to the one check it must break |
| `files/check.py` | the six checks: it recomputes the overflow from the rects |
| `files/claim-fields.txt` | the fields this card's claim names |
| `files/pins.tsv` | the base identity and the bytes of the fixture |
| `MANIFEST.tsv` | every file above with its bytes and sha256 |
