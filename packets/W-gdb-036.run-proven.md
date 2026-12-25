# W-gdb-036 subtitle sidecar discovery and selection fixtures
> rev 2026-11-16-r2: excerpt ranges/hashes rebound to pin 8786bfe3 (Team A log-verify fixes: 040 whole-file 1-137, d59 ex_store 119-155, d64 ex_test_tail 115-134, G0761 hash map added, stale header shas replaced). Supersedes the 2026-11-16 minting only after a fresh gate-flow run_proof binds to these bytes
> rev 2026-11-16-r3: pin rolled 8786bfe3 -> a34e2cd (arch-197e item 5 self-decision; the delta is docs/LEDGER.tsv only, every excerpt body re-verified byte-identical and excerpt_sha256_8 unchanged). Supersedes the r2 receipts once a fresh gate-flow run_proof binds at a34e2cd.

state: candidate
solver lab: unclaimed
reviewer lab: unclaimed
id: W-gdb-036

```packet-json
[product source removed 2026-12-25: 74 lines of product code; BLOCK 2536(a)]
```

## problem (what fails for the user)
sidecar discovery/selection order decides which subtitle file the user sees; naming-convention drift or a stale selection after files change ships as wrong-language or missing subtitles.

## reproducer
- repo: ohal/gorav @ 2112af0d60df16c5473173b664903f76ce54173e (branch ohal/gorav; PR #3 head).
- real source: Sources/GorAVSubtitles/SubtitleSidecarSession.swift (sha256 f39eadb0; first 60 lines below); cue-output-tests covers discovery/load/select (74 PASS at the pin).
- real test command: swift run cue-output-tests stays green.

## expected behaviour
fixture trees: naming-convention matches (exact, language-suffixed, case variants), directory-order determinism, multi-track language priority, stale-selection fencing when files change mid-session; expected discovery order and selection per tree; generator builds trees in a temp dir.

## exact call site and interface
SubtitleSidecarSession's discovery/select surface (pinned excerpt) is asserted.

## pinned ABI decisions (integrator, 2026-11-15; discovery/select methods)
- public static func SubtitleAutoLoad.discover(forVideoPath: String) -> [Candidate] (SubtitleAutoLoad.swift, sha256 bdf2a96b, same pin): exact-basename matches first, then language-tagged matches sorted by path; extensions {"srt","ass","ssa"} ("ssa" normalized to format "ass"); unknown extensions never returned; an empty result is a fact (no sidecars), never an error
- public struct Candidate { path: String; tag: String? /* nil = exact-basename match, else the tag between basename and extension */; format: String }
- session surface (excerpt above): replaceSource(path: String) -> SubtitleSidecarRefusal?; loadExactPrimary() async -> SubtitleSidecarSelection; select(path: String, slot: SubtitleController.Slot) async -> SubtitleSidecarSelection
- public enum SubtitleSidecarSelection { selected(path: String, slot: SubtitleController.Slot), noExactSidecar, refused(SubtitleSidecarRefusal) }; SubtitleSidecarRefusal { closed, unsupportedSource, sourceUnavailable, notDiscovered, unsupportedASS, unreadable, malformed, staleCompletion, invalidDelay }
- convention at the pin: exact SRT only for auto primary; tagged files are never selected without an explicit choice; every completion rechecks source revision + per-slot request ticket before mutating (staleCompletion fences mid-session changes). fixture trees assert discovery ORDER and the exact selection/refusal case per tree.

## behaviour that must not change
the 74 existing checks stay green; text files only.

## acceptance test (from the product repo)
trees replay green; a renamed file produces exactly the expected selection change.

## pinned excerpts (gorav-src @ 2112af0d60df16c5473173b664903f76ce54173e)
### Sources/GorAVSubtitles/SubtitleSidecarSession.swift (sha256 f39eadb0, lines 1-60 of 153)
```swift id=source1
[product source removed 2026-12-25: 57 lines of product code; BLOCK 2536(a)]
```

## roles and state
solver lab: unclaimed. reviewer lab: unclaimed (writes failure cases first, blind to the fix). neither approval is product acceptance; the owner's eyes close it.

secret scan: clean

```json id=fixtures1
{"tree":{"video":"movie.mp4","files":["movie.srt","movie.en.srt","movie.tr.ass","notes.txt"]},"expectOrder":["movie.srt","movie.en.srt","movie.tr.ass"],"expectAutoSelect":{"selected":"movie.srt","slot":"primary"},"expectTaggedAutoSelect":"never without explicit choice"}
```

```text id=actual_run_log
[product source removed 2026-12-25: 2317 lines of product code; BLOCK 2536(a)]
```
