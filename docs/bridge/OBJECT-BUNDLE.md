# The object bundle: how the ledger keeps measuring after product source leaves

The bridge's product source is coming out of the public tree (owner, 2026-12-25 01:32). The croupier ledger does not
measure the working tree: each package row names the revision its package was cut at, and `tools/verify-croupier.py`
reads that revision's file list out of the object store (`git ls-tree <sha>`). That is why 181 of 181 package counts
still agree after 15,133 files left the tree in one commit: the rows describe the cut, and the cut is still in history.

If the owner also takes the history away, the rows lose the revisions they name, and the ledger stops being able to
measure at all. This file is the recipe that keeps it measurable, and it is written down because the recipe has one
non-obvious step that a careful person would otherwise skip.

## What the recipe is, and where it lives

The recipe exists: the bundle is built from the revisions the ledger rows name rather than from refs alone, cloned from
the bundle to prove it, and the ledger is run inside that clone. The commands are held in the private record with the
bundle itself, not here.

They are not here because of what the bundle contains: the revisions are the tree before product source left, so a
bundle built from them carries the product source in full. A public copy of the recipe would be a public route back to
the source this bridge just took out, which is the decision inverted. What stays public is the fact that the recipe
exists, that it is built from row revisions rather than refs, and that its custody is the same question as the custody
of a private assignment - and that question is not answered by publishing the commands.

## Why `--all` alone is not enough

Measured on 2026-12-25 at base 41e0ccc9. The desk clone holds 1,017 distinct bridge revisions that rows name, and one
of them is not reachable from any ref; its identity is not published. `git bundle create --all` takes refs, so it
silently left that commit out. A clone from the `--all` bundle could not resolve it; a clone from the bundle built with
the row shas listed resolves all 1,017. That is the difference between a record and the thing the record names, which
is the shape this desk keeps finding.

## The pre-rewrite pins are reachable only through the bundle

Measured 2026-12-25 at 6b47d51b: 557 cards name a `packet_commit` that exists in the desk clone and is **not** an
ancestor of main, because main was rebuilt after those rows were written. Of the 557, 57 carry a closed status
(dropped, withdrawn, closed, retired, superseded, not-a-card), 498 carry no status at all, and 2 are marked
unresolved-historical. Their objects survive today only because the clone still holds them unreferenced: a `git gc`
in a clone that has refs and nothing else would drop them, and those pins would become unreadable for good. The
bundle above is what keeps them, which is why it is built from the row shas and not from refs alone.

## Measured size and contents

- 291 MB, one file, complete history, 67 refs (`git bundle list-heads`).
- A clone from it reproduces the baseline exactly: commit 41e0ccc9, packets 7296, unrowed 0, coverage 181 of 181,
  `HEAD_REMAINDER files=0`, `wrong sha` 0, `unreachable sha` 0, rc=0.
- The bundle carries the product source in full, because that is what the revisions contain. Its custody is the same
  question as the custody of the private assignment, and it is not a public artefact.

## What the ledger needs after a rewrite

Objects, not working-tree files. Measured: a repository with the product source removed from the tree (packets 7107)
and the bundle's objects present gives coverage 181 of 181, `HEAD_REMAINDER 0`, rc=0. So "the source is out of the tree"
and "the ledger still measures" hold at the same time, as long as the revisions are somewhere this clone can read.

## When a revision is missing

`tools/verify-croupier.py` used to die on the first unreadable revision with a traceback, which said nothing about the
180 packages it could have measured. It now counts them:

```
GROUPED_COVERAGE groups=181 counts_agree=0 mismatch=0 ...
GROUPED_UNREADABLE unreachable=181 of 181 example=<sha> (this clone does not hold that revision)
```

and exits 1. A package this clone could not read is counted as neither agreed nor mismatched.
