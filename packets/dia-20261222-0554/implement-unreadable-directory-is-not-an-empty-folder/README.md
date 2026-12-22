# implement-unreadable-directory-is-not-an-empty-folder

What this image is: `files/candidate/SubtitleAutoLoadDiscovery.swift` is the shipped sidecar discovery of
`SubtitleAutoLoad.swift` (gorav `4b651d8d`) with one behaviour added - a folder that cannot be listed answers
`Discovery.refused(.unreadableDirectory(path:reason:))` instead of an empty list that reads like "this video has no
subtitles". The shipped read `discover` keeps its signature and still answers `[]`. `files/witness/main.swift` is the
seven-check witness the lab builds; `files/fixture/arm1..arm3` are the three negative arms.

Run it with `bash run.sh`. It prints one `TEXT CHECK` line per check, one `REVERSE` line per arm, then `RECEIPT ... fail=0`.

| file | what it is |
| --- | --- |
| `SPEC.md` | the ask, the four rules, the package and the acceptance sentence |
| `files/candidate/SubtitleAutoLoadDiscovery.swift` | the candidate: shipped discovery, named refusal |
| `files/witness/main.swift` | the seven-check witness over real folders |
| `files/fixture/arm1/` | the catch answers an empty list again |
| `files/fixture/arm2/` | the shipped read invents a candidate where it used to answer [] |
| `files/fixture/arm3/` | the deterministic order is dropped |
| `files/arms.tsv` | arm to the check it must break |
| `files/check.py` | the three text checks |
| `files/claim-fields.txt` | the fields this card's claim names |
| `files/pins.tsv` | source, bytes and sha256 of each carried file |
| `MANIFEST.tsv` | every file above with its bytes and sha256 |
