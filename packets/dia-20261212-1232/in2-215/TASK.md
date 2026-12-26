# in2-215 - HUD-GOLDEN-SOURCE: the golden's derivation is parsed, and the script it names is not in the tree

Block dia-20261212-1232. Module: GorAVPlaybackCore (the provenance type), call site `hud-state-tests`. Size M1. Base pin: gorav `7e9446b5` (shipped main).

Provenance: full run requested by architect block dia-20261207-1415, forwarded by the owner 2026-12-07 14:11; no pilot hold. Row `HUD-GOLDEN-SOURCE`, rank 8 of `IN2-REFILL-r1-2026-12-12.tsv`. The row's note says card 12 item 0b carries the cherry-pick; **this row is the reproducibility claim alone**.

## Base, by reference (no whole-file copies in this packet)

| path | lines | git blob | measured |
|---|---|---|---|
| `Sources/hud-state-tests/hud-vectors.json` | 1,230 | `[product blob]` | 53,333 B at `7e9446b5` |
| `Sources/hud-state-tests/main.swift` | 150 | `[product blob]` | 7,039 B at `7e9446b5` |
| `Sources/hud-state-tests/lua-harness.lua` | - | - | **carried** in the tree (present at the pin) |

Read them from the repo at the pin with `git rev-parse 7e9446b5:<path>`; nothing is copied here, so a moved base cannot hide behind a stale copy.

## Why this row, measured

`hud-vectors.json` declares its own provenance on **line 2**:

`"source": "photon-hud.lua SHA256 2752d3b0…6418 (905 lines)"`

and **line 3** adds the derivation: derived by running `luajittex` against that script with harness `lua-harness.lua`, with every `expect.osd` taken from the script's own `print("gor-osd:...")` output.

**The script it names is not in the tree.** A filename search for `photon-hud.lua` returns **0 hits** repo-wide, and five probes at the pin all 404 (`photon-hud.lua`, `lua/photon-hud.lua`, `Sources/hud-state-tests/photon-hud.lua`, `kits/hud/photon-hud.lua`, `archive/kits/hud/photon-hud.lua`). The digest `2752d3b0` appears **once** in the whole tree: the golden's own line 2.

**The harness is in the tree** (`Sources/hud-state-tests/lua-harness.lua`), which is what makes the gap specific: the runner is present, the input it ran on is not, so the witness cannot be regenerated from the tree and its derivation is a sentence a reader has to trust.

## The rule this card pins

**A provenance sentence becomes a parsed value, and "is the source carried?" becomes an answer.** `parseHUDGoldenSource` reads the declaration shape into `HUDGoldenSource` (file name, 64-hex digest, line count) and refuses anything else with the part that failed. `hudGoldenSourcePath` probes a **declared** directory order and returns only a path the probe accepted, or refuses naming every path it tried, in order. `hudGoldenHarnessIsCarried` answers the harness question the same way.

**The witness's verdict is untouched.** The call site adds one provenance fact to the `FINAL` line. It does not fail a run when the source is missing, does not change any check, and does not re-derive anything.

## Does this change behaviour? Measured, and stated

The only visible change is the **text of the `FINAL` line**: it gains `; photon-hud.lua 2752d3b0 905 lines, source NOT carried` (or `carried`, or `source declaration unparsed`). No check is added, removed, or altered; `pass`/`fail` and the exit code are computed exactly as before. On the shipped tree the provenance reads **NOT carried**, which is the row's defect stated at the moment of the run instead of in a header comment.

## Claims, and which of them this card can prove (the split, stated)

