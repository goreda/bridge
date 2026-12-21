# implement-termination-reason-snapshots-its-exit-decision

What this image is: `files/slices` is the carried baseline, the NOT_RUN side of this card - it is the file the lab measured
and the file the four checks are red on; `files/candidate` is the changed candidate, the desk's reference that turns the four
checks green; `files/fixture/arm1` and `files/fixture/arm2` are that candidate with one property removed each. No product tree
was read to build this package: the desk carries the slice it holds, and `files/pins.tsv` states where the bytes came from and
which corrected pin the patch lands on.

Run it with `bash run.sh`. It prints one `CHECK` line per check for the candidate, then the baseline's count of failed
checks, then one `REVERSE` line per arm, then `RECEIPT ... checks=4 fail=0`.

| file | what it is |
| --- | --- |
| `SPEC.md` | the change the card asks for and the acceptance sentence |
| `files/check.py` | the four checks, read off the Swift file it is given |
| `files/slices/` | the carried baseline, 284 lines at 4b651d8d |
| `files/candidate/` | the desk's reference candidate |
| `files/fixture/arm1/` | the candidate minus the guard inside the locked decision |
| `files/fixture/arm2/` | the candidate with the counts sampled under a second lock |
| `files/arms.tsv` | arm to the check it must break |
| `files/claim-fields.txt` | the fields this card's claim names |
| `files/pins.tsv` | source, bytes and sha256 of each carried file |
| `MANIFEST.tsv` | every file above with its bytes and sha256 |
