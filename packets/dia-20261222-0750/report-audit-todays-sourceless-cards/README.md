# report-audit-todays-sourceless-cards

What this image is: an audit card, not a product card. `files/cards.tsv` names the four cards cut today whose packets carry no
product source, and `files/check.py` states the four questions the audit answers - executable over four synthetic mini-cards
(`bad-arm`, `claim-mismatch`, `tautology`, `honest`), so the questions can be checked without reading product code. The lab
returns its own audit of the four real cards: one `PASS`/`FAIL` line with a reason per card, plus a go/no-go verdict.

Run it with `bash run.sh`. It prints the audit's own lines, one `PASS`/`FAIL` per check, then `RECEIPT ... fail=0`.

| file | what it is |
| --- | --- |
| `SPEC.md` | the ask, the four questions, the answer shape and the acceptance sentence |
| `files/cards.tsv` | the four cards, their packets and products |
| `files/check.py` | the four questions, executable over synthetic mini-cards |
| `files/fixture/bad-arm/` | an arm that does not turn its own check red |
| `files/fixture/claim-mismatch/` | a check that asserts a different claim than the SPEC |
| `files/fixture/tautology/` | a check that passes whatever the card says |
| `files/fixture/honest/` | a control card the audit must pass |
| `files/claim-fields.txt` | the fields this card's claim names |
| `files/pins.tsv` | source, bytes and sha256 of each carried file |
| `MANIFEST.tsv` | every file above with its bytes and sha256 |
