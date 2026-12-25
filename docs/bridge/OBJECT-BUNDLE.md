# The object bundle: how the ledger keeps measuring after product source leaves

The bridge's product source is coming out of the public tree (owner, 2026-12-25 01:32). The croupier ledger does not
measure the working tree: each package row names the revision its package was cut at, and `tools/verify-croupier.py`
reads that revision's file list out of the object store (`git ls-tree <sha>`). That is why 181 of 181 package counts
still agree after 15,133 files left the tree in one commit: the rows describe the cut, and the cut is still in history.

If the owner also takes the history away, the rows lose the revisions they name, and the ledger stops being able to
measure at all. This file is the recipe that keeps it measurable, and it is written down because the recipe has one
non-obvious step that a careful person would otherwise skip.

## The recipe

```
# 1. Every revision a package row names. This is the step `--all` does not do for you.
python3 - <<'PY' > /tmp/rowshas.txt
rows = [l.rstrip("\n").split("\t") for l in open("docs/CROUPIER.tsv")][1:]
shas = {r[1].split("@")[1] for r in rows if len(r) > 1 and r[1].startswith("goreda/bridge@")}
print("\n".join(sorted(shas)))
PY

# 2. The bundle: every ref, and every revision a row names.
git bundle create /tmp/bridge-objects.bundle --all $(cat /tmp/rowshas.txt)

# 3. Prove it before it is needed: clone from the bundle alone, then run the ledger in that clone.
git clone /tmp/bridge-objects.bundle /tmp/bclone
cd /tmp/bclone && python3 tools/verify-croupier.py \
    --repo /tmp/bclone \
    --gor-repo <path to the gorav clone> \
    --instinct-repo <path to the instinct clone>
```

The run in the bundle clone must print `GROUPED_COVERAGE groups=181 counts_agree=181 mismatch=0` and no
`GROUPED_UNREADABLE` line. If it prints one, the bundle is missing revisions the ledger needs.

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
