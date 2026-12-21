# implement-srt-missing-end-is-not-a-bad-timestamp

What this image is: `files/slices/SRTParser.swift` is the file the tree carries, the NOT_RUN side of this card - the witness
prints its `badTimestamp` answer for a timing line with no end field; `files/candidate/SRTParser.swift` is the changed
candidate, the desk's reference that answers `badTimingLine` instead; `files/fixture/arm1`, `arm2` and `arm3` are that
candidate with one property removed each. The product is NOT_RUN; the witness is compiled source behaviour, not a product run.

Run it with `bash run.sh`. It compiles the witness against the candidate and prints four `PASS`/`FAIL` lines, prints the two
text checks, then the base's counts, then one `REVERSE` line per arm, then `RECEIPT ... fail=0`.

| file | what it is |
| --- | --- |
| `SPEC.md` | the change the card asks for, the pre-check and the acceptance sentence |
| `files/witness/main.swift` | the four witnesses, compiled against whichever `SRTParser.swift` it is given |
| `files/witness/SubtitleCue.swift` | the stub cue the parser needs to compile |
| `files/check.py` | the two text checks, read off the `SRTParser.swift` it is given |
| `files/slices/` | the carried file, 109 lines |
| `files/candidate/` | the desk's reference candidate |
| `files/fixture/arm1/` | detection kept, refused as `badTimestamp` |
| `files/fixture/arm2/` | the `?? ""` default kept |
| `files/fixture/arm3/` | any line with a coordinate tail refused |
| `files/arms.tsv` | arm to the check it must break |
| `files/claim-fields.txt` | the fields this card's claim names |
| `files/pins.tsv` | source, bytes and sha256 of each carried file |
| `MANIFEST.tsv` | every file above with its bytes and sha256 |
