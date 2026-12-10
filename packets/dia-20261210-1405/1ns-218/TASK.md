# 1ns-218 AUTOLOAD-MODES (PROP cut, 2026-12-10)

Full run requested by architect block dia-20261207-1415, forwarded by the owner 2026-12-07 14:11; no pilot hold.
Issued under block dia-20261210-1405.


Target tree: goreda/gorav (the module file below is a gorav file, so the card is checkable against the public gorav trees). The gor-side call site, if any, is out of this card and is not verifiable from the bridge.
Source: `Sources/GorAVSubtitles/SubtitleAutoLoad.swift` at gorav main tip 5cb5d9a. Base export: `files/base-SubtitleAutoLoad.swift`, sha256 in BASE-SHA256.txt.

## Target version and quote

1. Target version 0.41.0, from `docs/architecture/MPV-INDEPENDENCE-PLAN.md:15` ("Homebrew libmpv (mpv 0.41.0_4, the same version as the vendored mpv)", repeated at :17 and :29).
2. The quote in `MPV-QUOTE.txt` is the `--sub-auto` and `--sub-file-paths` text from the mpv v0.41.0 tag. The four mode names, the default and the directory behaviour come from that text and nowhere else.
3. Caveat: the 0.41.0 line is the plan document's statement, not a reading of the shipped binary. Runtime confirmation is the vendored binary's version string, or `mpv --version` on the Mac. If the two disagree, the document is corrected; the measurement is not.

This corrects the desk's own first draft: there is no fixed `Subs/` directory in mpv. The card implements `--sub-file-paths` as a configured path list because the manual says so, not because it was recalled; the shape of the work comes from the quote.

## Why this card exists

1ns-203 already delivered the search-path side of this file: `subFilePathsDefault`, `resolveSearchOrder` and `discover(forVideoPath:searchPaths:)`, with the basename match case-sensitive and the extension match case-insensitive, and 1ns-202 added `vtt` to the extension set. This card does not re-deliver any of that and chains on 203's changed file.

What is still missing is the mode dimension that the quoted manual defines: no, exact, fuzzy and all. Today every call behaves as exact, so a subtitle named `movie.2024.en.srt` next to `movie.mkv` is never found, and a user who wants every subtitle in the configured directories has no way to ask for it. The quote in `MPV-QUOTE.txt` is the source for the four names and for what each one matches.

## What to build

1. Add `public enum SubtitleAutoLoadMode: String, Sendable { case no, exact, fuzzy, all }` with the four names exactly as quoted, and `discover(forVideoPath:searchPaths:mode:)`.
2. Keep the existing entry points working: `discover(forVideoPath:)` and `discover(forVideoPath:searchPaths:)` mean `.exact`, so no caller changes.
3. `.no` returns an empty result as a fact, not an error. `.fuzzy` accepts a subtitle whose basename contains the video basename, per the quoted line. `.all` returns every subtitle in the video's own directory and in the configured search paths, per the quoted line for that mode.
4. Ordering extends 203's order rather than replacing it: exact basename first, then tagged matches sorted by tag, then fuzzy matches sorted by path; dedupe by path. 203's case rules and its symlink/special-file handling are untouched.
5. Nothing in this card invents a directory name: the directories are 203's `subFilePathsDefault` and the caller's `searchPaths`.

## Done means

- M1..M7 added to the existing `subtitle-autoload-tests` coverage: mode no returns empty; exact finds `movie.en.srt`; fuzzy finds `movie.2024.en.srt`; fuzzy does not match an unrelated name; all returns every subtitle in the directory and in the search paths; ordering is exactly the order above with a fixture whose listing order is reversed; a symlink loop is still skipped.
- 203's eight checks still pass unchanged, and 202's `vtt` extension case still passes. The return states that both were re-run.
- Run: `swift run subtitle-autoload-tests`. Paste the command, the PASS/FAIL counts and the exit code.

LIGHT: no macOS run on the lab side. Linux Swift 6.0.3 only. A row that cannot run on Linux is written NOT_RUN with the reason, never as passed.

Destination: goreda integrates onto the delivery branch, except returns for files under Packages/gorav which goreda integrates on the gorav lane.

Secret scan: run `grep -rniE '(api[_-]?key|secret|password|token|private key)' <returned files>` and paste the command with its exit code. No credentials, no user data, no licensed fonts, no private source, no private tree paths in any file of the return.

Return the whole changed file, the whole test file, the base export you started from, and a README that names the run command and its output. Nothing else.
