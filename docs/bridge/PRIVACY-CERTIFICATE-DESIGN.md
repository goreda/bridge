# The privacy certificate: where the private list is read, and where it is not

Accepted 2026-12-27 22:27. Nothing in this file is landed: the push path that would carry it is blocked, and the
work waits for the morning window. The order there is fixed: the certificate infrastructure first, the three waiting
commits after, because those commits will use this gate.

## The fault this answers

The value half of the privacy gate runs in exactly one place today: `tools/bridge-prepush.sh:129`, at the last moment
before bytes become public, and it reads the private list there (`check-bridge-privacy.py:335-345` reads it,
`:323-332` greps the tree with it, `:369` reads commit messages with it). The intake step already exists and does not
read the list: `tools/mirror-return.sh:14` runs `check-bridge-privacy.py --incoming`, whose `incoming_mode` judges
structure only. So the check that needs the private values is the one that runs furthest from the private data, and
the step that sits beside the private data does not ask the question.

## What replaces it

1. **The check moves up.** At intake, where the list is readable, the gate runs once over the payload and issues a
   certificate. The public path never reads the private list again.
2. **The certificate binds to the bytes, not to a name.** A manifest is the sorted list of `path<TAB>sha256(content)`
   lines for the payload; `manifest_sha256` is the sha256 of that text. A certificate that names a card or a directory
   but not the bytes is exactly the fault this desk keeps finding, so the gate accepts a certificate only when the
   manifest hash matches the bytes being published.
3. **The file** is `docs/bridge/PRIVACY-CERTIFICATES.tsv`, public, carrying no value:
   `manifest_sha256  list_version  values_checked  classes  result  issued_at  issued_by  paths`.
4. **The list's version, not its hash.** `list_version` is an integer that rises whenever the list changes, and it is
   recorded beside `values_checked`. A certificate is valid only while both match the list in use. The list's hash is
   deliberately not written: twelve values are guessable, so their hash is recoverable by brute force, and a counter
   carries what the gate needs without carrying that.
5. **Append only.** A row is never edited or deleted. If two rows exist for one manifest, both stay and the gate reads
   the newest `result=clean` row, not the first.

## The proofs, before anything lands

- **Red first.** With a certificate present the push passes. Change one byte of the payload: the push is refused, and
  the refusal says the hash does not match, not that no certificate exists. Those are two separate lines, because a
  gate that cannot tell them apart cannot be read.
- **Mutant.** Remove the hash comparison from the code: the gate must go red. If it stays green, the test does not
  exist and the gate is measuring nothing.
- **Intake actually asks.** A fixture return containing one of the twelve values, in a copy that never prints it, must
  be refused at intake. If it passes, intake is still silent.

## The risk, accepted in advance

If the intake step is blocked from reading the list the same way the push step was, then no automatic step can read
the list at all. The answer then is not technical: the certificate is issued on the owner's side, or the list stops
being usable by an automatic step. That is written here so it is not a surprise tomorrow.
