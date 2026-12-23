# implement-an-outage-is-not-a-missing-flow

Project: the app service tree the in2 lab works in. Kind: change - one answer shape.

Base: private unreproducible (no slice: the two file contents travel in the private assignment)

The ask: one route answers the same thing for two different situations. When the deployment has no such flow configured, and
when a request inside the route throws, the caller is told the same thing - so a caller cannot tell "this install does not
have it" from "it is there and something went wrong". The two are different facts and they must be two different answers.

The two cases are the whole card:

1. Not configured: the install has no such flow. The answer says so, and it is the same answer the route already gives for
   that case - this card does not change it.
2. Interrupted: the flow exists and the request threw. The answer must say the request failed rather than that the flow is
   absent, and it must not be byte-identical to case 1.

A change that makes case 2 distinguishable by making case 1 say something new has not done the work. A change that leaves
the two answers identical is the defect. Each case is checked on its own answer.

The routes that already answer specifically - the ones with their own failure names - are out of scope and are left alone.

## What the return delivers

A patch to the service file the private assignment names, plus one LEDGER row. The private assignment carries the two file
contents the question needs and the base they were read at; this packet names no path, no line and no value from either file.

## What the capture must carry

One `EVIDENCE n=` line, the `CLAIM` fields `files/claim-fields.txt` names, and one `CHECK name=<name> result=PASS` line per
check the return ran. The values in this packet are invented and state the shape of a return, not a measurement.

## What the packet carries

`files/claim-fields.txt`, `files/check.py`, `files/fixtures/`, `files/arms.tsv`, `files/mutate.py`, `files/dependencies.txt`,
`files/SECRET-SCAN.txt`, `files/receipt.txt`.

Executable acceptance: `bash run.sh` measures the fixture capture green and each arm red on its own check alone, and the return is a patch that makes the two cases answer differently plus one LEDGER row.
