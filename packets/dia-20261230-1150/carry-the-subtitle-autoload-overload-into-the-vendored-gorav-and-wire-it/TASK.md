# carry-the-subtitle-autoload-overload-into-the-vendored-gorav-and-wire-it - the vendored gorav is one revision older than the overload

Block dia-20261230-1150, cut by the croupier on 2026-12-30 at 11:50 +03; card `carry-the-subtitle-autoload-overload-into-the-vendored-gorav-and-wire-it`. Module: gor application.
Size S3. integrator: desk
target tree: `goreda/instinct` - two trees, named apart below
toolchain: Swift on the rig (6.0.3, x86-64 Linux) for the target build; macOS for the product measurement
result line: `VENDOR_OVERLOAD_OK revision=<sha> gorav_subtitles_in_deps=<yes|no> call_site=<n> build=<pass|fail|not_run>`
runnable: no - the vendor refresh needs the gorav source and the app package build needs the rig

**The one sentence this card exists for.** The vendored copy of gorav inside the app is pinned one revision BEFORE the
overload that the next card needs, so the work that shipped upstream is not in the app and no card downstream of it can
see it.

## TWO BASES, NAMED APART, because one base sentence sends this card the wrong way

- main `fb87da3a`: the app's package manifest is 256 bytes with no `.package(...)` at all - gorav is NOT in the graph.
- delivery `83dfd4e086`: the same file is 6,686 bytes over 86 lines and carries
  `dependencies: [.package(name: "gorav", path: "Packages/gorav")]` - gorav IS in the graph, but the vendored copy is
  old.

A worker who runs this card against main re-creates a connection that already exists in the delivery tree and never
sees the real gap.

## The measured chain, four links

1. `Packages/gorav` is a COPY, not a submodule: no `.git`, no `.gitmodules`, the manifest is a plain file.
2. The refresh tool is `archive/gor/tools/sync-gorav-vendor.py` (28,329 bytes, 413 lines). `--revision` is required
   (line 397; 407 says "--source-repo and --revision are required unless --check is used"). The tool does NOT pull
   "latest main": it resolves the sha you give it and writes `engine_commit` and `engine_full_tree` into
   `source-lock.json`.
3. Today's pin: `Packages/gorav/source-lock.json` (82,441 bytes, 676 lines), `repository: goreda/gorav`,
   **`revision: acf1098007ded7c7596b7387d8fcee36ddf4c78c`**, 651 file hashes plus 2 `preserved_local`.
4. And that revision's file is exactly the old one: `SubtitleAutoLoad.swift` at `acf10980` is 8,300 bytes, 171 lines,
   blob `bff1b970` - the same bytes as the 1ns-280 card's base `053d69cda9`. One signature, `discover(forVideoPath:)`,
   no list parameter. The vendor pin sits exactly one revision before the overload.

PROVENANCE OF THESE NUMBERS, stated because it decides how much they are worth: they were measured on the delivery
tree by the desk and the 1ns seat on 2026-12-30 between 11:44 and 11:49. The desk's own clone does not carry
`83dfd4e086`, so the desk could not re-verify them here; the returning seat is expected to reproduce them at the pin
and to say so if any one of them does not hold.

## Acceptance, three steps, and a fourth that this card will not claim

(a) Update `revision` in `source-lock.json` to `a3825141c1` and refresh with
    `--revision a3825141c1 --write`. That commit is chosen because it is the one 1ns-280 landed; the newest main
    (`7f7f4e15`) is further ahead and would bring changes this card has no evidence for. **A pin is written to the
    commit that carries the change, not to the newest one**, so it can be reverted and traced to a card.
(b) Add `GorAVSubtitles` to `gorDeps` - today only `GorAVEmbeddedShell` and `GorAVCore` are there.
(c) Connect the call site.
(d) "Product behaviour measured" happens on macOS, in the owner's installation, and this card will NOT say it at close.

## Instrument

`swift build --target GorAVSubtitles` on the rig - 8 seconds, `Build of target: 'GorAVSubtitles' complete!`.
`--product` is NOT used: in this package it does not select a target, it builds the whole 937-task graph and did not
finish in 100 seconds, which reads as "did not build" and is wrong. The rig has already answered this question:
`GorAVSubtitles` builds on Linux.

## Landing condition

The change to the vendored tree reaches delivery only as an ADDITIVE diff: the `revision` line, the refresh the tool
writes, and the `gorDeps` entry. No target removed, no target renamed, no platform raised, no tools-version change, no
existing dependency dropped. The diff shows that; the claim does not.
