# implement-overlay-trace-real-rows-from-the-owner-diag

What this image is: `files/checker/overlay-trace.py` is the desk's reference check - it reads an overlay rect and a window
rect per row and says which edge the overlay left and by how much; `files/trace/gor-diag-rects.tsv` is **seven real rows**
taken from the owner's diag log, each naming its source line in the trace's own `what` column. The rects, the mode, the
fullscreen flag and the zoom are copied as the log prints them; the player id, the tick and the `why=` field are dropped.
The product is NOT_RUN.

Run it with `bash run.sh`. It runs the check over the trace, prints one `PASS`/`FAIL` line per check, the two text checks,
one `REVERSE` line per arm, then `RECEIPT ... fail=0`.

| file | what it is |
| --- | --- |
| `SPEC.md` | the ask, the three rules, the package and the acceptance sentence |
| `files/checker/overlay-trace.py` | the desk's reference check |
| `files/trace/gor-diag-rects.tsv` | seven real rows from the diag log, overlay and window |
| `files/arm1/` | the edge name is dropped |
| `files/arm2/` | a boundary the overlay only touches counts as outside |
| `files/arm3/` | only the top edge is checked |
| `files/arms.tsv` | arm to the check it must break |
| `files/check.py` | the two text checks |
| `files/claim-fields.txt` | the fields this card's claim names |
| `files/pins.tsv` | source, bytes and sha256 of the carried trace and checker |
| `MANIFEST.tsv` | every file above with its bytes and sha256 |
