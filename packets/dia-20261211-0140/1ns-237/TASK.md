# 1ns-237 B11 `CONF-global-sub-file-paths`: the configured sidecar search path order

Full run requested by architect block dia-20261207-1415, forwarded by the owner 2026-12-07 14:11; no pilot hold.
Issued under blocks dia-20261210-2355 C/D and dia-20261211-0005. Rank 1 of the round-175 order list.

## Base pin

- Snapshot directory: `snapshots/main-bytes/gorav-0c01c0c7/`, gorav main `0c01c0c7036db3feaa9ea3bb3c93eb15f7806e71`.
- File cut from: `Sources/GorAVSubtitles/SubtitleAutoLoad.swift`, sha256 `5a99db1d1d1ca5aeb75641f184c1389874b4b0d2ac558744ca63b1849de303e8`, git blob sha1 `3b35314369d27261985c06f4e94635829fa0d1a9`, 4162 bytes, 78 lines (read off `FILES.tsv` in that snapshot).
- The copy in `files/base-SubtitleAutoLoad.swift` is that file, byte for byte.

**Where the order was wrong, and why this card is cut differently.** The order said to read the sidecar search seam out of `SubtitleSidecarPlan.swift`. That file is a selection policy over candidates that discovery already produced, and its own header says it: "no Foundation dependency, no file I/O, no discovery". It takes no configured path list and never sees a directory. The only seam in the module that lists directories is `SubtitleAutoLoad.discover(forVideoPath:)`, so `sub-file-paths` belongs there. The order's acceptance shape is unchanged; its file is corrected on the bytes.

## What to build

`SubtitleAutoLoad.swift` gains the configured search-path list, and the discovery it already does becomes the per-directory rule it applies.

1. `public enum SubtitleSearchPathRefusal: Error, Equatable, Sendable, CustomStringConvertible` with one case, `.notADirectoryName(String)`, describing the offending entry.
2. `public static func searchDirectories(forVideoPath: String, searchPaths: [String]) -> Result<[String], SubtitleSearchPathRefusal>`: the video's own directory first, then each configured entry as a subdirectory of it, **in configured order**, with a repeated entry collapsing to its first occurrence. An entry that is empty, absolute, contains `..` as a component, or contains a path separator is `.notADirectoryName(entry)`; mpv's list is directory **names**, so a path is refused rather than guessed at. An empty list returns exactly the video's directory.
3. `public static func discover(forVideoPath: String, searchPaths: [String], entriesByDirectory: [String: [String]]) -> Result<[Candidate], SubtitleSearchPathRefusal>`: the same rules over a supplied listing per directory, so the whole seam is testable without the file system. Candidate order is directory order, and inside one directory today's order holds: exact basename first, then tagged, each sorted by path. A directory with no listing in the map contributes nothing and is **not** an error, because a search list normally names directories that do not exist. No candidate anywhere is an empty result, never a refusal: an empty result is a fact.
4. The existing `discover(forVideoPath:)` keeps its signature and its behaviour for an empty list; it becomes a thin wrapper that collects the listings for `searchDirectories(...)` and calls the pure function. Extension set, `ssa` to `ass` normalisation, the symlink rule (link target resolved against the link's own directory, at most 8 hops, final target must be a regular file) and candidate identity (the discovered path, never the resolved target) are unchanged.

No behaviour change when `sub-file-paths` is empty, which is the default state today.

## Tests

`files/B11-tests.swift` is a fragment: 10 top-level `check(...)` statements, no loop around any of them, so the run must print **`ALL_CHECKS_PASS n=10`**.

   - S1 empty list is the video directory only
   - S2 configured order preserved
   - S3 duplicate entry collapses to its first occurrence
   - S4 absolute entry refused by name
   - S5 parent traversal refused
   - S6 separator refused
   - S7 empty entry refused
   - S8 directory order, then exact before tagged inside a directory
   - S9 absent directory is not an error
   - S10 no sidecars is a fact, not an error

Derived before the run from the file itself and not to be adjusted after it: 10 top-level `check(` statements, no loop. If your run prints another number, the difference is in the file you built and the return must say which line was added or dropped.

## Shape of the return

The desk ships the assertions as a fragment plus a runner template, because it holds no Swift toolchain and will not pretend to have compiled one. The return must be one runnable file: `files/RUNNER-TEMPLATE.swift` filled with these assertions, unchanged.

## Done means

- **Card run:** the runnable test against the card's product file. `files/RUNNER-TEMPLATE.swift` is the required shape: import, a `check` that counts, the assertions byte for byte, `ALL_CHECKS_PASS n=<passed>`, and exit codes that separate zero checks from a pass. A fragment with no import, no runner and no helper is not a return; that is the shape that had to be re-cut as 232 to 236. `ALL_CHECKS_PASS n=10`, exit 0.
- **Base run:** the **rewritten** test against `files/base-SubtitleAutoLoad.swift`. Expected red: the base has no `searchDirectories` and no `entriesByDirectory` parameter, so the red names the absent symbol. Do not run a base test file against the base product; it proves nothing.
- State the sha256 of every file in the module glob, in both runs, and paste both runs' full output and exit codes.
- gor call-site diff: the controller's discovery call becomes `discover(forVideoPath:searchPaths:)`. Ship it as a diff, marked **NOT_RUN on macOS**.
- One line in the README for the LEDGER row `CONF-global-sub-file-paths`: row id, product sha the counted run used, the run's count.

LIGHT: no macOS run. Secret scan per the standing line.
