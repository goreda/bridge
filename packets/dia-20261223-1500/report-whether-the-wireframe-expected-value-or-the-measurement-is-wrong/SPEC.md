# report-whether-the-wireframe-expected-value-or-the-measurement-is-wrong

Kind: report. This card is a measurement question, not a change: it asks which of two things is wrong at
`archive/gor/Tests/gorTests/CameraWireframeChecks.swift:570`, the expected value or the measured path, and it asks
for the answer to be decided from evidence. It carries no product source (rule 196): the file is named by path and
line with its digest in `files/pins.tsv`, and the lab reads it in its own clone.

Base: instinct 005aea57fc40b1b7371ae6e4c7e2dc8639300c60

Integrator: the 1ns seat. Target tree: goreda/instinct, where archive/gor lives.

**What is measured, as evidence rather than as an assignment.** Compile-gate run `51086608225` on instinct
`005aea57fc40b1b7371ae6e4c7e2dc8639300c60` failed rc=1 after 1301 s. In
`archive/gor/Tests/gorTests/CameraWireframeChecks.swift`, the assertion at `:570` in
`testAFastMoveIsConfirmedByTheNextMeasurement` reads
`XCTAssertEqual(confirmed[0].shape.circles[0].center.x, 0.65, accuracy: 1e-9, "two consistent measurements are a
real place")`, and it fails measuring `0.8374999999999999`. Eleven red runs in that family: seven at `:605` and
four at `:570`.

The file is 886 lines, 57,630 bytes, sha256
`f8cfccf652ea3c1180ec82db58ee00067ffdfde745f0b99f2889f5f09502494a` at that sha; the digest is in
`files/pins.tsv`, so a lab can prove it is reading the same bytes the run measured.

**The question.** Two things could be wrong and they are not interchangeable. Either the expected `0.65` is not
what the wireframe's next measurement should produce, in which case the expected value is a stale or mis-derived
constant and the card says what derivation it should have; or the measured `0.8374999999999999` is not what a
correct path produces, in which case the defect is in the code the test drives, not in the test. Which one it is
has to come out of the evidence: the constants the code actually uses, the arithmetic that turns them into a
measurement, and what the test's own name and comments claim the behaviour is.

## The expected value is not to be moved to make the test pass

This is written into the card because it is the failure mode this whole exercise exists to kill. A return that
edits `0.65` to `0.8375`, or widens `1e-09`, has not answered the question and is refused. The tolerance is
`1e-09` on purpose: a difference of `0.1875` is not floating-point noise.

## What the capture carries

One `EVIDENCE n=6` line, the `CLAIM` fields `files/claim-fields.txt` names, and one `CHECK name=<name>
result=PASS` line per check the lab ran. Values that are not single tokens have their spaces written as hyphens.

## What this card does not test, and says so

It does not run the full gate and it does not ask for a green suite: it asks for the one verdict and the case
that supports it. The other six red runs at `:605` are named in the evidence but are not this card's question.

## Secret scan

Each file in this packet was scanned for credential-shaped material: no key, token, password, private key,
connection string or user datum is present. No product source is carried here (rule 196). The line and its result
are in `files/SECRET-SCAN.txt`.

## Out of scope

Repairing the test, repairing the code the test drives, and deciding which of the two is cheaper to change.

## What the packet carries

`files/check.py`, `files/fixtures/capture-shape.txt`, `files/arms.tsv`, `files/mutate.py`,
`files/pins.tsv`, `files/claim-fields.txt`, `files/dependencies.txt`, `files/SECRET-SCAN.txt`, `files/receipt.txt`.

Executable acceptance: `bash run.sh` measures the shape capture green and each arm red on its own check alone, and the return is a read-only report answering which of the two is wrong with the evidence that decided it.
