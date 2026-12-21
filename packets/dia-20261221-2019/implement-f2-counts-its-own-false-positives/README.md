# implement-f2-counts-its-own-false-positives

Project: gor. Kind: measure.
Base: gor 154f36a67

F2 fires 48 times on the newer tree, and 38 of those are the rule reading a name it was not written to police: 35 are `Test` on a type inside a module the tree itself names tests, and 3 are `Temp` inside `Temporal` and `Template`. The 10 that remain are the names the rule exists for, plus 5 test types living in production directories - the residue a reviewer would look at.

**This image is a measurement, not a change.** The packet carries the gate as the tree ships it and the recorded findings; the seven checks count and classify those lines. Nothing in the gate changes here and the product is NOT_RUN.

Checks: 7, all green (`bash run.sh`). Fields the claim turns on: `findings`, `class`, `substring` - `files/claim-fields.txt`, read by `files/check.py`.
