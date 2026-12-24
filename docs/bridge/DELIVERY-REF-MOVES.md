# Delivery ref moves, with the reason and the measurement

One line per move of `mac-source-sync-20261103`, so a receipt can be compared to a branch without guessing.

## 2026-12-23, a5e2b116 -> 23e85da62, a workflow-only change

one commit, which changes
`.github/workflows/compile-gate.yml` and nothing else.

Measured on the two commits: `git diff --name-only a5e2b116 23e85da62` lists that one path; the product tree is
byte-identical - the delivery tree resolves to the same tree object at both commits - and the
installed build is unchanged at `e05a62fc30dc`, which is what the 03:26 install wrote.

Why it is written down: a first patch moved the ref to `c36839db4` before it was cancelled, and the second patch then
had to be applied to `a5e2b116`'s bytes rather than on top of the first. The tree is therefore `a5e2b116` plus the
second patch exactly, while the history shows the first one came and went. A cancelled patch that has already moved a
branch is a live change with a dead authorisation; the cancellation is not complete until the record says the ref moved
and why.
