# Exposure: product source was reachable from the public bridge, and where it still is

Measured three times on 2026-12-25: at main `03ce1791`, when the tree still carried the source; at `b9b6d535`, after
the first deletion; and at `bfbcb085`, the commit this file is cut against. Every access proof below is anonymous:
no token, no credential, plain HTTPS to github.com and api.github.com.

Access details - the branch name, the commit and blob identifiers, and the retained packet copy's own path - are
held in the private evidence record outside this repository. What stays here is the finding, its numbers and its
history; what is withheld is the route to it.

## What changed, first

The measurement at `03ce1791` is the state at that commit and it is kept below, because the record of a defect is
not improved by deleting it. Two commits later the product source left the tree: `07174882`, "the last product
source leaves the public bridge", 2,571 files and 771,968 deletions in one commit, 2,444 of them `.swift` files.
One commit before this one, `bfbcb085` took the last 16: gorav's C sources, the last product files the tree held.

Measured at `b9b6d535`, the tree carried 155 `.swift` files; measured at `bfbcb085`, it carries 139. All 139 are the
desk's own tooling - 113 under `rig/`, 26 under `tools/` - and none carries a Swift declaration that belongs to the
product. The packet directories carry none, and no packet directory carries one any more. So the two delete
commands below were run - by the seat, in those commits - and the tree surface is closed as far as these files go.

What that did not change: the public history still holds 12,267 distinct `.swift` paths, and the 32 branches below
still carry a full product tree. A tree patch removes files from the tip. It does not remove them from a clone that
already has them, nor from the branches that still serve them.

## The line this document exists for

At `03ce1791` the no-source gate's 21 findings were every one of them a stale line in its own allow list - a
digest the list still permitted that no row carried any more - and not one of the 2,599 `.swift` files in the tree
was among them. A gate that measures the shape of a path, and that spent its findings on its own list, cannot say
a tree is clean of source, and it did not: the source sat there while the gate reported on itself. A stranger with
no credential could take it: one branch tree answered 200 with 26,407 product-component entries in it, and one
public blob of that tree came back in 8,561 bytes. Both of those are public bytes, not a private payload's.

Deleting stops the next download. It does not un-publish. These bytes have been public, anyone could have taken
them, and no rewrite takes back a copy already taken. What was on the table was the future: whether the door
stayed open. A decision made on the belief that deletion un-publishes would be made on a wrong premise, so it is
stated here rather than in a footnote.

## 1. Public branches - still open

- 34 remote branches. 32 have a tip tree that carries a product directory component (the four the no-source
  rule names, not repeated here because naming them in this record is itself a finding under that rule). Measured
  again at `b9b6d535`: still 32 of 34. The deletion did not touch a single branch.
- Anonymous proof: a product-bearing branch that is not an ancestor of main, named with its commit id in the
  private record. The commit API answers 200. Its tree lists 47,219 entries, 26,407 of them with a product
  directory component. One blob was fetched anonymously: HTTP 200, 8,561 bytes. That is a public blob in a public
  repository - the proof is that a stranger needs no credential, not that private bytes left custody.
- What deleting gains: a branch is a checkout route. Without the branch a reader needs a sha, and the object must
  still be served - which it is, for now: a commit reachable from no ref answered 200 tonight. Deleting closes the
  easy route and leaves the hard one until the objects expire.
- Scope: 19 branches are 0 commits ahead of main, so deleting them loses nothing. 2 are dated 2026-12-24 and are
  live work. 11 are ahead and older, 5 of those deliberate pre-rebase backups.
- Command, NOT RUN: `git push origin --delete <branch>` once per branch. 19 deletions if only the contained ones
  go, 32 if all of them do; 14 of the 32 need their commits landed first.

## 2. Public commit history - cannot be closed by a tree edit

- At `03ce1791` a product source file entered at one commit under a packet path and left the tree at a later one.
  The bytes did not leave with it: the same blob, 2,324 bytes, sat in the tip tree under a December-12 packet path,
  and the anonymous contents API answered 200 with 4,395 bytes. Both commit ids and the blob id are in the private
  record.
