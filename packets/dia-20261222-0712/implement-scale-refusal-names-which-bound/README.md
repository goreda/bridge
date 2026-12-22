# implement-scale-refusal-names-which-bound

What this image is: the ask and the acceptance for one behaviour in `Sources/GorAVSubtitles/SubtitleTypography.swift` at gorav `4b651d8d`
(219 lines, 10,736 bytes, sha256
`937c3bcebf997ff3c3300bfcb14fe90b54af3c8f25f8ecaa8e734728f2eb1c2b`). The packet carries no diff: the base bytes, the desk's patch, the four arms and the
witness are one separate bundle on the private channel. What is here is the ask, the arms in words, and a
synthetic capture the acceptance measures. NOT_RUN here: nothing from the tree this card is cut against was run. Evidence for this card is a run held privately; see the separate evidence artifact, not in this packet.

Run it with `bash run.sh`; it needs nothing outside this directory, so the packet is auditable on its own. Run
`bash run.sh <capture>` to measure another capture instead: the capture is a file, or a directory holding one `scale`
capture, and the receipt names the file and its sha256. Each arm is then that same capture with one field edited by
`files/mutate.py`. The packet is auditable on its own:
the SPEC names the target by its byte digest, the seven lines the card states are in `files/fixtures/`, and
the checker recomputes them without the private bundle.

| file | what it is |
| --- | --- |
| `SPEC.md` | the base identity, the change, the acceptance and the sentence |
| `files/fixtures/correct.txt` | the correct synthetic capture |
| `files/fixtures/arm1.txt` `arm2.txt` `arm3.txt` `arm5.txt` `arm6.txt` | the five field arms as captures |
| `files/fixtures/arm4.txt` | the emptied capture: every check has to be red on its own |
| `files/arms.tsv` | arm to the one check it must break |
| `files/check.py` | the contract checks over a capture |
| `files/mutate.py` | the same arms as one-field edits on whichever capture the run was given |
| `files/claim-fields.txt` | the fields this card's claim names |
| `files/pins.tsv` | the base identity and the bytes of each capture |
| `files/receipt.txt` | the wrapper's own output for this image and its rc |
| `MANIFEST.tsv` | every file above with its bytes and sha256 |
