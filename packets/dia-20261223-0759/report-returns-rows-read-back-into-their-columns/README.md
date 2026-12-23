# report-returns-rows-read-back-into-their-columns

What this image is: a reading card, not a product card. 45 rows in the two RETURNS files were written under the nine-column header and
carry a different cell count - 23 read wide because a cell holds a quoted lab line with pipes in it, 22 are one cell short because the
state cell was skipped. `files/rows.tsv` names them by file and line; `files/check.py` states the classification rule executable over
five synthetic mini-rows, so the rule is testable without the record's bytes. The lab returns its own reading of the 45 real rows: one
line each with the card, the reading and a state word.

Run it with `bash run.sh`. It prints one `PASS`/`FAIL` per check, then `RECEIPT ... fail=0`.

| file | what it is |
| --- | --- |
| `SPEC.md` | the ask, the four questions per row, the answer shape and the acceptance sentence |
| `files/rows.tsv` | the 45 rows: file, line, card, row date, cells, header cells, class |
| `files/check.py` | the classification rule, executable over five synthetic mini-rows |
| `files/claim-fields.txt` | the fields this card's claim names |
| `files/pins.tsv` | source, bytes and sha256 of each carried file |
| `MANIFEST.tsv` | every file above with its bytes and sha256 |
