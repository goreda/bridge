# implement-unreadable-directory-is-not-an-empty-folder

Project: gorav. Kind: change (one behaviour in `Sources/GorAVSubtitles/SubtitleAutoLoad.swift`).

Base: gorav 4b651d8d

The ask, from the desk's own read of `4b651d8d` (`SubtitleAutoLoad.swift:31-37`; the pool rows on this file are stale at this
base): `discover(forVideoPath:)` answers `[]` for a folder it could not list and for a folder with no sidecars alike, and its
own doc comment declares that on purpose: "an empty result is a fact (no sidecars), never an error". The caller
`SubtitleSidecarSession.reload` (`SubtitleSidecarSession.swift:57`) then shows the viewer "no subtitles" over a folder the
process was never allowed to read - a permissions problem reported as an absence.

Pre-check, as each cut carries one: `grep -rn 'unreadableDirectory\|noUsableBasename\|Discovery' Sources/GorAVSubtitles` on
`4b651d8d` answers nothing, and `discover` has one answer for both facts.

## What the change must do

1. Name the refusal. `SubtitleAutoLoad.Discovery` is `.found([Candidate])` or `.refused(DiscoveryRefusal)`, and
   `DiscoveryRefusal` separates `noUsableBasename` (no sibling can be named) from
   `unreadableDirectory(path: String, reason: String)` (the folder could not be listed; the case carries the folder and what
   the system said).
2. `discoverOutcome(forVideoPath:) -> Discovery` is the named read: a folder that cannot be listed is
   `.refused(.unreadableDirectory(path: listDir, reason: error.localizedDescription))`, caught at the `contentsOfDirectory`
   call, not inferred later from an empty array.
3. Keep the shipped read, with one exception the patch also corrects: `discover(forVideoPath:) -> [Candidate]` keeps its
   signature and answers `[]` for every refusal, so no shipped caller changes behaviour in this card; the exception is the
   doc comment above it, which today calls an unlistable folder a fact and must stop saying so.
4. Keep discovery itself unchanged: the same extension set, the same 8-hop symlink rule with a regular-file target, the same
   `ssa -> ass` format mapping, and the same deterministic order - exact basename first, then tagged sorted by path.

## What it must not break

An empty folder stays `.found([])`. A refusal is never a value and an absence is never a refusal; nothing here parses a
subtitle, chooses a track, or changes which file the session selects.

## The package

`files/candidate/SubtitleAutoLoadDiscovery.swift` carries the shipped discovery loop (the symlink probe, the format mapping
and the two sorts are the tree's lines) with the named outcome added and `discover` routed through it.
`files/witness/main.swift` is the seven-check witness over real folders: one sidecar (found, and the shipped read returns
it), an empty folder (found, empty), a folder that does not exist (refused, naming the folder and a non-empty reason, with
the shipped read still `[]`), and a path with no usable basename (its own refusal). `files/fixture/arm1..arm3` are the three
negative arms, `files/check.py` reads the candidate for the three text properties, `files/arms.tsv` says which check each
arm must break.

## What the lab owes

A patch against `SubtitleAutoLoad.swift` on `4b651d8d` that adds `DiscoveryRefusal` and `Discovery`, adds
`discoverOutcome(forVideoPath:)`, routes `discover` through it without changing its signature or its answers, and corrects
the doc comment that declares an unlistable folder to be a fact - rebasing and saying so if these lines have moved - plus a
witness target the lab builds and runs on its own toolchain, the three negative arms in the shape this package uses, and one
LEDGER row.

Executable acceptance: the desk runs `bash run.sh` here and every check is green with each arm red on its own check only;
the lab builds and runs `files/witness/main.swift` and prints `WITNESS CLEAN 7`; the patch lands on `4b651d8d` with its
LEDGER row, and the tree's own suite stays green.