- At `b9b6d535` that second path is gone with the rest of the packet files. The first is history and stays: the
  public history still holds 12,267 distinct `.swift` paths, 3,294 of them under `packets/`.
- What deleting gains: nothing further. This surface was already past the point where a tree edit could reach it.
- Command, NOT APPLICABLE: there is no tree edit that removes history. Only a repository-level action does, and it
  is not a command this desk can write.

## 3. The tree, measured twice

- At `03ce1791`: 2,599 `.swift` files across 1,390 distinct blobs, 38,153,902 bytes counted over the files as they
  sat and 18,442,418 bytes of distinct content. By top directory: `returns` 1,024, `packets` 943 across 343 packet
  directories, `snapshots` 299, `rig` 113, `inputs` 108, `tools` 26, `docs` 20, `199ef` 20, `artifacts` 16,
  `receipts` 14, `native` 14.
- At `03ce1791`, split by what the path said it was, which was a proxy and is labelled as one: product source
  2,263 files (1,180 distinct blobs, 15,811,259 bytes of distinct content); the bridge's own tooling under `rig/`,
  `tools/` and `docs/` 159 files (97 blobs); fixtures whose path said fixture 177 files (128 blobs). The proxy
  checked against the content: of the 1,180 distinct product blobs, 994 carried a Swift declaration or a product
  framework import, 186 carried neither.
- At `03ce1791`, where the 2,263 sat: 801 files (542 blobs, 7,388,338 bytes) inside the packet directories; 1,462
  files (741 blobs, 9,771,872 bytes) outside them - `returns` 998, `snapshots` 290, `inputs` 108, `199ef` 20,
  `artifacts` 16, `native` 14, `receipts` 14, `evidence` 1, `src` 1. The larger part of the pile was not in the
  packets: the lab return directories carried more product source than the packets did.
- At `b9b6d535`: 155 `.swift` files across 91 distinct blobs, 790,713 bytes over the files and 548,005 distinct -
  `rig` 113, `tools` 26, `snapshots` 16, packet directories 0. The product set was 16 stub files, 8 blobs, 529
  bytes, none with a declaration; tooling 139 files, 83 blobs.
- At `bfbcb085`: 139 `.swift` files across 83 distinct blobs, 789,655 bytes over the files and 547,476 distinct -
  `rig` 113 and `tools` 26, and nothing else. Product 0, fixtures 0, packet directories 0. This is the tree this
  file is cut against.

### The gate could not see these

`tools/check-bridge-no-source.py` looks for a product directory component. At `03ce1791` it reported 21 findings,
all of them stale lines in its own allow list, and none of the 2,599 `.swift` files was among them: a `.swift`
under `packets/`, `returns/`, `rig/` or `199ef/` has no product component, so the rule never fired on it. That is
the gap that let the witness file in. The gate has since been split into two counts, `tree` and `list`, and at
`b9b6d535` both read 0 - which is now true because the tree is empty of source, not because the gate learned to
see it.

- What deleting gained: a tree patch of the product set stopped a future clone from receiving those bytes. It did
  not touch what had already been cloned or fetched, and it did not touch history.
- The desk's lab ledger is counted at 22 cards and 72 rows by main and at 62 rows by the desk. Not reconciled
  here. It counts rows, not files, and it is not the number of files above.
- Command (a), RUN at `07174882`: the product paths under `packets/`. Command (b), RUN at `07174882` and finished
  at `bfbcb085`: the product paths outside `packets/`. Together, 2,587 files and 771,968 deletions in two commits.
- Neither command touched the desk's own tooling: `rig/` and `tools/` are still there, 139 `.swift` files.

## If nothing more is done

- Branches stay: anonymous download of a full product tree stays open, today, without a credential. This is the
  one surface where a decision is still owed.
- History stays either way. There is no tree edit that removes it; only a repository-level action does.

The branch command above was not run. Deleting a branch is a deletion, and it waits for the owner's word.
