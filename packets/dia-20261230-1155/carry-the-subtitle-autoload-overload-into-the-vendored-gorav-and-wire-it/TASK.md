# carry-the-subtitle-autoload-overload-into-the-vendored-gorav-and-wire-it - the vendored gorav is behind the overload, and its lock does not match the tree

Block dia-20261230-1155, cut by the croupier on 2026-12-30 at 11:55 +03; card `carry-the-subtitle-autoload-overload-into-the-vendored-gorav-and-wire-it`. Module: gor application.
Size S3. integrator: desk
target tree: `goreda/instinct` - two trees, named apart below
toolchain: Swift on the rig (6.0.3, x86-64 Linux) for the target build; macOS for the product measurement
result line: `VENDOR_OVERLOAD_OK revision=<sha> drift=<cleared|recorded> gorav_subtitles_in_deps=<yes|no> call_site=<n> build=<pass|fail|not_run>`
runnable: no - the refresh needs the gorav source and the build needs the rig

**The one sentence this card exists for.** The vendored copy of gorav inside the app does not carry the overload the
next card needs, and its vendor lock does not match the tree it is supposed to describe.

## TWO BASES, NAMED APART

- main `fb87da3a`: the app manifest is 256 bytes with no `.package(...)` - gorav is NOT in the graph.
- delivery `83dfd4e086`: the same manifest is 6,686 bytes over 86 lines with
  `dependencies: [.package(name: "gorav", path: "Packages/gorav")]` - gorav IS in the graph, with the old copy.

A worker who runs this against main re-creates a connection that exists and never sees the real gap.

## The API this card is about, named so the returning seat cannot bind to the wrong enum

`public static func discover(forVideoPath:searchPaths: [String], mode: Mode) -> Discovery`
- `Mode` is the sub-auto mode: `no` / `exact` / `fuzzy` / `all`.
- `Discovery` is `listed(candidates:)` or `refused(...)`.
- `DiscoveryRefusal` is `directoryUnreadable(String)` or `noUsableBasename`.
The earlier `subFilePathsConfiguredValue: String?` overload is NOT this one: that one leaves the parsing to gorav.

## THREE STATES OF THE FILE, measured

- lock `acf10980`: 8,300 bytes / blob `bff1b970` / sha256 `916511c7a638` - the lock's own line, consistent with its own
  revision.
- delivery tree `83dfd4e086`: 8,469 bytes / blob `ed0d7078fd41` / sha256 `b2d8f13d6eb1` - DRIFT, 169 bytes.
- gorav `7f7f4e15` (the new pin): 21,456 bytes / blob `27d467e6` / sha256 `b1c26e8c6ebe`.

## The pin, and why this one

`source-lock.json`'s `revision` becomes `7f7f4e15c67ccaece851beff971103d8266f97d1`, refreshed with
`--revision 7f7f4e15c67ccaece851beff971103d8266f97d1 --write`.
Measured, not asserted: `7f7f4e15^` is `cb77c9b582c3b022ac77cded86b3d3e8fef56549` and `rev-list --count` between them
is 1 - the signature arrives in one commit. `a3825141` is NOT used: it carries only the
`subFilePathsConfiguredValue` overload, and the list overload is not there.

## Acceptance

(a1) Resolve the drift FIRST. The refresh tool refuses drift outright - `refresh()` raises
     `unrecorded vendor drift`, the run exits 1 as `REFUSED`, and nothing is written; `--preserve` and `--accept-base` do
     not open it. So the tree's file is either replaced with the lock's bytes or the drift is recorded deliberately, and
     the card wants to see which.
(a2) Then refresh to the pin above.
(b) Add `GorAVSubtitles` to `gorDeps` - today only `GorAVEmbeddedShell` and `GorAVCore` are there.
(c) Connect the call site.
(d) "Product behaviour measured" happens on macOS, in the owner's installation, and this card will NOT say it at close.

Step (a) is two steps and not one command: the tool refuses drift by design, which is measured, not assumed.

## Instrument

`swift build --target GorAVSubtitles` on the rig - 8 seconds, `Build of target: 'GorAVSubtitles' complete!`.
`--product` is NOT used: it builds the whole 937-task graph and did not finish in 100 seconds, which reads as "did not
build" and is wrong.

## Landing condition

Additive only: the `revision` line, the refresh the tool writes, and the `gorDeps` entry. No target removed, no target
renamed, no platform raised, no tools-version change, no dependency dropped. The diff shows it; the claim does not.
