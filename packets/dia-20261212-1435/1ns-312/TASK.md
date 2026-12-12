# 1ns-312 - the magnet window: three defects in one file, each with its own measurement

Block dia-20261212-1435. Size M1. Base: `goreda/instinct` @ `mac-source-sync-20261103`,
`archive/gor/Sources/gor/Media/Torrent.swift` (3,571 lines as read 2026-12-12 14:33 through the API; the
extractor appends one newline, so no file digest is claimed). `MagnetBrowser.swift` is **not** the live
file - 53 copies, six versions, no target - and is not touched here.

Provenance: the owner's magnet panel report: uindex comes back empty, uindex priority is lost, zero-seeder
rows are hidden. Three items, three measurements, three verdicts, because they fail in three places.

## Item 1 - uindex rows never reach the window

`MagnetUIndexProvider` (**:1332**) fills the page through a real WebKit route (**:1443-1451**) because
uindex.org sits behind a Cloudflare managed challenge (**:1007**), and the rows are extracted by the
`collectJS` string at **:1176**. Two things can produce an empty window: the extraction yields nothing, or
the rows arrive and are dropped later.

**Measurement:** the merge already counts what it drops - `skippedRows["_merge"]` in `merge` (**:1870**),
named on the status line. Push a saved uindex listing through the extractor, then through `merge` with the
other providers' rows, and read the counter:
- extracted **0** -> the defect is the extraction at :1176 (selectors no longer match the page);
- extracted **N > 0** and `_merge` drops them -> the defect is the merge's magnet-URI/hash check.
Different fixes, so the card accepts only the one the counter shows.

## Item 2 - uindex priority is lost in the merge

`sourceRank` (**around :1895**) returns `0` for `uindex`, `1` otherwise, and `sortRows` (**:1914**)
tiebreaks by seeds. The comment at **:1869-1875** records the failure: a cut that ranks by seeds alone drops
a late provider's rows **before** the sort can put them first, which is why uindex sometimes showed nothing
on a big merge.

**Measurement:** with a mixed row set where uindex arrives **last** and carries fewer seeds, the first row
of the merged, sorted window must have `source == "uindex"`. Acceptance: the same fixture run twice - uindex
first, then uindex last - gives the same leading source and the same row set.

## Item 3 - a zero-seeder row is hidden instead of shown

`keepsSeeds` (**:1774**) returns `best > 0`, so `best == 0` is filtered out by `seedFiltered` (**:1778**).
Zero seeders is a fact about the swarm, not a reason to hide the row: the owner cannot tell "no such
torrent" from "nobody is seeding it".

**Measurement:** a fixture row with `seeds: 0` and a live magnet appears in the window with `0` in the seed
column. Today it does not appear. Acceptance: it appears, and the rows shown equal the rows that passed the
title filter.

## Acceptance, one line per item

1. the `_merge` counter names which of the two failures it is, and that failure is fixed;
2. the leading source is `uindex` regardless of arrival order;
3. a zero-seeder row is shown with `0`, not dropped.

## Base red first

All three are red on the base: (1) prints 0 extracted or a non-zero `_merge` drop count, (2) leads with a
non-uindex source when uindex arrives last, (3) shows one row fewer than the title filter passed. The base
log shows all three reds before any goes green.

## NOT_RUN

- **The WebKit page route (**:1443-1451**) is macOS-only**; the desk cannot run it and does not claim to.
  Item 1 uses a saved listing fixture; if the extraction needs the live page, that part is `NOT_RUN
  (macOS)` and covers only that part.
