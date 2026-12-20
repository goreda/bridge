# gorav-platform-imports

Project: gorav. Kind: guard.

One claim: Exactly three files import a platform module directly - `import Darwin` at `PlatformHeatSources.swift:3`, `import Glibc` at `NodeSourcePreparation.swift:5` and at `YtdlpProcessSource.swift:5` - each on the line directly under its own guard, and no other file in the closure imports Darwin or Glibc.

Executable acceptance: the desk runs run.sh and its output stands alone. Independent review by the lab, read-only; the lab does not run the package launchers.

## The gap

A direct platform import outside its guard is the one line that turns a portable module into a Linux-only or macOS-only one, and it does not fail here: it fails on the other platform, in someone else's run. Nothing counts the guards, so a fourth import added under a plain `#if` reads like the other three.

## What is on the bridge today

The three hits sit under `#if canImport(Darwin)` at `snapshots/main-bytes/gorav-4b651d8d-modules/Sources/GorAVPlaybackCore/CaptureStats/PlatformHeatSources.swift:3` and under `#if os(Linux)` at `snapshots/main-bytes/gorav-4b651d8d-modules/Sources/GorAVPlaybackCore/NodeSourcePreparation.swift:5` and `snapshots/main-bytes/gorav-4b651d8d-modules/Sources/GorAVPlaybackCore/YtdlpProcessSource.swift:5`. No other file in Sources imports Darwin or Glibc.

## Acceptance (python3 only; no node, no Swift, no Xcode, no git)

- Green: `PLATFORM_IMPORTS 3 guarded=3`, exit 0.
- Red: `import Darwin` prepended to `Sources/GorAVCore/Boundary.swift` in a copy that is green first -> `UNGUARDED Sources/GorAVCore/Boundary.swift:1`, `PLATFORM_IMPORTS 4 guarded=3`, exit 1.
- The two numbers are counted separately: `4` counts `^import (Darwin|Glibc)$` lines across the closure, `guarded=3` counts the ones whose line above is a `#if` naming that platform. A fourth import that is guarded gives `PLATFORM_IMPORTS 4 guarded=4` and still fails, on the count.
- The red arm starts from a green copy: the tree as it stands is green, so the copy it moves one thing in is that same tree copied whole.
- `run.sh` prints `ALL_CHECKS_PASS n=4`, printing each case's captured lines and observed exit status, and proves the copy green before it tampers.

## Limits

The guard is not pinned and the three files are not proven separately: the card asserts a count of three guarded hits, not that each of the three named files carries its own guard on the line above.

## Pin candidate

- `snapshots/main-bytes/gorav-4b651d8d-modules/Sources/GorAVPlaybackCore/CaptureStats/PlatformHeatSources.swift:3` anchor `import Darwin` - the first of the three, the line whose guard the claim names

Pin generation stays with ops; this is the candidate, read off the tree named above.
