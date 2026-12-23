# report-whether-the-wireframe-expected-value-or-the-measurement-is-wrong

Kind: report. This card is a measurement question, not a change: a widget test asserts one number against another
and they disagree, and the card asks which of the two is wrong. The coordinates - the tree, the file, the line, the
two values and the tolerance - are held privately by the desk and travel to the lab through the private channel.
Nothing in this packet identifies the tree it is about, and the packet carries no product source (rule 196).

Base: instinct unreproducible (no slice: the coordinates travel in the private assignment)

Integrator: the 1ns seat. Target tree: named in the private assignment.

**The question, in shape.** A test drives a smoothing step over two consistent measurements and asserts where the
result lands, at a tight tolerance. On the tree the gate ran, the result lands somewhere else: the measured value
differs from the expected one by an amount no floating-point rounding explains. Either the expected value is not
what a correct path should produce, in which case it is a stale or mis-derived constant and the card says what
derivation it should have; or the measured value is not what a correct path produces, in which case the defect is
in the code the test drives, not in the test.

Which one it is has to come out of the evidence: the constants the code actually uses, the arithmetic that turns
them into a measurement, and what the test's own name and comment claim the behaviour is. The private assignment
carries the file, the line, the assertion and the two numbers.

## The expected value is not to be moved to make the test pass

This is written into the card because it is the failure mode the whole exercise exists to kill. A return that
edits the expected value, or widens the tolerance, has not answered the question and is refused. The tolerance is
tight on purpose: the difference the gate measured is not floating-point noise.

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
