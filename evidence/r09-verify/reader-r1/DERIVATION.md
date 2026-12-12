# R09-VERIFY reader emission r1 - derivation record

Derived 2026-12-12 by the bridge desk from the two source files main supplied. This record
exists so the run can be read later without the desk's transcript: what was derived, from
which bytes, in which order, and what was deliberately not claimed.

## The edition, because the pinned bytes no longer exist

The criterion pins `MenuActions.swift` raw sha `8f462870...` (48,855 B) and
`TorrentManager.swift` raw sha `02b1c1ff...` (26,762 B). Main reported that those raw on-disk
copies were lost on 2026-12-11 and that the files in hand are the later edition recorded in
`MANIFEST.tsv` as `PROJECT_EDITION_CHANGED`. The desk derived from those, and the emission
carries their identity at its head:

- `bce-MenuActions-57982d24.swift`, 48,855 B, sha256 `84baba0675110955780e7366111d8f238013537a0a0075dd96e483e561ea09fd`
- `bce-TorrentManager-a13e39f4.swift`, 26,721 B, sha256 `8e73f221cdcec9bd89e50e360b74cfb5a8e0c65a1fbdf5ad1fff367b3e418180`

Neither file contains a CR byte and both end with a single LF. **So this run is method
evidence with the edition recorded, not a historical comparison**: the pinned bytes are not
available to anyone, and the desk makes no claim about what the author TSV does or does not
contain.

## The criterion's own line citations, checked against this edition

The criterion names three positions. Each was read in this edition rather than assumed:

| cited | content in this edition | verdict |
| --- | --- | --- |
| `TorrentManager.swift:353` | `self?.restoreDefaultProfile()` | same content |
| `TorrentManager.swift:375` | `self?.playMedia(url: url, title: self?.torrentTitle ?? "Torrent", startPos: pos)` | same content |
| `MenuActions.swift:898` | `if isTorrent { cmds.append(#"{"command":["set_property","pause","no"]}"#) }` | same content, and the criterion's worked example verbatim |

None of the three has drifted in this edition.

## The rows, and how each was decided

Class (a), `PARAMS body (STREAM block, baseline 353 first)` - inside the STREAM block, after
`restoreDefaultProfile()` at 353 and before the `playMedia` call at 375:

| line | param_key |
| --- | --- |
| 354 | cache |
| 355 | cache-secs |
| 356 | cache-pause-initial |
| 357 | demuxer-readahead-secs |
| 358 | demuxer-max-bytes |
| 362 | hwdec |
| 363 | cache-pause |
| 364 | vd-lavc-skiploopfilter |

Excluded from that block, with the reason: **348** sits before 353; **476** and **477** are
outside the STREAM block; **359 to 361** are comment lines.

Class (b), torrent-branch-owned - inside `playMedia`, within or guarded by `isTorrent`:

| line | param_key | class prose |
| --- | --- | --- |
| 868 | network-timeout | `torrent-branch-owned (playMedia isTorrent), NOT PARAMS body` |
| 898 | pause | `torrent-branch-owned (playMedia isTorrent, post-loadfile), NOT PARAMS body` |

**873 to 883 and 885 to 887 are not torrent rows**: they sit in the `else` branch of
`if isTorrent` (pixeldrain and generic baselines). **851, 855, 891, 894 and 896** are outside
any `isTorrent` guard. 855 is also a call spanning two physical lines, which clause 10 would
refuse - it never becomes a row, so no FAIL line arises from it.

## Ordering

The criterion does not pin the order of the emission. The desk applied: class (a) rows first
in source order, then class (b) rows in source order - the reading that matches the
vocabulary's own phrase "baseline 353 first". The rule is written at the head of the
emission so a later reader does not have to infer it.

## Self-check of the emission

Parsed against the criterion's own parser rules: 6 TAB fields per record; 0 CR bytes; a
single terminating LF; `line` matching `[1-9][0-9]*`; `ownership` and `skip_rule` equal to
the controlled-vocabulary strings byte for byte; no comment or blank line emitted as a
record. **No FAIL line was produced by the derivation.**

- emission: `R09-VERIFY-reader-r1.tsv`, 2,709 B, sha256 `b1f459c48bc8180381a9142ea5e99faf4beda55f9203e39b86aba4b45e5aa612`
- 10 data rows plus the schema header row.

## The declaration, verbatim, and the exposure line under it

> I had not seen criterion `f7fad766` or any row count for this artifact before this packet.
> No row count was given to me in the packet, in the return path, or in any message about
> it. I derived the rows, the class assignments and the rule from the pinned source bytes.

**Exposure line, in the reader's own words:** the declaration's last sentence does not hold
for this run - the pinned bytes exist nowhere, and the rows above were derived from the
edition whose two sha256 values are recorded at the top of this file. The reader also saw the
string `f7fad766` before this packet, in `evidence/comp4-lane/external-inventory.json`, as
the sha256 of the criterion draft's path; that file was not opened and no row count was seen.
The rest of the declaration stands unchanged.

## What this record does not claim

No comparison with the author TSV was performed and none is claimed, in either direction. A
difference, if one exists, may be a difference of edition, and the reader cannot tell which.
