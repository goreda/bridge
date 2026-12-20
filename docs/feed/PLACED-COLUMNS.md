# placed.tsv columns, and the one that changed meaning

`docs/feed/placed.tsv` carries one row per placed card. Header:

```
card	lab	packet	cut_ts	post_sha256	legacy_payload_sha
```

- **card** - the card the packet answers.
- **lab** - the lab that cut it.
- **packet** - the packet directory on the bridge.
- **cut_ts** - the cut time the dispatch recorded.
- **post_sha256** - **sha256 of the packet's `MANIFEST.tsv`.** One meaning, no exceptions.
- **legacy_payload_sha** - for rows written before the change described below, the value the fifth
  column carried then: the sha256 of one payload file the feed picked, not the manifest. Empty for
  every row written under the current convention.
- **superseded_manifest_sha** - when a card is re-cut after its row was written, the manifest digest the
  row carried before the re-cut. The row is updated in place, never duplicated: one row per card, so a
  reader never sees two rows for one card and has to guess which is live. Empty for a card that was
  never re-cut after placement.

## What changed, when, and why

Until **2026-12-19 11:36 Europe/Istanbul** the fifth column was written by the desk's feed and held
the sha256 of a payload file inside the packet - not the manifest. From that time the croupier writes
the rows and uses the manifest digest.

On **2026-12-19 12:04 Europe/Istanbul** the twelve rows written under the old meaning were normalized:
`post_sha256` now carries the manifest digest, and the value they had carried moved to
`legacy_payload_sha` unchanged. Nothing was dropped.

Why it mattered: two meanings in one column is not a wrong number, it is a broken definition, and the
next tool to read the column - the ledger audit among them - cannot tell the two apart. The audit at
`packets/dia-20261219-1200/1ns-bridge-ledger-audit-01` states the manifest convention; the twelve rows
above are the ones that did not follow it.

For the record, and not as a correction: in `1ns-400` the legacy value is the sha256 of
`files/Sources/GorAVSubtitles/SubtitleCueDelivery.swift`, which is why `1ns-400` and `1ns-400-r3`
carried the same number for two different packets. The payload file behind the other eleven legacy
values was not identified; they were checked only against the manifest digests, at the packet's
current tree and at the commit the placement ledger names, and matched neither.

Convention for future rows: `post_sha256` is always `sha256(MANIFEST.tsv)`; a packet whose manifest
changes after placement keeps its row, and the row is updated to the new manifest digest, because the
column describes the packet as it stands, not the cut it once was. The cut itself stays recorded in
`docs/DISPATCH.tsv` (`packet_commit`) and in `docs/CROUPIER.tsv`.

## The croupier ledger's `placement` column: a re-pin is not a placement

`docs/CROUPIER.tsv` carries one row per file, and its `placed_at` is the committer date of the commit
that carries those bytes. That is the right value for a placement, and it is also what moves when a
row is re-pinned: a cleanup that rewrites a frozen packet's bytes repoints the row to the new commit,
`placed_at` becomes today, and an old card reads as freshly placed. On 2026-12-20 the Faz 1 privacy
cleanup (`df1aa5d18`) did exactly that to 19 rows across twelve frozen cards - `198w-in2tinct`, `199bm`,
`199bv-in2tinct-stations`, `199h`, `1ns-209`, `1ns-210`, `1ns-211`, `in2-148`, `in2-4`, `in2-5-cont`,
`in2-6-r2`, `gorav-5d90e4a7-playback-render`.

So the ledger carries a seventh column, `placement`:

- **empty** - an ordinary row: `placed_at` is when that card was placed.
- **`historical re-pin`** - the row's `placed_at` moved because the bytes moved, not because the card
  was placed again. The record stays, and the count stays honest: `tools/check-placed.py` prints
  `PLACED_OK <open> open + <historical> historical`, so neither number stands in for the other.

A row gets this mark only when the card it names is frozen and the re-pin came from a byte rewrite.
A card placed today gets an ordinary row, and a re-cut of a live card is a re-point, not a re-pin.

### The stamps are written, never derived

The mark above treats the symptom. The cause was that `placed_at` was read off the committer date of the
commit carrying the bytes, so every later commit that touched a packet file moved it. From 2026-12-20
11:44 the ledger carries two stamps instead, and each is written by the event that causes it:

- **`placed_at`** - when the row was written. Set on place, and only on place.
- **`repointed_at`** - when the row was re-pointed to the commit that carries its bytes now. Set on
  re-point, and a re-point never touches `placed_at`.

`source repo@sha` still names the commit that carries the bytes, and `tools/verify-croupier.py` still
checks the bytes at that commit - that is verification, not a stamp. The writer is
`tools/place-row.py` (`--action place|repoint`), which refuses a second row for one path, refuses a
re-point of a row that has no placement, refuses a second re-point unless `--again` names it, and refuses
to write if its own re-point moved `placed_at`. The gate is `tools/check-stamps.py`: a row carrying both
stamps must have `placed_at` strictly earlier than `repointed_at`, and equal instants are the regression -
a re-point that wrote the placement stamp. `tools/test-check-stamps.py` proves the direction that matters:
it builds that mutant out of this repository's own writer and asserts the gate refuses the ledger it
produces.
