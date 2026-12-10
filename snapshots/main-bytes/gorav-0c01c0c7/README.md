# Main-bytes snapshot of Sources/GorAVSubtitles

This is the subtitle module exactly as it exists on gorav main at the commit named in
`MAIN-SHA.txt`. It exists because the rest of the bridge is a per-card archive: cards are cut
against card bases, so a card cut from the bridge can be cut against bytes main never had.

**This is not a card base.** Nothing here is a candidate, a return or a packet. If you need the
bytes a card was cut against, use the card's own `files/` directory; if you need the bytes main
carries today, use the snapshot whose directory name is the main sha you are working from.

## What is in it

- `Sources/GorAVSubtitles/` - the 17 files, extracted from `git archive` of that commit.
- `gorav-<sha12>-Sources-GorAVSubtitles.tar` - the archive they came from, kept so the snapshot
  can be re-verified without the gorav clone.
- `FILES.tsv` - path, bytes, sha256 and git blob sha1 for every file.
- `MAIN-SHA.txt` - the commit, its subject, when it was captured, the exact command, and the
  archive's sha256.

## How it is refreshed

A new directory `snapshots/main-bytes/gorav-<sha12>/` is added whenever gorav main moves, and the
old ones are left in place. The path carries the sha on purpose: a snapshot cannot quietly become
stale, because it never claims to be "latest". Nothing personal is in this module; it is product
source and it is already delivered to the owner's machine.
