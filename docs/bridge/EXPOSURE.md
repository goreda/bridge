# Exposure: product source is still reachable from the public bridge

Measured 2026-12-25 at main `03ce1791`. Every access proof below is anonymous: no token, no credential, plain
HTTPS to github.com and api.github.com. The commands are written and none was run.

Access details - the branch name, the commit and blob identifiers, and the retained packet copy's own path - are
held in the private evidence record outside this repository. What stays here is the finding, its numbers and its
history; what is withheld is the route to it.

## The line this document exists for

The no-source gate's 21 findings on this tree are every one of them a stale line in its own allow list - a digest
the list still permits that no row carries any more. Not one of the 2,599 `.swift` files in the tree is among
them. A gate that measures the shape of a path, and that this run spent measuring its own list, cannot say a tree
is clean of source, and this one does not: the source sits there while the gate reports on itself. A stranger with
no credential can take it today: one branch tree answered 200 with 26,407 product-component entries in it, and one
public blob of that tree came back in 8,561 bytes. Both of those are public bytes, not a private payload's.

Deleting stops the next download. It does not un-publish. These bytes have been public, anyone could have taken
them, and no rewrite takes back a copy already taken. What is on the table is the future: whether the door stays
open. A decision made on the belief that deletion un-publishes would be made on a wrong premise, so it is stated
here rather than in a footnote.

## 1. Public branches

- 34 remote branches. 32 have a tip tree that carries a product directory component (the four the no-source
  rule names, not repeated here because naming them in this record is itself a finding under that rule).
- Anonymous proof: a product-bearing branch that is not an ancestor of main, named with its commit id in the private
  record. The commit API answers 200. Its tree lists 47,219 entries, 26,407 of them with a product directory
  component. One blob was fetched anonymously: HTTP 200, 8,561 bytes. That is a public blob in a public repository -
  the proof is that a stranger needs no credential, not that private bytes left custody.
- What deleting gains: a branch is a checkout route. Without the branch a reader needs a sha, and the object must
  still be served - which it is, for now: a commit reachable from no ref answered 200 tonight. Deleting closes the
  easy route and leaves the hard one until the objects expire.
- Scope: 19 branches are 0 commits ahead of main, so deleting them loses nothing. 2 are dated 2026-12-24 and are
  live work. 11 are ahead and older, 5 of those deliberate pre-rebase backups.
- Command, not run: `git push origin --delete <branch>` once per branch. 19 deletions if only the contained ones
  go, 32 if all of them do; 14 of the 32 need their commits landed first.

## 2. Public commit history

- A product source file entered at one commit under a packet path and left the tree at a later one. The bytes did
  not leave with it: the same blob, 2,324 bytes, sits in the tip tree today under a December-12 packet path - the
  retained copy the private record names, with its path - and the anonymous contents API answers 200 with 4,395
  bytes. Both commit ids and the blob id are in the private record.
- So the later removal took out one path, not the file. A second path still serves it, and the first path still
  serves it by sha.
- What deleting gains: a patch can remove the second path. The first is history; nothing in the tree removes it.
- Command, not run: `git rm` the path, commit, push. 1 file, 1 path.

## 3. Public packets, and the tree as it stands

- The tree at main today carries 2,599 `.swift` files across 1,390 distinct blobs: 38,153,902 bytes counted over
  the files as they sit (a second or third copy of the same bytes counted again), 18,442,418 bytes of distinct
  content. By top directory: `returns` 1,024, `packets` 943 across 343 packet directories, `snapshots` 299,
  `rig` 113, `inputs` 108, `tools` 26, `docs` 20, `199ef` 20, `artifacts` 16, `receipts` 14, `native` 14.
- The counts moved since an earlier measurement of the same tree (that commit's id is in the private record):
  2,638 files then, 2,599 now, and the 39 that left were
  all under the packet directories. The numbers below are measured at this tip, not carried over.
- Split by what the path says it is, which is a proxy and is labelled as one: product source 2,263 files
  (1,180 distinct blobs, 15,811,259 bytes of distinct content); the bridge's own tooling under `rig/`, `tools/`
  and `docs/` 159 files (97 blobs); fixtures whose path says fixture 177 files (128 blobs).
- The proxy checked against the content: of the 1,180 distinct product blobs, 994 carry a Swift declaration or a
  product framework import, 186 carry neither, 198 mention a fixture, 50 are under 200 bytes. So roughly five in
  six of the unique files are code, and the rest are fragments - 2,263 is a starting scope, not a verdict.
- Public history has ever added 12,267 distinct `.swift` paths, 3,294 of them under `packets/`.
- Where the 2,263 sit, because "the packets" and "the bridge's own tree" are different things and a decision may
  cover one of them: 801 files (542 distinct blobs, 7,388,338 bytes) are inside the packet directories; 1,462
  files (741 blobs, 9,771,872 bytes) are outside them - `returns` 998, `snapshots` 290, `inputs` 108, `199ef` 20,
  `artifacts` 16, `native` 14, `receipts` 14, `evidence` 1, `src` 1. The larger part of the pile is not in the
  packets: the lab return directories carry more product source than the packets do.

### The gate cannot see these

`tools/check-bridge-no-source.py` looks for a product directory component. On this tree it reports 21 findings,
and every one of them is a stale line in its own allow list: a digest the list still permits that no row carries
any more, since the dispatch table stopped publishing landing commits. None of the 2,599 `.swift` files is among
the 21. So the gate's verdict says nothing about the source in the tree - it measures the shape of a path, and
this run spent its findings on its own list. A `.swift` under `packets/`, `returns/`, `rig/` or `199ef/` has no
product component, so the rule never fires on it. This is the gap that let tonight's witness file in, and it will
let the next one in.

- What deleting gains: a tree patch of the product set stops a future clone from receiving those bytes. It does
  not touch what has already been cloned or fetched, and it does not touch history.
- The desk's lab ledger is counted at 22 cards and 72 rows by main and at 62 rows by the desk. Not reconciled
  here. It counts rows, not files, and it is not the number of files above.
- Command (a), not run: `git rm` the 801 product paths under `packets/`, commit, push. 801 deletions across 343
  packet directories. This is the packet surface on its own.
- Command (b), not run: `git rm` the 1,462 product paths outside `packets/`, commit, push. 1,462 deletions across
  `returns/`, `snapshots/`, `inputs/`, `199ef/`, `artifacts/`, `receipts/`, `native/`, `evidence/`, `src/`. This is
  the bridge's own tree on its own.
- Neither command touches the 159 tooling and 177 fixture files: the bridge's own work is not the leak.

### The one surface that has been closed

The lab named 28 rows of the dispatch record as carrying a private delivery's identity: an archive name, its size
and its digest. Measured at one commit before the fix, 28 of 28 rows carried all three. Measured at one after it
(both commit ids in the private record): 0
rows carry the archive's digest, 0 carry its name, 0 carry its size - and 28 of 28 still carry the public
`PACKET_MANIFEST` digest they are supposed to carry. That last number is the one that says the fix did not
over-delete: a fix measured only by what it removed would have scored deleting the packet's own digest as a
success.

So this is the one surface where the answer is a measurement rather than a decision: closed, and rerunnable in one
command.

- What it does not close: the other three surfaces. A row that stops naming a delivery removes no file from a
  tree and no branch from a repository.

## If nothing is done

- Branches stay: anonymous download of a full product tree stays open, today, without a credential.
- Packets stay: the same, and every new packet that carries a source file adds to it.
- History stays either way. There is no tree edit that removes it; only a repository-level action does.

None of the commands above was run. Deleting a branch is a deletion, and it waits for the owner's word.
