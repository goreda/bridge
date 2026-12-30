# carry-the-modes-api-overload-with-the-upstream-patch-first - the vendored gorav is behind the modes API, and the sync waits for the upstream patch

Block dia-20261230-1228, cut by the croupier on 2026-12-30 at 12:28 +03; card `carry-the-modes-api-overload-with-the-upstream-patch-first`. Module: gor application.
Size S3. integrator: desk
target tree: `goreda/instinct` - two trees, named apart below
toolchain: Swift on the rig (6.0.3, x86-64 Linux) for the target build; macOS for the product measurement
result line: `MODES_API_OK revision=<sha> drift=<cleared> gorav_subtitles_in_deps=<yes|no> call_site=<n> build=<pass|fail|not_run>`
runnable: no - the refresh needs the gorav source and the build needs the rig

**The one sentence this card exists for.** The vendored copy of gorav inside the app does not carry the modes API the
next card needs, and its vendor lock does not match the tree it is supposed to describe.

This card replaces `carry-the-modes-api-overload-into-the-vendored-gorav-and-wire-it`, which is withdrawn: its (a1) told the
seat to clear the drift without saying that the upstream patch lands first, so the seat would have dropped the local
elaboration before the patch arrived and nobody would have noticed.

## TWO BASES, NAMED APART

- main `fb87da3a`: the app manifest is 256 bytes with no `.package(...)` - gorav is NOT in the graph.
- delivery `83dfd4e086`: the same manifest is 6,686 bytes over 86 lines with
  `dependencies: [.package(name: "gorav", path: "Packages/gorav")]` - gorav IS in the graph, with the old copy.

## The API, named so the returning seat cannot bind to the wrong enum

`public static func discover(forVideoPath:searchPaths: [String], mode: Mode) -> Discovery`
- `Mode`: `no` / `exact` / `fuzzy` / `all`.
- `Discovery`: `listed(candidates:)` or `refused(...)`.
- `DiscoveryRefusal`: `directoryUnreadable(String)` or `noUsableBasename`.
The `subFilePathsConfiguredValue: String?` overload is NOT this one: that one leaves the parsing to gorav.

## Acceptance

(a1) Resolve the drift FIRST. The tree's subtitle autoload file is 8,469 bytes / blob `ed0d7078` / sha256
     `b2d8f13d6eb1`; the lock's bytes are 8,300 / blob `bff1b970` / sha256 `916511c7a638`. The difference is in a
     comment block only - `+4/-2`, not one line of code - so replacing it loses no behaviour. `--preserve` is NOT
     used: it silences the drift, keeps the local variant, and the overload still would not arrive.
     The upstream patch lands in gorav main BEFORE this sync. If it has not landed, the local elaboration is dropped
     deliberately, and that is recorded here: the drop is a decision with an order, not a side effect of a sync.
(a2) Then `--revision 7f7f4e15c67ccaece851beff971103d8266f97d1 --write`. The tool refuses drift outright
     (`unrecorded vendor drift`, exit 1 as REFUSED, nothing written), which is why the order matters.
(b) Add `GorAVSubtitles` to `gorDeps` - today only `GorAVEmbeddedShell` and `GorAVCore` are there. Note for the
    returning seat: `GorAVEmbeddedShell` does not build on Linux; `GorAVSubtitles` is Foundation-only, so this entry is
    portability-neutral.
(c) Connect the call site, against the API above.
(d) "Product behaviour measured" happens on macOS, in the owner's installation, and this card will NOT say it at close.

## The pin, and why this one

`7f7f4e15c67ccaece851beff971103d8266f97d1`. Measured: its parent is `cb77c9b582c3b022ac77cded86b3d3e8fef56549` and
`rev-list --count` between them is 1 - the modes API arrives in exactly one commit. `a3825141` is not used: it carries
only the configured-value overload.

## Instrument

`swift build --target GorAVSubtitles` on the rig - 8 seconds, `Build of target: 'GorAVSubtitles' complete!`.
`--product` is NOT used: it builds the whole 937-task graph and did not finish in 100 seconds, which reads as "did not
build" and is wrong.

## Landing condition

Additive only: the `revision` line, the drift resolution, the refresh the tool writes, and the `gorDeps` entry. No
target removed, no target renamed, no platform raised, no tools-version change, no dependency dropped.
