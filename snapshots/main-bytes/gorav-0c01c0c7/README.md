# Main-bytes snapshot of Sources/GorAVSubtitles, Sources/GorAVPlaybackCore and Sources/GorAVMetalPresenter

These are the three modules exactly as they exist on gorav main at the commit named in
`MAIN-SHA.txt`. The directory exists because the rest of the bridge is a per-card archive: cards are
cut against card bases, so a card cut from the bridge can be cut against bytes main never had. Of the
17 subtitle files on main, only 8 had a byte-identical copy anywhere on the bridge before this
directory existed, and the playback and render packets are keyed to an older commit (5d90e4a7), so
they can serve as a map but not as a base.

**This is not a card base.** Nothing here is a candidate, a return or a packet. If you need the
bytes a card was cut against, use the card's own `files/` directory; if you need the bytes main
carries today, use the snapshot whose directory name is the main sha you are working from.

## What is in it

- `Sources/GorAVSubtitles/` - 17 files, extracted from `git archive` of that commit.
- `Sources/GorAVPlaybackCore/` - 99 files, same command, same commit.
- `Sources/GorAVMetalPresenter/` - 20 files, same command, same commit.
- `gorav-<sha12>-Sources-<module>.tar` - one archive per module, kept so a snapshot can be
  re-verified without the gorav clone.
- `FILES.tsv` - path, bytes, sha256 and git blob sha1 for every file, 136 rows.
- `MAIN-SHA.txt` - the commit, its subject, when each module was captured, the exact command, and
  each archive's sha256 and size.

## How it is refreshed

A new directory `snapshots/main-bytes/gorav-<sha12>/` is added whenever gorav main moves, and the
old ones are left in place. The path carries the sha on purpose: a snapshot cannot quietly become
stale, because it never claims to be "latest". A module added to an existing directory keeps that
directory's sha, so the module set can grow without renaming anything. Nothing personal is in these
modules; it is product source and it is already delivered to the owner's machine.
