# pack-stream-inventory-fixtures: the 24-entry pack of the stream-inventory fixtures

Cut 2026-12-31 08:55 +03 by the croupier seat, from the desk's spec
(`stream-inventory-fixtures-pack-spec-2026-12-31-cb1f355c.md`) and its row-by-row list
(`stream-inventory-fixtures-pack-24-e15b7576.tsv`). Both are cut input: the desk holds no bytes of this set, and
every repository fact below is measured on the bytes at
`f7204808507604f553415890c6eaa5a6d19b569f` (`refs/heads/lane/grain/mask-presented-frame` in `goreda/instinct`).

## What this packet carries

- **24 entries**, **716,872 bytes**, over **22 distinct blobs** (`w.mp4`/`o_plain.mp4` share one blob, and `w.ts`/`o_plain.ts`
  share one).
- Under `files/StreamInventoryFixtures/`, which mirrors `archive/gor/Tests/gorTests/StreamInventoryFixtures/`.
- The cutter re-checked the desk's 26 rows against the tree at that rev before cutting: 26 rows, 0 mismatches, and the
  24 rows with `excluded=no` total exactly 716,872 bytes over 22 blobs. Each copied file was then re-read and its git
  blob sha compared to the row: 24 checked, 0 bad.

## What does not go in, named rather than dropped

| entry | bytes | why excluded |
| --- | --- | --- |
| `att.mkv` | 232,007 | embedded `NotoSansTelugu-CondensedThin.ttf`, 189,148 B, sha256 `daa18a42e44db44a1f9355359444689041e26bfb6df56e1560dff6b779ed8ea8` |
| `aac/att.mkv` | 15,445 | embedded `f.ttf`, 5,000 B, sha256 `8c3ddfc8187da5aca4f9bcd7e17e7b278d3fb5deb868946de022c9c2f4cd8d6d` |

Neither is re-encoded to strip the attachment: a font inside a media container is still a licensed font, and stripping
it would edit a fixture the tests compare bytes against.

## Provenance and licence

Provenance and licence: unrecorded in the tree.

Measured basis: zero hits for `licen[cs]e|attribution|source of|downloaded|captured|synthetic` inside the directory;
`streams.json` and `w.mp4.json` are ffprobe dumps, not provenance records; the only tracked files that name the
directory (`archive/gor/Package.swift`, `StreamInventorySmokeTests.swift`, and four architecture TSVs) state no origin.
An absent record is not a clean licence.

## Personal data, at container level

Checked at container level: 0 of 23 containers carry a location or GPS tag; one personal-looking tag, `title='T'` in
`a.mkv`; four containers carry one subrip cue each, text `hi`, 00:00:00.023 to 00:00:01.023. This does not measure the
media content itself.

## Container scan

23 of 23 containers read, `unmeasured=0`: 21 clean, 2 red. No container was skipped, and a container the gate could
not read would have printed NOT_MEASURED rather than clean. The scan is `tools/check-media-attachments.py` in this
repository, unchanged.

Standing rule for this directory: the gate runs over the whole set again if any container is ever added to it. A set
that grew after a scan is unmeasured at the new entry, whatever the earlier scan said.

## Size

The 26-entry directory's archive figures are `tar` 993,280 B (the tree's blob total is 964,324 B, so the tar carries
28,956 B of headers and padding), `tar.gz -9` 664,980 B, `tar.xz -9` 164,204 B. Those describe the directory, not this
pack.

**This pack's own archive, measured by the cutter over `files/StreamInventoryFixtures/` as it travels:**

| archive | bytes |
| --- | --- |
| `tar` | 747,520 |
| `tar.gz -9` | 538,418 |
| `tar.xz -9` | 98,988 |

Command: `cd <this packet> && tar -cf - files/StreamInventoryFixtures | <compressor> | wc -c` (gzip -9 / xz -9).

## What is still open

- Licence: unrecorded in the tree, and that is the recorded state, not a pending check.
- The pack's archive figures are a measurement of this packet's `files/` tree, not of the source directory.

## Acceptance

This packet is `packets/dia-20261231-0855/pack-stream-inventory-fixtures`, and its acceptance is written for that
directory and for no other.

What decides this card: the lab desk receives the pack and measures it against its own spec - 24 entries, 716,872
bytes, 22 distinct blobs, the two containers with embedded fonts absent, and `run.sh` printing
`STREAM_INVENTORY_PACK_MEASURED entries=24 bytes=716872 blobs=22` with a `source=packet=` line naming this directory.
The card is accepted when the desk's own measurement of the shipped bytes agrees with those numbers, and it is
`not-accepted` when any of them disagrees, with the disagreeing number named. Nothing else is in scope: this packet
carries fixtures and their measurement, and it lands no product source.
