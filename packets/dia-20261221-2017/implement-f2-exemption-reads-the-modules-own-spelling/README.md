# implement-f2-exemption-reads-the-modules-own-spelling

Project: gor. Kind: rule patch.
Base: gor 5095046be

Two ruled F2 changes, measured together: 48 findings become 10. The lookahead on `Stub|Temp|Test|New|Old` stops `Temp` matching inside `Temporal` and `Template`, and the exemption keeps the capital `Tests/` directory it was written for while learning the module's own `-tests`/`-test` spelling. The exemption stays scoped to the `Test` token, so a `Stub` inside a tests module is still reported.

**This image is a changed candidate**: the diff changes the gate's F2 rule, and the 48-to-10 number comes from the recorded before and after outputs (`files/f2-before.txt`, `files/f2-after.txt`, `files/f2-classified.tsv`), not from a fresh tree run.

Checks: 9, all green (`bash run.sh`). Fields the claim turns on: `before`, `after`, `findings` - `files/claim-fields.txt`, read by `files/check.py`.
