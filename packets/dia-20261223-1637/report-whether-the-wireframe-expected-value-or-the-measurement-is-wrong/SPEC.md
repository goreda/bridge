# report-whether-the-wireframe-expected-value-or-the-measurement-is-wrong

Kind: report. This card is a measurement question, not a change: a widget test asserts one number against another
and they disagree, and the card asks which of the two is wrong. The coordinates - the tree, the file, the line, the
two values and the tolerance - are held privately by the desk and travel to the lab through the private channel.
Nothing in this packet identifies the tree it is about, and the packet carries no product source (rule 196).

The two file contents this question needs - the test file that states the expectation and the implementation whose
arithmetic turns constants into a measurement - travel in the private assignment, cut down to exactly those two files and
nothing else of the tree. That is what makes this card answerable without the tree being named here.

Base: instinct unreproducible (no slice: the two file contents travel in the private assignment)

Integrator: the 1ns seat. Target tree: named in the private assignment.

**The question, in shape.** A test asserts one number against another and they disagree. The card asks which of
the two is wrong: an expectation that no longer describes what a correct path produces, or a measurement that a
correct path should not produce. Which one it is has to come out of the evidence the private assignment carries;
this packet states the shape of the question and the shape of a return, and nothing about the answer.

## The expected value is not to be moved to make the test pass

This is written into the card because it is the failure mode the whole exercise exists to kill. A return that
edits the expected value, or widens the tolerance, has not answered the question and is refused.

## What the capture carries

One `EVIDENCE n=6` line, the `CLAIM` fields `files/claim-fields.txt` names, and one `CHECK name=<name>
result=PASS` line per check the lab ran. Values with spaces are written with hyphens so each stays one token.
The two numbers are the ones the private assignment names; this packet does not repeat them.

## What this card does not test, and says so

It does not run the full gate and it does not ask for a green suite: it asks for the one verdict and the case
that supports it. The other red runs in the same family are named in the private assignment and are not this
card's question.

## Secret scan

Each file in this packet was scanned for credential-shaped material: no key, token, password, private key,
connection string or user datum is present. No product source is carried here (rule 196). The line and its result
are in `files/SECRET-SCAN.txt`.

## Out of scope

Repairing the test, repairing the code the test drives, and deciding which of the two is cheaper to change.

## What the packet carries

`files/check.py`, `files/fixtures/capture-shape.txt`, `files/arms.tsv`, `files/mutate.py`,
`files/claim-fields.txt`, `files/dependencies.txt`, `files/SECRET-SCAN.txt`, `files/receipt.txt`.

Executable acceptance: `bash run.sh` measures the shape capture green and each arm red on its own check alone, and the return is a read-only report answering which of the two is wrong with the evidence that decided it.
