# implement-a-privacy-certificate-issued-at-intake

The value half of the privacy gate runs in one place, at the last moment before bytes become public
(`tools/bridge-prepush.sh`, which calls `tools/check-bridge-privacy.py` with the private list). The step that sits
beside the private data does not ask the question: `tools/mirror-return.sh` runs the same checker with `--incoming`,
and that mode judges structure only. So a payload is read for its shape at the door and for its values at the exit,
and everything between the door and the exit is a place where a value can sit and look fine.

On 2026-12-29 that shape cost four disclosures, each found the same way: a gate measured a structure, a row carried a value past it,
and a person found it later. A gate that runs where the list is readable, and issues a certificate bound to the bytes,
ends the loop without moving the list anywhere it can leak from.

- `SPEC.md` - the claim, the base, the paths the change touches, and the three acceptance clauses by name.
- `TASK.md` - the work, in the order it has to be done.
- `files/pins.tsv` - the base this card is read against, by bytes.
- `files/measured-at.txt` - the reading: when, at which commit, and the digest of each file the card names.
- `bash run.sh` - the desk's own measurement of the tree as it stands: what is absent, and what the card would have to
  make present. It measures absence, not a change, and says so.

The acceptance is the lab's run of the three proofs. The desk does not accept its own card.
