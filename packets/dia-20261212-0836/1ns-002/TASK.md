card=2  base=48f72c99  lines=395  sites=2  tree=6b4f6441  revision=r2

# Card 2: `loadIdx` partial accept, and the `filepos` fallback

Delta against `Sources/GorAVPlaybackCore/LabVobSubDecoder.swift`, 395 lines, blob `[product blob]`, content sha256
`4c9b9ab9b5c5c638531b8de2b31b4e77ee23a85f333227cac95ad106c73daa4b`. The base copy beside the patch is the exact
byte record the delta was cut against.

```
hunks=3 added=78 removed=6 outside_region=0  (numstat from the applied file, git diff --no-index)
patched_sha256 464eea88694f9ed534145f370a0df498cc19bf82a83ff161bcfc4d3078c01739  lines=467
```

## Hunk map: card asked for 4, measured 3, no path dropped

| site | hunk |
|---|---|
| `IdxLoadReport`, `IdxRefusal`, `IdxLoadOutcome`, `refusedTimestampShareLimit` declarations | 1 |
| `loadIdxReporting` body: refusal collection, the share bound, state cleared on refusal, **and the `:144` filepos fallback** | 2 |
| `loadIdx` wrapper derived from the outcome | 3 |

The filepos fallback is one line inside the same function, so it falls in the body's hunk. Every path the card
maps is present in the patch; the count is 3 because two mapped sites share a function.

## What the refusal now says, and what it does not change

- `size:` that does not parse refuses the file and is reported as `.size(line:text:)`.
- `timestamp:` without a comma, or a time that does not parse, is `.timestamp(line:text:)` and the line is skipped.
- A `filepos:` that is absent or does not parse is `.filepos(line:text:)` and **the entry is refused**: the old
  `?? 0` pointed the entry at the start of the `.sub` file, which renders in the wrong place and looks plausible.
- A truncated `palette:` is `.palette(index:text:)` and does not by itself refuse the file.
- A file is refused when a `size:` line was malformed, when no dimensions or no entries survive, or when more
  than `refusedTimestampShareLimit` (0.5) of its timestamp lines were refused.
- A refusal leaves no state: `entries` empty, `frameW` and `frameH` zero, and the report's `entries` is 0 too.

## Measured in the desk's box (Swift 6.2.1)

- `swiftc -typecheck` over `GorAVPlaybackCore`: **0 errors**.
- `files/LOAD-tests.swift`: **ALL_CHECKS_PASS n=14** (the five acceptance cases, the clean file, the wrapper, the
  two halves of a timestamp line, the share bound at and over the line, and state left behind by a refusal).
- `patch -p1 --dry-run` on the base copy: OK; applied sha256 equals the declared value.
