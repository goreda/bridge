# implement-termination-reason-snapshots-its-exit-decision

What this image is: `files/slices` is the file gorav `ed616158` carries, the NOT_RUN side of this card - it is the file the two
checks are red on; `files/candidate` is the changed candidate, the desk's reference that turns both checks green;
`files/fixture/arm1` and `files/fixture/arm2` are that candidate with one property removed each. Two of the four properties the
first cut asked for are already in this base and are out of scope; `SPEC.md` names them with their lines.

Run it with `bash run.sh`. It prints one `CHECK` line per check for the candidate, then the baseline's count of failed checks,
then one `REVERSE` line per arm, then `RECEIPT ... checks=2 fail=0`.

| file | what it is |
| --- | --- |
| `SPEC.md` | the change the card asks for, the two properties already green, and the acceptance sentence |
| `files/check.py` | the two checks, read off the Swift file it is given |
| `files/slices/` | the file gorav ed616158 carries, 299 lines, 14553 bytes |
| `files/candidate/` | the desk's reference candidate |
| `files/fixture/arm1/` | the candidate minus the guard inside the locked decision |
| `files/fixture/arm2/` | the candidate with the counts sampled under a second lock |
| `files/arms.tsv` | arm to the check it must break |
| `files/claim-fields.txt` | the fields this card's claim names |
| `files/pins.tsv` | source, bytes and sha256 of each carried file |
| `MANIFEST.tsv` | every file above with its bytes and sha256 |
