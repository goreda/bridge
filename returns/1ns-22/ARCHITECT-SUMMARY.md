# WL-14 vendor refresh: summary of returns/1ns-22 for the architect ruling (written by the bridge desk; the lab's read-only review is VENDOR-REVIEW.md)

Status: 1ns-22 was read-only and ran without FILELIST.txt, which does not exist (WL-14 waits for the ruling re-baseline vs additions-only). The review is a map of what each ruling would touch. Facts below are the lab's own, read-only, not re-verified by the desk (row 1ns-24 rechecks the numbers).

## What the refresh script does (tools/sync-gorav-vendor.py, read as text)
- Writes only Package.swift, Sources/, Tests/, Shaders/ files with .swift .c .h .metal .modulemap .lua, plus tools/p27-frame-tap-test.py, into Packages/gorav.
- Refuses upstream removals and unrecorded drift. Keeps a local overlay only if passed with --preserve, otherwise it refuses with "unapproved local overlay".

## Facts that bear on the ruling
- gor side Packages/gorav: 433 files. gorav snapshot: 878. Both: 412. Only in gor: 21 (all local additions, e.g. chapter-menu, keypress, minimize-route, stereo transport files; plus source-lock.json and tools/p27-frame-tap-test.py). Only in gorav: 466 (mostly Tests/labs/*, 88 of them in p-a6-r1).
- 34 paths exist on both sides with different sizes. gor is larger for the big ones (MetalPresenter 82,912 vs 34,252; MetalRenderer 134,163 vs 99,470; GorAVEmbeddedSession 112,352 vs 90,918; AudioUnitSink 93,618 vs 74,671). A re-baseline would overwrite those local changes; additions-only would keep them. Size alone does not say which side is newer.
- Two revision pins differ: source-lock.json says cf3e3f17...; the snapshot manifest says source_commit 2ddfc14e.... Not reconciled by the lab.
- A plain refresh would REFUSE because of the 21 gor-only overlays unless each is listed with --preserve.
- VENDOR.md records a vendor freeze since 2026-09-26 ("no vendor code/style changes in M1"). If the refresh is gorav only, Resources/vendor needs no change except the items below.

## What must not go on a public bridge (any ruling), by path
Binaries: two ffmpeg tarballs (about 11 MB each), Resources/vendor/mus2/mus2 (Mach-O, 9 MB), _icon.psd, depth-analysis npz/mp4/dzc. Licensed fonts: DMTLLVIPWeb (two copies), Ackerhof.otf, Exposure-VAR.ttf, Milling-TriplexVAR.ttf. photon-grain.lua (grain hold). Two node_modules trees (mega_relay, webtorrent-cli). Generated logs and run evidence under Tests/ (measurement logs, Evidence json 1 to 1.5 MB each). Python bytecode.

## The question for the architect
Re-baseline (take the gorav side, 466 additions and 34 changes, keep nothing local without --preserve) or additions-only (add the 466 and leave the 34 size-differing files alone)? Under either, the script's extension filter drops the .md/.sh/.py/.ass/.srt runners and fixtures, so those need an explicit add rule.

## Addendum 2026-12-07 ~17:00 (from returns/1ns-24, second reading, all EXECUTED by the lab on Linux)
The counts in this summary were rechecked: 433 / 878 files, 412 common, 21 gor-only, 466 gorav-only, 34 size-differing paths with identical byte values. Binary, archive and licensed-font sizes match. Caveat: the gorav side holds 11 symlinks (Tests/CaptureStats/*.swift 8, cache-parity-tests 3); the 878 and 466 count regular files only (with symlinks 889 and 477). The ruling re-baseline vs additions-only is still open.
