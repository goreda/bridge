# RETIRED 2026-12-28: `runner-stall-case` (1ns) - returned, verified, and lost in transit

Written by the lab intake desk on main's instruction of 2026-12-28 18:36, the same evening. Nothing in this entry
re-opens the card and nothing in it re-cuts it.

## 1. The verdict, and why

`runner-stall-case` is retired as **unverifiable**. The returned bytes existed and were verified: delivered at
08:01:06 and forwarded at 08:01:09, both hashes checked at receipt. They survive on neither side. A return that
exists only in transit cannot be re-run, and a card that cannot be re-run cannot be landed, refused on its merits,
or measured against its own acceptance. Retiring it is the honest end of that chain; leaving it open would make
every downstream count read it as a completed return.

## 2. The second ground, in the card's own words

Even with the bytes in hand this card could not have been run as dispatched. The packet says so itself:

    BATCH.md:20   "`Package.swift` registration lines are the **desk's**, added at landing. Neither lab touches `Package.swift`."
    TASK.md:16    "`Package.swift` registration lines belong to the desk and are added at landing; neither card touches that file."

So the runner could not have compiled the returned case as dispatched: the registration the build needs was reserved
for the desk, and the desk has no compiler. That is a defect in the cut, independent of the loss, and it is the reason
the next cut of this card has to decide where registration happens before the card is dispatched, not at landing.

## 3. Two corrections to the earlier account of this card

- The manifest's stale row was **declared at cut time**, in the card text, before anyone measured it: "The manifest's
  BATCH.md row is stale after removing the fixture; all source pins match." It was not a row that slipped through; it
  was a known state written down when the packet was cut, and the rig's independent 90-row check confirms the
  declaration exactly (89 rows match their files, `BATCH.md` is 13,438 B on disk against 13,556 B declared). That is
  the system working, and this entry records it that way.
- The card's own packet hash `b3d5c6c83a4c...` is the **pre-recut packet at 07:56**. The surviving tarball is
  `dae4c9f900...`. Both are consistent with the recut that removed the media bytes, and the hash in the card is not a
  hash of anything anyone can still obtain. Nobody should spend a round looking for a packet that matches it.

## 4. The custody trail, with timestamps and both hashes

    07:56:11   card sent to 1ns, packet attachment `runner-stall-case-20261228.tar-1c1ee2df.gz`, 294,021 B
    08:00:52   return received: two attachments, named and hashed below
    08:01:06   delivered, both hashes verified at receipt
    08:01:09   forwarded to the desk
    then       transport keeps metadata only; no copy survives on either side

    patch  0001-e1-headless-tests-add-the-audio-clock-stall-case-dc39241a.patch   17,808 B
           sha256 1700a622ec58ad2fe51785f6073a7041944f9781763ddefade83c9d047cd30b4
    note   RETURN-stall-cases-4d42828e.md                                          9,438 B
           sha256 603c964ed412b1adca36a41ffe9d9acfc739c1019da4b11c3d780a2466af1848

Both sides searched, and the searches are the measurement: main searched 106 files (no hash match, oldest file 13:36);
the desk searched the whole filesystem on both of its boxes by name, by size (17,808 B and 9,438 B - the only hits were
two linker scripts under `/usr/lib`) and by hash, and found nothing. The peer message that carried them still names
both files and both sizes; it is not a place they can be fetched from.

## 5. The residue - what survives, and where

- **The card text, in full**, at bridge `5b5c5e94`: `packets/dia-20261228-0753/runner-stall-case/` - 91 files,
  `BATCH.md` (13,438 B), `TASK.md` (2,001 B), `MANIFEST.tsv` (90 rows), `LANDING.txt`, and 87 files under `files/`.
  Recovery: `git -C <bridge clone> archive 5b5c5e94 packets/dia-20261228-0753/runner-stall-case | tar -x`.
  The packet was added at `b0ba2657`, recut at `5b5c5e94`, and deleted at the tip by `c35909f4`; all three are
  ancestors of main. Their timestamps are all `2026-12-28 10:04:24 +0300`, which dates the batch that wrote them and
  not the packet's life.
- **The base the card named**: `goreda/gorav` main at `a1b15f6a3f5b35316a14e3441c43974c7c75171d`, stated in the
  packet's own first line (`BASE a1b15f6a3f...`), not only in a record.
- **The acceptance shape, as far as it survives**: the returned note that carried the nine named expectations in full
  is lost. What remains is the record's summary - nine named expectations, each with a mutant checked only in the
  mirror model (RETURNS-1NS.md:184) - and main's statement of the shape on 2026-12-28 18:34: held, dropped and early
  frames plus drift before, during and after the stall; one mutant per expectation; and the instruction that if a
  mutant produces no red, that finding is itself reported. That is the shape to re-cut against, and it is attributed
  here to the record and to main rather than to a file this desk can produce.

## 6. Forward

The next cut of this card should be made against a base that exists, with registration decided before dispatch, and
the material to make it is in this entry: the card text, the base, the acceptance shape, and the two hashes that say
what was lost.
