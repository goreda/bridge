# implement-media-title-display-reads-the-property

Project: gor. Kind: measure.
Base: gor 2ddfc14e

One claim, carried as bytes: at this base the title shown for the playing media comes from the mpv property
`media-title` read by the controller, not from the observation surface's own `mediaTitle` key.

**The display chain.** `PPController.swift:3000` reads `results["media-title"] as? String`, `:3006` sets the window
title with `spineUI.setTitle(t)` (unless the title is URL-like or an IPTV channel title is set), and `:3008` caches
it in `lastMediaTitle`, declared at `:1059`. That cache is what later consumers use: the OpenSubtitles search
(`:2234`) and the PGS path (`:3180`).

**The fallback.** `SubtitleView.swift:1674` derives the title from the file path when no title is supplied:
`parseMediaTitle(mediaTitle:filePath:)` takes the passed title when it is nonempty and otherwise uses
`URL(fileURLWithPath: filePath).deletingPathExtension().lastPathComponent` (`:1677`). The publisher of the key
carries its own fallback as well: `GorAVEmbeddedSession.swift:1681` publishes `md["title"] ?? titleFallback` and
`:1683` publishes `titleFallback` when there is no metadata snapshot.

**The key.** `ObservationSurface.swift:31` declares `case mediaTitle = "media-title"`; the gor-side mirror is
`EngineObservation.swift:35`, its field is `:78`, and `:134` is the single write into engine state,
`state.mediaTitle = string(.mediaTitle)`. The carried display ranges hold no read of that field: the display path
takes the mpv property.

The desk's grep over this snapshot finds `state.mediaTitle` once, as that write, and no read of it; a tree-wide
reader census is the desk's measurement and not a claim this packet's bytes can settle.

## What this packet checks, and what it does not

Eleven checks: the baseline slice's bytes, line count and digest; the property read and the title set in the display
block; the cache write and the field it writes; the absence of a key read inside the carried display ranges; the
single store write; the publisher's two branches; the path-derived fallback; the pinned bytes of the six carried
ranges; the eight named anchor lines; and two arms that show the checks can fail (a changed display line flips the
property check, and a key read placed in the display range flips the absence check).

The packet carries ranges, not whole product files, and it does not run the product: the product is NOT_RUN.

## The claim's fields

`files/claim-fields.txt` names the fields this claim turns on - `media-title`, `state.mediaTitle`, `parseMediaTitle`,
`titleFallback`, `spineUI.setTitle` - and `files/check.py` reads each of them out of the carried ranges.

**Deliverable.** One patch, `implement-media-title-display-reads-the-property.patch`, carrying the display chain and
its anchors over the tree at `2ddfc14e`, the acceptance tests named above, and exactly one LEDGER row.

**What this image is.** A measurement, not a change: the packet carries the baseline surface whole and five source
ranges with line digests, and no implementation is supplied. The product is NOT_RUN.

Executable acceptance: the desk runs `bash run.sh` and its output stands alone. The lab delivers a patch applicable to `2ddfc14e`, the acceptance tests named above, and one LEDGER row.
