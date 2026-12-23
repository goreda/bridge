# implement-a-check-that-cannot-check-does-not-exit-clean

Kind: change. The file this card is about, the lines it sits on and what it does today travel in the private
assignment (rule 196). This public half states the question and the shape of a return, and nothing about where the
change goes or what the code does now. Return: one patch and one LEDGER row.

Base: gor unreproducible (no slice: the coordinates travel in the private assignment)

Integrator: the in2 seat. Target tree: goreda/gor main. The seat returns a patch and a row; it does not integrate and
does not push - the product tree is written by the desk, and a return is not a landing. The base file itself is not
carried here (rule 196).

## The question this card answers

when a check cannot check - its input is absent in the way the private assignment describes - does the tool exit with a
status of its own and a name of its own, so that no caller can read it as clean, including under the flag that softens
failures?

## Acceptance, written one by one

1. each control path that cannot evaluate its input exits with its own non-zero status and prints a token that names it,
   under the softening flag as well;
2. the matching case still exits 0 and prints PASS;
3. the mismatched case still exits with its own violation;
4. a test that is red without the change and green with it, and the base file is not in the packet (rule 196).

## What the capture carries

A capture is `EVIDENCE n=5`, one `CLAIM public-surface=unchanged additions=unmeasuredstatus site=<the site the private
assignment names>` line, and one `CHECK name=<name> result=PASS` line per check.

## What the public half leaves to the private assignment

Which control paths those are, where they sit and what the tool does today travel in the private assignment. The public
half states the shape of the answer and nothing of the enumeration.

## Secret scan

Each file in this packet was scanned for credential-shaped material: no key, token, password, private key, connection
string or user datum is present. No product source is carried here (rule 196). The line and its result are in
`files/SECRET-SCAN.txt`.

## The patch this card wants delivered

A patch in the lab's own clone: each control path that cannot evaluate its input exits with its own non-zero status and
names itself, the softening flag does not soften them, and the matching and mismatched cases keep their statuses.
Nothing else in the script changes.

## Out of scope

The tool that produces the export, and whether the mirror is supposed to carry the file.

## What the packet carries

`files/check.py`, `files/fixtures/capture-shape.txt`, `files/arms.tsv`, `files/mutate.py`, `files/pins.tsv`,
`files/claim-fields.txt`, `files/dependencies.txt`, `files/SECRET-SCAN.txt`, `files/receipt.txt`.

Executable acceptance: `bash run.sh` measures the shape capture green and each arm red on its own check alone, and the patch this card asks for is the one named above.
