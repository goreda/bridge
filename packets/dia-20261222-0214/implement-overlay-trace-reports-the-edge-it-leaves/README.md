# implement-overlay-trace-reports-the-edge-it-leaves

What this image is: `files/checker/overlay-trace.py` is the desk's reference rig scenario - it reads a trace of box and
screen rects and says which edge the box left and by how much; `files/fixture/traces.tsv` is the desk's fixture slice, five rows from
the desk's own measurements (the 0039 zoom rail that leaves the top by 270, the centred rail, a PiP exit past the right edge,
a windowed restore past the bottom, and a frame touching the right edge exactly). The product is NOT_RUN.

Run it with `bash run.sh`. It runs the checker over the trace, prints one `PASS`/`FAIL` line per check, the two text checks,
one `REVERSE` line per arm, then `RECEIPT ... fail=0`.

| file | what it is |
| --- | --- |
| `SPEC.md` | the ask, the three rules, the package and the acceptance sentence |
| `files/checker/overlay-trace.py` | the desk's reference scenario |
| `files/fixture/traces.tsv` | five rows, rects only, each labelled with its source |
| `files/arm1/` | the edge name is dropped |
| `files/arm2/` | a touching boundary counts as outside |
| `files/arm3/` | only the top edge is checked |
| `files/arms.tsv` | arm to the check it must break |
| `files/check.py` | the two text checks |
| `files/claim-fields.txt` | the fields this card's claim names |
| `files/pins.tsv` | source, bytes and sha256 of the carried trace and checker |
| `MANIFEST.tsv` | every file above with its bytes and sha256 |
