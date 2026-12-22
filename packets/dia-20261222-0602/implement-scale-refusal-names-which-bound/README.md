# implement-scale-refusal-names-which-bound

What this image is: `files/candidate/SubtitleTypographyScale.swift` is the shipped subtitle scale of `SubtitleTypography.swift`
(gorav `4b651d8d`) with one behaviour added - a scale the module cannot accept answers `ScaleOutcome.refused` naming which
bound refused it (non-finite input, non-finite target, below the minimum, above the maximum) instead of a bare `nil`. The
shipped read `adjustedScale` keeps its signature and still answers `nil`. `files/witness/main.swift` is the eight-check
witness the lab builds; `files/fixture/arm1..arm3` are the three negative arms.

Run it with `bash run.sh`. It prints one `TEXT CHECK` line per check, one `REVERSE` line per arm, then `RECEIPT ... fail=0`.

| file | what it is |
| --- | --- |
| `SPEC.md` | the ask, the four rules, the package and the acceptance sentence |
| `files/candidate/SubtitleTypographyScale.swift` | the candidate: shipped constants and arithmetic, named refusals |
| `files/witness/main.swift` | the eight-check witness (pure logic, no AppKit) |
| `files/fixture/arm1/` | the two bounds collapse into one refusal |
| `files/fixture/arm2/` | the shipped read answers a value where it used to refuse |
| `files/fixture/arm3/` | the target is clamped instead of refused |
| `files/arms.tsv` | arm to the check it must break |
| `files/check.py` | the three text checks |
| `files/claim-fields.txt` | the fields this card's claim names |
| `files/pins.tsv` | source, bytes and sha256 of each carried file |
| `MANIFEST.tsv` | every file above with its bytes and sha256 |
