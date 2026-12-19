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
