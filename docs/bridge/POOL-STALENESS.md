# Proposal: a pool row's ground is re-read, and a changed file marks it stale

At this cut, the line that matters before any count of candidates: **171 rows - 15 valid by digest over 3 files, 156
unread (UNKNOWN), 19 stale by hand.** The rest of this page is how that line stops being a one-off measurement.

Status: APPROVED by main 2026-12-21 22:58, with the three conditions this page states as parts 1-3. The sweep itself is
not implemented in this patch: the only change to `docs/feed/pool.tsv` here is the three rows the same approval moves to
`cut`, naming the card that now carries them. The pool's columns and state set are unchanged.

## The defect

Every one of the pool's 171 rows already carries the digest of the file it was mined from: `base_sha256` is filled on
171 of 171 rows, `file` on 171, `product_ref` on 171. Nothing re-reads them. `stale` is a state a person sets by hand at
cut time (19 rows carry it today), so a row can name bytes the tree no longer carries and still read `candidate` until
someone notices - which is exactly the `mail-status-answer` failure rule 163 records, one ledger over.

## The proposal, in three parts

1. **The row's ground is its own digest.** A sweep re-hashes the file each row names, at the ref its `product_ref` names,
   and compares that to `base_sha256`. No new column: the ground is already written down.
2. **A changed file marks the row stale, automatically.** On a mismatch the row's `state` becomes `stale` - the state
   already exists, so nothing new is invented - and its `note` gains one line naming both digests and the ref that was
   read. A row whose ref cannot be resolved (a snapshot the desk no longer holds, a `vendored:` ref with no bytes behind
   it) is `UNKNOWN`, never silently valid. The row's own text is never rewritten: a stale row still says what it claimed.
3. **It runs where the rows are cut.** The sweep is a read over the pool plus one `git show | sha256sum` per distinct
   file; it prints one line per row that changed state and nothing per row that did not.

## Cost, measured on this box

`git show <commit>:<path> | sha256sum` over 97 files: 263 ms, 2 ms per file. The pool is 171 rows over 97 distinct
files, so a full sweep is about 0.2 s of hashing if each file is hashed once, or 0.35 s if it is hashed per row. A sweep
at every cut is cheaper than one mis-cut card.

## Today's numbers, measured at this cut

- 171 rows: 125 `candidate`, 15 `cut`, 19 `stale`, 12 `rejected`; 97 distinct files.
- Refs: 150 rows name `snapshot:gorav-4b651d8d-modules@4b651d8d`, 20 name `vendored:gor`, 1 names `gorav 7a3532387`.
- Valid today by digest: **15 rows over 3 files** - `Boundary.swift` (`6a206697`), `PhotonExportReadbackCore.swift`
  (`336bfb99`), `SRTParser.swift` (`56613088`) - because those are the only pool files whose current bytes the desk holds
  and re-hashed at this cut; each row's `base_sha256` equals the digest of today's bytes.
- UNKNOWN today: **the other 156 rows**, whose files the desk does not hold. They are not valid and they are not stale;
  they are unread, and the sweep above is what turns each one into a measured answer.

## What it does not do

A digest match says the row's ground is the bytes the tree carries. It says nothing about the row's claim - the pattern,
the line, the consumers - and it does not re-measure any of them. It also does not decide a verdict: a stale row is
re-mined or re-cut by a person, exactly as today.
