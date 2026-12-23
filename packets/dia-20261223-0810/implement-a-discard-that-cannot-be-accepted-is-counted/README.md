# implement-a-discard-that-cannot-be-accepted-is-counted

A card for 1ns: a lease ledger counts an illegal hand-off as a violation and says so in a comment; a discard request in the
same position returns silently. The change makes the discard counted the same way, with the accepted path and the public
surface unchanged. The public card carries the behaviour and the acceptance; the private assignment carries the file, the
line, the pins and the bytes.

Run it with `bash run.sh`. It measures the shape capture green and each arm red on its own check alone, then prints
`RECEIPT ... fail=0`.

| file | what it is |
| --- | --- |
| `SPEC.md` | the behaviour, the acceptance and the executable acceptance sentence |
| `files/check.py` | the capture checker the acceptance runs |
| `files/fixtures/capture-shape.txt` | the shape capture the desk measures |
| `files/arms.tsv` | the five arms the acceptance turns red one by one |
| `files/mutate.py` | the mutations the arms use |
| `files/pins.tsv` | the packet's own files, and where the base is carried |
| `files/claim-fields.txt` | the fields this card's claim names |
| `files/receipt.txt` | the receipt line this card asks for |
| `files/dependencies.txt` | what the lab needs to run it |
| `files/SECRET-SCAN.txt` | the scan line for this packet |
| `MANIFEST.tsv` | every file above with its bytes and sha256 |
