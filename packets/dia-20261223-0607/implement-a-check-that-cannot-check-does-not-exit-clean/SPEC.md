# implement-a-check-that-cannot-check-does-not-exit-clean

Kind: change. This card is the claim and its line, not the file: the base file travels to the lab over its own private
channel (rule 196). Return: one patch to `tools/check-structure.sh` and one LEDGER row.

Base: gor 2ddfc14e

Integrator: the in2 seat. Target tree: goreda/gor main.

**What is being changed.** `tools/check-structure.sh` measures vendor drift through `Packages/gorav/source-lock.json`
at `:271`-`:295`. When the lock is absent and vendored sources are present, the branch at `:279`-`:280` records a
violation whose text is `drift unmeasurable`, and the exit block at `:300`-`:304` then decides the status: with
`--warn-only` it prints `WARN-ONLY` and exits 0, the same status a clean tree exits with. So a check that has just said
it could not check reports the same answer as a check that checked and found nothing.

The measurement behind this card is on the snapshot, not in the packet: the exported mirror `gorav/` carries no
`source-lock.json` at all, while `archive/gor/Packages/gorav/source-lock.json` exists and names
`Sources/GorAVSubtitles/SubtitleTypography.swift`; and the mirror's `Package.swift` has lost the `sources:` list of the
`GorAVSubtitles` target where `archive/gor/Packages/gorav/Package.swift:66` names thirteen files. Same gap, seen from the
package side. The tool that produces the mirror is not on this side: its path and bytes are unknown here, and finding it
is the first step for whoever takes the export gap itself, not something this card assumes.

## The question this card answers

when the drift cannot be measured, does the tool exit with a status of its own and a name of its own, so no caller can
read it as clean - including under `--warn-only`?

## Acceptance, written one by one

1. a vendored package with sources and no lock exits with its own non-zero status and prints a token that names it, under
   `--warn-only` as well;
2. a lock that matches the tree still exits 0 and prints PASS;
3. a lock that does not match still exits 1 with the drift violation;
4. a test that is red without the change and green with it, and the base file is not in the packet (rule 196).

## What the capture carries

A capture is `EVIDENCE n=5`, one `CLAIM public-surface=unchanged additions=unmeasuredstatus site=check-structure.sh:280`
line, and one `CHECK name=<name> result=PASS` line per check.

## What this card does not test, and says so

The header, S2, S4 and F2 checks of the same script are not exercised: this card is about the missing-lock branch and the
exit status it produces.

## Secret scan

Each file in this packet was scanned for credential-shaped material: no key, token, password, private key, connection
string or user datum is present. No product source is carried here (rule 196). The line and its result are in
`files/SECRET-SCAN.txt`.

## The patch this card wants delivered

A patch to `tools/check-structure.sh` in the lab's own clone: the unmeasurable-drift case exits with its own non-zero
status and names itself, `--warn-only` does not soften it, and the matching and drifted cases keep their statuses.
Nothing else in the script changes.

## Out of scope

The export tool itself, which is not in this tree, and whether the mirror is supposed to carry the file at all.

## What the packet carries

`files/check.py`, `files/fixtures/capture-shape.txt`, `files/arms.tsv`, `files/mutate.py`, `files/pins.tsv`,
`files/claim-fields.txt`, `files/dependencies.txt`, `files/SECRET-SCAN.txt`, `files/receipt.txt`.

Executable acceptance: `bash run.sh` measures the shape capture green and each arm red on its own check alone, and the patch this card asks for is the one named above.
