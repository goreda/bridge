# report-an-export-assertion-that-may-not-be-true

Kind: report. This card asks for a reading, not a patch. It carries no product source, and the target it reads is named in the
private record the desk holds. Return: one reading in the shape below and one LEDGER row.

Base: gorav unreproducible (no slice: this card reads a test and an accounting path, it changes nothing)

Integrator: the 1ns seat. Target tree: goreda/gorav main.

**What is being asked.** One export test has been the first error in every compile gate since the base. It fails with an assertion
that says the measured stream payloads add up to more than the file size. From the error line alone there are two possibilities
that look identical: the assertion describes something that cannot be true, so the test is wrong; or export accounting has a real
defect where the measured payload total can exceed the file size, so the product is wrong in the path that writes a copy.

The card asks which one it is, with the arithmetic shown. Not a fix, and not a reproduction: a judgment that a reader can check.

## The questions the reading answers

1. which byte counts the assertion sums, named one by one, and where each of them comes from in the run;
2. the arithmetic the assertion performs on them, written out, including what it compares the sum against;
3. under what input the sum can legitimately exceed the file size, or the reason it cannot;
4. the verdict: the assertion cannot be true as written, the accounting can genuinely exceed the file size, or the reading cannot
   tell - with the evidence for whichever it is.

## Acceptance, written one by one

1. the reading answers the four questions above, one line each, in the order they are asked;
2. every count it names carries where it came from - a counter, a field, a measurement - not just its name;
3. the arithmetic is shown, not asserted: the reader can redo it from the reading alone;
4. the verdict is one of the three, and the evidence it cites is in the reading;
5. if the reading cannot tell, it says which fact would settle it and why the reader could not get it.

## The bytes travel with this card

The three files the four questions touch travel with the card over the private channel: the accounting path that carries the guard,
the test that fails, and the fixture the test builds. They are byte-identical at the base and at the delivery tip, so a finding read
from them applies to the tip as well as to the base. The record carries each file's sha256, computed from exactly those bytes.

## Run route

The reading needs the export path built to observe the counts. If the target builds and runs on the rig, the lab runs it there and
says which route it used. If it needs a Mac, the card asks for the reading only - static, from the source and the test - and says so
in the return; the desk runs the target itself and the verdict is then made against both halves.

## What the capture carries

A shape capture for the return: `EVIDENCE n=4`, one `CLAIM verdict=<one-of-three>` line, one `ROUTE rig|mac|static` line, and one
`ANSWER q=<1-4>` line per question. `files/check.py` measures the shape of that capture, not its content.

## What this card does not test, and says so

It does not ask for a fix, it does not run the suite beyond the target it reads, and it makes no claim about any other export test.

## Secret scan

Each file in this packet was scanned for credential-shaped material: no key, token, password, private key, connection string or user
datum is present. No product source is carried here. The line and its result are in `files/SECRET-SCAN.txt`.

## Out of scope

Repairing the test or the accounting path, and deciding which of the two outcomes is cheaper to live with.

## What the packet carries

`TASK.md`, `run.sh`, `files/check.py`, `files/mutate.py`, `files/fixtures/`, `files/arms.tsv`, `files/claim-fields.txt`,
`files/dependencies.txt`, `files/receipt.txt`, `files/SECRET-SCAN.txt`.

Landing target: private, held by the desk in `desk:card/report-an-export-assertion-that-may-not-be-true`; reason: the test and the accounting path are in a private tree whose
publication is undecided.

Executable acceptance: `bash run.sh` measures the shape capture green and each arm red on its own check alone, and the lab returns the reading this card asks for - report only, read-only, no patch.
