# implement-ass-packet-refusals-name-their-guard

What this image is: the ask and the acceptance for one behaviour in the ASS packet path, cut against gorav
`3d3be705`. The packet carries no diff: the base material, the desk's patch, the nineteen arms and the witness are one separate
bundle on the private channel. What is here is the ask, the arms in words, and a
synthetic capture the acceptance measures. NOT_RUN here: nothing from the tree this card is cut against was run. Evidence for this card is a run held privately; see the separate evidence artifact, not in this packet.

Run it with `bash run.sh`; it needs nothing outside this directory. Run `bash run.sh <capture>` to measure another capture
instead: the capture is a file, or a directory holding one `ass-parse` capture, and the receipt names the file and its
sha256. Each arm is then that same capture with one field edited by `files/mutate.py`.

| file | what it is |
| --- | --- |
| `SPEC.md` | the base identity, the change, the acceptance and the sentence |
| `files/fixtures/correct.txt` | the correct synthetic capture |
| `files/fixtures/arm1.txt` `arm2.txt` `arm3.txt` `arm5.txt` `arm6.txt` `arm7.txt` `arm8.txt` `arm9.txt` `arm10.txt` `arm11.txt` `arm12.txt` `arm13.txt` `arm14.txt` `arm15.txt` `arm16.txt` `arm17.txt` `arm18.txt` `arm19.txt` | the eighteen field arms as captures |
| `files/fixtures/arm4.txt` | the emptied capture: every check has to be red on its own |
| `files/arms.tsv` | arm to the one check it must break |
| `files/check.py` | the contract checks over a capture |
| `files/mutate.py` | the same arms as one-field edits on whichever capture the run was given |
| `files/model/guards.py` | the guard order this card states, run over every payload that breaks two rules |
| `files/claim-fields.txt` | the fields this card's claim names |
| `files/pins.tsv` | the base identity and the bytes of each capture |
| `files/receipt.txt` | the wrapper's own output for this image and its rc |
| `MANIFEST.tsv` | every file above with its bytes and sha256 |