1. **The declaration parses, and malformed declarations are typed refusals** - name, digest, count; missing marker, short digest, non-hex digest, missing count, zero count, and a file name carrying a path separator. **Proven on Linux**: `ALL_CHECKS_PASS n=14`, zero `^FAIL`.
2. **The probe order is declared and auditable, and only probed paths are returned** - plus the harness predicate, which is not a constant. **Proven on Linux**, same run. The tree facts behind it (0 filename hits, five 404 probes, `2752d3b0` once) were measured at the pin and are quoted above with their method.
3. **The call site in `hud-state-tests/main.swift`** - `files/HUDStateTests.provenance.patch`. **NOT proven here**: the target needs `GorAVAtomics` (the refill's `desk_compilable` column says `NO (needs GorAVAtomics)`), so it does not build on the desk box. That is the `NOT_RUN` row below, and it covers **claim 3 only** - claims 1 and 2 are measured.

## Required surface

New file `Sources/GorAVPlaybackCore/HUDGoldenProvenance.swift`:

1. `public struct HUDGoldenSource: Equatable, Sendable` with `fileName`, `sha256`, `lineCount`.
2. `public enum HUDGoldenSourceRefusal: Error, Equatable, Sendable, CustomStringConvertible` with `.notDeclared(String)`, `.badSHA256(String)`, `.badLineCount(String)`, `.fileNameCarriesPath(String)`, `.noRoot`.
3. `public func parseHUDGoldenSource(_ declaration: String) -> Result<HUDGoldenSource, HUDGoldenSourceRefusal>`.
4. `public func hudGoldenSourceSearchDirectories() -> [String]`, `public let hudGoldenHarnessDocumentedPath`.
5. `public func hudGoldenSourcePath(_:repoRoot:searchDirectories:isReadable:) -> Result<String, HUDGoldenSourceRefusal>`.
6. `public func hudGoldenHarnessIsCarried(repoRoot:isReadable:) -> Bool`.

Call site: `files/HUDStateTests.provenance.patch`, against base `b4d03e07` - the parse after the vectors guard (`:20`) and the `FINAL` line (`:149`).

## Tests

`files/HUDGOLDEN-tests.swift`, **fourteen** checks, `ALL_CHECKS_PASS n=14`:
S1 the shipped declaration shape parses into its three facts, S2 the digest is the declared 64 characters, S3 a missing `SHA256` marker is refused, S4 a short digest is refused, S5 a 64-character non-hex digest is refused, S6 a declaration that stops before the count is a typed refusal, S7 zero lines is not a declaration, S8 a file name carrying a path separator is refused, S9 the shipped tree refuses and names every probed path in order, S10 the first readable directory in the declared order wins, S11 only a probed path is returned, S12 no root is its own refusal, S13 the harness constant is the tree's path and reads carried, S14 the harness predicate reads false when it is not there.

**Desk check, measured:** `HUDGoldenProvenance.swift` alone on Linux Swift **6.0.3** - module build exit 0, runner build exit 0 (no warnings), run exit 0, `ALL_CHECKS_PASS n=14`, zero `^FAIL`.

**`NOT_RUN (macOS)` - one row, one claim:** the call site, because `hud-state-tests` needs `GorAVAtomics`. It covers **claim 3 only**. It means **not accepted**: this card is accepted for claims 1 and 2.

## Base

`7e9446b5` with the new file absent. **Predicted base red:** every check naming `parseHUDGoldenSource`, `HUDGoldenSource`, `HUDGoldenSourceRefusal`, `hudGoldenSourcePath`, `hudGoldenSourceSearchDirectories` or `hudGoldenHarnessIsCarried` fails to compile, and **nothing that exists at the base** - the vectors guard at `:16-21`, `HUDStateModel`, `HUDSubsystemSample` - may appear missing.

## Run

```
mkdir -p .build
swiftc -emit-module -emit-library -parse-as-library -module-name GorAVPlaybackCore \
       -emit-module-path .build/GorAVPlaybackCore.swiftmodule \
       -o .build/libGorAVPlaybackCore.so Sources/GorAVPlaybackCore/HUDGoldenProvenance.swift
swiftc -I .build -L .build -lGorAVPlaybackCore HUDGOLDEN-tests.swift -o .build/215-tests
LD_LIBRARY_PATH=.build ./.build/215-tests
```

## Definition of done

Return the new file whole, the test file whole, the witness printing its own provenance, and the run log with `ALL_CHECKS_PASS n=14`, plus one LEDGER line for `HUD-GOLDEN-SOURCE`.
