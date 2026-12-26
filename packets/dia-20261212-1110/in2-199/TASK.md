# in2-199 - LAUNCH-cache, LAUNCH-cache-secs, LAUNCH-cache-pause-initial: the launch cache cluster is rendered from the policy, not written by hand in the app

Block dia-20261212-1110. Module: GorAVPlaybackCore. Size M1. Base pin: gorav `7e9446b5` (shipped main). The anchor file `CacheParity/CacheTuningPolicy.swift` has blob `[product blob]` at that ref, the same blob it has in the `5d90e4a7` export the anchors were read from - measured at both refs, not assumed.

Provenance: full run requested by architect block dia-20261207-1415, forwarded by the owner 2026-12-07 14:11; no pilot hold.

## Why this row

Rank 9 of `BACKLOG-IN2TINCT.md`. The module already holds gor's pinned launch cache surface as a value, and the app still writes the three arguments as literals. Measured at the base:

- `Sources/GorAVPlaybackCore/CacheParity/CacheTuningPolicy.swift`, 17,202 B, 294 lines, blob `[product blob]`, sha256 `798739d590394e0e...`
- that file carries the three fields - `cacheEnabled` `:72`, `cacheSecs` `:74`, `cachePauseInitial` `:76` - and the pinned launch baseline at `:128-138` (`--cache=yes`, `--cache-secs=8`, `--cache-pause-initial=no`, each line naming its row), the per-kind table at `:176-202` and the pixeldrain override at `:232-238`
- the **outbound** direction does not exist: grep across the whole export finds no `"--cache` string literal, no `launchArguments` and no `CacheLaunchArguments`
- `Sources/GorAVPlaybackCore/PlayArguments.swift` (1,966 B, 43 lines, blob `[product blob]`) is the positional `gorav-play` grammar and carries no `cache` mention at all, so it is not the builder

So the table is inbound only, and the launch array is an app-side literal. This card adds the inverse direction for the three launch rows.

## The rule this card pins

**One policy, three flags, and both directions agree.** The launch cluster renders from the policy in gor's pinned order, and reading it back returns the same three fields - `parse(render(p)) == p`. Integral seconds render without a trailing `.0`, because the pinned rows read `--cache-secs=8`, not `8.0`. The parse direction is **fail-closed**: a missing flag is a typed refusal naming it, never a silent fallback to the launch baseline, and a flag that does not parse is refused with the flag and the value it carried.

**Scope is the three LAUNCH rows and nothing else.** `cache-pause`, `cache-pause-wait`, `cache-on-disk` and the demuxer windows are not launch arguments in gor - they are set per source at runtime or left at mpv's default - so this builder does not invent flags for them.

## Required surface

New file `Sources/GorAVPlaybackCore/CacheParity/CacheLaunchArguments.swift`:

1. `public struct CacheLaunchArguments: Equatable, Sendable` with `cache: Bool`, `cacheSecs: Double`, `cachePauseInitial: Bool`, a public memberwise initialiser, and `public var rendered: [String]` returning exactly three arguments in the order `--cache`, `--cache-secs`, `--cache-pause-initial`.
2. `public enum CacheLaunchArgumentRefusal: Error, Equatable, Sendable, CustomStringConvertible` with exactly three cases: `.missingFlag(flag:)`, `.notABoolean(flag:reported:)`, `.notASeconds(flag:reported:)`. `description` names the flag and the value where there is one.
3. `public func launchCacheArguments(for policy: CacheTuningPolicy) -> CacheLaunchArguments` - total, so every value the policy's validated initialiser accepts has a rendering.
4. `public func parseLaunchCacheArguments(_ arguments: [String]) -> Result<CacheLaunchArguments, CacheLaunchArgumentRefusal>` - ignores unrelated flags, requires all three cache flags, refuses the three cases above.

`CacheTuningPolicy.swift` is carried in the card as the reference the builder is compiled against and is **not edited**.

## Tests

`files/CACHEARGS-tests.swift`, **twelve** checks, no loop, `ALL_CHECKS_PASS n=12`:
S1 the launch baseline renders gor's three pinned arguments in cluster order, S2 a disabled cache renders `--cache=no`, S3 a fractional `cacheSecs` keeps its fraction, S4 an integral `cacheSecs` renders without `.0`, S5 `cache-pause-initial=yes` renders as yes, S6 the per-kind table reaches the builder (`archiveItem` renders `--cache-secs=120`), S7 the pixeldrain override renders its own pins, S8 render then parse returns the same three fields, S9 unrelated flags in the same list are ignored, S10 a non-numeric seconds value is refused naming flag and value, S11 a boolean flag carrying something else is refused, S12 a missing flag is refused rather than defaulted.

**Desk check, measured (rule 64):** `CacheLaunchArguments.swift` **and** `CacheTuningPolicy.swift` were compiled together on Linux Swift 6.0.3 - module build exit 0, runner build exit 0, run exit 0, `ALL_CHECKS_PASS n=12`. Because the policy file is in the module, the builder is proven against the real `CacheTuningPolicy` type, not a stub. The lab still runs the full-module recipe; the desk's run proves these two files, not the module.

## Base

`5d90e4a7` with the new file absent. **Predicted base red:** every check naming `CacheLaunchArguments`, `launchCacheArguments`, `parseLaunchCacheArguments` or `CacheLaunchArgumentRefusal` fails to compile, and **nothing that exists at the base** - `CacheTuningPolicy`, `CacheSourceKind`, `CacheTuningPolicyError`, `CacheTuningPolicyTable` - may appear missing.

## Run

```
mkdir -p .build
swiftc -emit-module -emit-library -module-name GorAVPlaybackCore \
       -o .build/libGorAVPlaybackCore.so Sources/GorAVPlaybackCore/*.swift
swiftc -I .build -L .build -lGorAVPlaybackCore \
       CACHEARGS-tests.swift -o .build/199-tests
LD_LIBRARY_PATH=.build ./.build/199-tests
```

The runner is compiled **without** `-parse-as-library`: it carries top-level checks and the counting epilogue.

## Definition of done

Return the new file whole, the test file whole, and the run log with `ALL_CHECKS_PASS n=12`, plus one LEDGER line for `LAUNCH-cache`, `LAUNCH-cache-secs` and `LAUNCH-cache-pause-initial` naming all three rows.

**One row on this card is `NOT_RUN (macOS)`:** the app-side call site - the hand-written launch array in `AppDelegate` that should call this builder - is AppKit/app work and the desk's box cannot run it. The rendering itself is Linux-measured and is inside the Linux acceptance; the app-side substitution is not. `NOT_RUN (macOS)` means **not accepted**: this card is accepted for its Linux part only, and that row stays open until a Mac run exists.
