# 1ns-238 B12 `CONF-global-sub-auto`: the auto-load mode as a typed value

Full run requested by architect block dia-20261207-1415, forwarded by the owner 2026-12-07 14:11; no pilot hold.
Issued under blocks dia-20261210-2355 C/D and dia-20261211-0005. Rank 2 of the round-175 order list.

## Base pin

- Snapshot directory: `snapshots/main-bytes/gorav-0c01c0c7/`, gorav main `0c01c0c7036db3feaa9ea3bb3c93eb15f7806e71`.
- File cut from: `Sources/GorAVSubtitles/SubtitleAutoLoad.swift`, sha256 `5a99db1d1d1ca5aeb75641f184c1389874b4b0d2ac558744ca63b1849de303e8`, git blob sha1 `3b35314369d27261985c06f4e94635829fa0d1a9`.
- `files/base-SubtitleAutoLoad.swift` is that file byte for byte, so the base run is well defined even before 237 returns.

**Chained on 1ns-237.** Both cards are on this one file, and 237 lands the search-path seam. Apply this card on top of 237's returned `SubtitleAutoLoad.swift`, keep 237's `searchDirectories` and `entriesByDirectory` signatures exactly as they came back, and if the two cannot be reconciled say so and stop rather than rewriting 237. If 237's return has not landed when you start, say so and take the next card.

## What to build

`sub-auto` today is not represented at all: discovery always returns exact plus tagged matches, which is mpv's `fuzzy`.

1. `public enum SubtitleAutoLoadMode: String, Equatable, Sendable, CaseIterable { case no, exact, fuzzy, all }` with the raw values exactly those four strings, and `init?(configured:)` that returns nil for anything else. The value is case-significant: `All` is not a value mpv accepts.
2. `public enum SubtitleAutoLoadRefusal: Error, Equatable, Sendable, CustomStringConvertible` with `.unknownMode(String)`, carrying the string that was refused.
3. `public static func parseMode(_ configured: String) -> Result<SubtitleAutoLoadMode, SubtitleAutoLoadRefusal>`: never defaults. An unknown or empty value is `.unknownMode(the value as given)`.
4. `public static func candidates(mode: SubtitleAutoLoadMode, forVideoPath: String, searchPaths: [String], entriesByDirectory: [String: [String]]) -> Result<[Candidate], SubtitleAutoLoadRefusal>`:
   - `.no` returns an empty array and reads no listing;
   - `.exact` keeps only exact-basename matches;
   - `.fuzzy` is today's behaviour, exact first then tagged, each sorted by path;
   - `.all` also carries files whose basename does not match the video, with `tag == nil`, and still only the known subtitle extensions;
   - directory order from 237 is preserved in every mode.

The extension set, the `ssa` to `ass` normalisation and the symlink rule are unchanged, and `discover(forVideoPath:)` keeps working for the `.fuzzy` default.

## Tests

`files/B12-tests.swift` is a fragment: 12 top-level `check(...)` statements, no loop around any of them, so the run must print **`ALL_CHECKS_PASS n=12`**.

   - S1 `no` parses to `.no`
   - S2 `exact` parses to `.exact`
   - S3 `fuzzy` parses to `.fuzzy`
   - S4 `all` parses to `.all`
   - S5 an unknown value is refused by name
   - S6 an empty value is refused
   - S7 the value is case-significant
   - S8 `.no` discovers nothing where candidates exist
   - S9 `.exact` keeps the exact match only
   - S10 `.fuzzy` keeps exact then tagged
   - S11 `.all` carries an unrelated basename with no tag
   - S12 `.all` still excludes unknown extensions

## Shape of the return

The desk ships the assertions as a fragment plus a runner template, because it holds no Swift toolchain and will not pretend to have compiled one. The return must be one runnable file: `files/RUNNER-TEMPLATE.swift` filled with these assertions, unchanged.

## Done means

- **Card run:** `ALL_CHECKS_PASS n=12`, exit 0, from the runnable file. `files/RUNNER-TEMPLATE.swift` is the required shape: import, a `check` that counts, the assertions byte for byte, `ALL_CHECKS_PASS n=<passed>`, and exit codes that separate zero checks from a pass. A fragment with no import, no runner and no helper is not a return; that is the shape that had to be re-cut as 232 to 236.
- **Base run:** the rewritten test against the base file, expected red naming `SubtitleAutoLoadMode`. If you ran it against 237's return instead, say so and name that file's sha.
- State the sha256 of every file in the module glob in both runs, and paste both runs' full output and exit codes.
- gor call-site diff for the mode reaching the controller's discovery call, marked **NOT_RUN on macOS**.
- One line in the README for the LEDGER row `CONF-global-sub-auto`: row id, product sha, the run's count.

LIGHT: no macOS run. Secret scan per the standing line.
