# report-an-export-assertion-that-may-not-be-true

Kind: report. This packet carries the tooling a lab uses to check the shape of its own reading before returning. The
description and the coordinates of the card are held privately by the desk and travel to the lab through the private
channel; nothing about what the card asks is in this file.

Base: gorav unreproducible (no slice: this card reads and changes nothing)

Integrator: the 1ns seat. Target tree: goreda/gorav main.

## Run route

The reading needs the export path built to observe the counts. If the target builds and runs on the rig, the lab runs it there and
says which route it used. If it needs a Mac, the card asks for the reading only - static, from the source and the test - and says so
in the return; the desk runs the target itself and the verdict is then made against both halves.

## What the capture carries

A shape capture for the return: `EVIDENCE n=4`, one `CLAIM verdict=<one-of-three>` line, one `ROUTE rig|mac|static` line, and one
`ANSWER q=<1-4>` line per question the private record asks. `files/check.py` measures the shape of that capture, not its content,
and `files/claim-fields.txt` is the list of fields the capture must carry.

## What this card does not test, and says so

It does not ask for a fix, it does not run the suite beyond the target it reads, and it makes no claim about any other export test.

## Secret scan

Each file in this packet was scanned for credential-shaped material: no key, token, password, private key, connection string or user
datum is present. No product source is carried here. The line and its result are in `files/SECRET-SCAN.txt`.

## Out of scope

Repairing the target, and deciding which outcome is cheaper to live with.

## What the packet carries

`TASK.md`, `run.sh`, `files/check.py`, `files/mutate.py`, `files/fixtures/`, `files/arms.tsv`, `files/claim-fields.txt`,
`files/dependencies.txt`, `files/receipt.txt`, `files/SECRET-SCAN.txt`.

Landing target: private, held by the desk in `desk:card/report-an-export-assertion-that-may-not-be-true`; reason: the files the card reads are in a private tree and their publication is undecided.

Executable acceptance: `bash run.sh` measures the shape capture green and each arm red on its own check alone, and the lab returns a
reading in the shape above.
