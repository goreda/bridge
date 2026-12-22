# implement-colour-refusal-names-its-cause

What this image is: `files/candidate/ASSParserColour.swift` is the shipped colour parser of `ASSParser.swift` (gorav
`4b651d8d`, lines 357-371) with one behaviour added - a colour that cannot be read answers a `ColourOutcome.refused` that
names its cause instead of a bare `nil`. The shipped read `parseColour` keeps its signature and still answers `nil`, so no
caller changes. `files/witness/main.swift` is the seven-case witness the lab builds; `files/fixture/arm1..arm3` are the
three negative arms.

Run it with `bash run.sh`. It prints one `TEXT CHECK` line per check, one `REVERSE` line per arm, then `RECEIPT ... fail=0`.

| file | what it is |
| --- | --- |
| `SPEC.md` | the ask, the three rules, the package and the acceptance sentence |
| `files/candidate/ASSParserColour.swift` | the candidate: shipped parse, named refusals |
| `files/witness/main.swift` | the seven-case witness (pure logic, no AppKit) |
| `files/fixture/arm1/` | every refusal collapses to one case |
| `files/fixture/arm2/` | the shipped read answers a value where it used to refuse |
| `files/fixture/arm3/` | the accepted value loses its alpha |
| `files/arms.tsv` | arm to the check it must break |
| `files/check.py` | the three text checks |
| `files/claim-fields.txt` | the fields this card's claim names |
| `files/pins.tsv` | source, bytes and sha256 of each carried file |
| `MANIFEST.tsv` | every file above with its bytes and sha256 |
