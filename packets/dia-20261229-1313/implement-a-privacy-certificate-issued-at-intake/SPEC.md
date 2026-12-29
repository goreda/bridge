# implement-a-privacy-certificate-issued-at-intake

Kind: change. Target tree: goreda/bridge main. Integrator: the desk, on the rig's return.

Base: bridge 03dba5cee

2026-12-29, `main^{commit}` equals `main`, so main is a commit and not a tag. The card is read against three paths at
that commit, and their bytes are in `files/pins.tsv`:

    tools/check-bridge-privacy.py            40,444 B
    tools/mirror-return.sh                      976 B
    docs/bridge/PRIVACY-CERTIFICATE-DESIGN.md 3,429 B

The design is accepted and not built. `docs/bridge/PRIVACY-CERTIFICATES.tsv` does not exist in the tree, no file under
`tools/` carries a certificate or a manifest hash, and `tools/mirror-return.sh` still calls the checker with
`--incoming` alone, which judges structure and never reads the private list.

## The claim

A return is checked for the private values at intake, where the list is readable, and the check leaves a certificate
bound to the payload's bytes. The public push path then carries the certificate and never reads the private list.

## What the certificate has to be

1. **Bound to bytes, not to a name.** A manifest is the sorted list of `path<TAB>sha256(content)` lines for the
   payload; `manifest_sha256` is the sha256 of that text. A certificate whose hash does not match the bytes being
   published is refused, and the refusal says the hash does not match - not that no certificate exists. Those are two
   lines, because a gate that cannot tell them apart cannot be read.
2. **Versioned, not hashed.** The private list carries an integer version that rises when the list changes. A
   certificate records `list_version` and `values_checked`. The list's own hash is not written anywhere public: a
   short list of guessable values has a guessable hash.
3. **Append only, and public.** `docs/bridge/PRIVACY-CERTIFICATES.tsv` carries
   `manifest_sha256  list_version  values_checked  classes  result  issued_at  issued_by  paths`, no value, and no row
   is ever edited or deleted. Two rows for one manifest both stay; the gate reads the newest `result=clean`.

## Acceptance: three clauses, each named

- **`red-first`** - with no certificate for the payload's manifest hash, intake refuses, and the line says the
  certificate is missing; with the certificate present and matching, the same payload passes. Two payloads, one
  variable, both inputs named on the line.
- **`mutant`** - one line of the gate changed so the certificate is not consulted: the gate must go red. If the mutant
  stays green, the gate is not reading the certificate and the first clause proves nothing.
- **`intake-actually-asks`** - a fixture return carrying one of the twelve values, in a copy that never prints it, is
  refused at intake by `tools/mirror-return.sh`. If it passes, intake is still silent and the certificate is a document
  about a check that does not run.

Each clause prints its own line with its own count. A line that says `checked=0` says what it had in scope.

## What landing must make true

`python3 tools/test-check-bridge-privacy-certificate.py` runs the three clauses and prints `SELFTEST_OK` with its
counts. That file is the landing assertion in `LANDING.txt`, and the landing is not accepted without it. The landing's
record is the ledger row this card already has in `docs/DISPATCH.tsv`: its `landing_commit` and its acceptance cell are
written when the patch lands, not before.

Executable acceptance: `bash run.sh` measures the tree as it stands, and the landing is accepted when the delivered patch brings the proof file green with all three clauses by name.
