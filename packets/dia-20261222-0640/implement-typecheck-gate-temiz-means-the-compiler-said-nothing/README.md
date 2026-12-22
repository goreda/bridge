# implement-typecheck-gate-temiz-means-the-compiler-said-nothing

What this image is: the ask and the acceptance for one behaviour in the type-check gate the tree carries. The base is the
desk's own model of the gate's contract, `files/base/typecheck-gate.sh` (sha256 `edb5472b...`), carrying no product bytes.
The packet carries no diff: the desk's patch and the three negative arms are one separate bundle on the private channel.

Run it with `bash run.sh`; it needs nothing outside this directory.

| file | what it is |
| --- | --- |
| `SPEC.md` | the base identity, the change, the acceptance and the sentence |
| `files/base/typecheck-gate.sh` | the synthetic base, the desk's model of the contract |
| `files/fixtures/clean.txt` `warn-only.txt` `error.txt` `unclassified-error.txt` `progress-only.txt` | the five compiler captures the rules are stated over |
| `files/fixtures/verdict-correct.txt` | the transcript a correct gate prints |
| `files/fixtures/verdict-arm1.txt` `verdict-arm2.txt` `verdict-arm3.txt` | the three negative arms as transcripts |
| `files/arms.tsv` | arm to the one check it must break |
| `files/check.py` | the seven contract checks over a transcript |
| `files/claim-fields.txt` | the fields this card's claim names |
| `files/pins.tsv` | the base identity and the bytes of each capture |
| `MANIFEST.tsv` | every file above with its bytes and sha256 |
