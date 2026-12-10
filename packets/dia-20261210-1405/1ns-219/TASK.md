# 1ns-219 SUB-CODEPAGE (PROP cut, 2026-12-10)

Full run requested by architect block dia-20261207-1415, forwarded by the owner 2026-12-07 14:11; no pilot hold.
Issued under block dia-20261210-1405.


Target tree: goreda/gorav (the module file below is a gorav file, so the card is checkable against the public gorav trees). The gor-side call site, if any, is out of this card and is not verifiable from the bridge.
Source: `Sources/GorAVSubtitles/SubtitleTrack.swift` at gorav main tip 5cb5d9a. Base export: `files/base-SubtitleTrack.swift`, sha256 in BASE-SHA256.txt.

## Why this card exists

`SubtitleTrack.load(path:)` line 45 decodes with `.utf8` and nothing else, so a Windows-1254 SRT (the common Turkish encoding) or a UTF-16 file with a BOM fails as `unreadable(path:)`, which also hides the real cause: the file was readable, the bytes were not UTF-8.

## What to build

1. Add `public static func decode(data: Data, codepage: String.Encoding = .utf8) -> Result<String, LoadError>`: a UTF-8 BOM, UTF-16LE BOM and UTF-16BE BOM are detected and honoured before the codepage is consulted.
2. Add a new refusal case that carries the encodings actually attempted, in order, e.g. `undecodable(path: String, attempted: [String])`, so a decode failure is told apart from a missing file and the failure itself stays visible. `unreadable(path:)` stays for a file that cannot be read at all; a bare `unreadable` for a decode failure is the defect this card removes.
3. `load(path:codepage:)` takes the codepage with the current signature kept as a wrapper meaning `.utf8`, so existing callers compile unchanged.
4. Never fall back to a guessed encoding. A silent guess is the same fault in better clothes: the file loads and the text is wrong, which is worse than a refusal that names what was tried.
5. The decode seam is pure: no FileManager inside it, so Linux tests drive it with bytes.

## Done means

- D1..D8 in `subtitle-track-tests`: plain UTF-8 unchanged; UTF-8 BOM stripped; UTF-16LE BOM decoded; UTF-16BE BOM decoded; a Windows-1254 byte fixture with Turkish characters decodes correctly with the codepage passed (bytes inline in the test, no external file); invalid bytes with the wrong codepage return the undecodable case and not `.unreadable`, and the refusal lists the encodings tried in order; a missing path still returns `.unreadable`; the parse result for the existing UTF-8 fixtures is byte-identical to today.
- Run: `swift run subtitle-track-tests`. Paste the command, the PASS/FAIL counts and the exit code.

LIGHT: no macOS run on the lab side. Linux Swift 6.0.3 only. A row that cannot run on Linux is written NOT_RUN with the reason, never as passed.

Destination: goreda integrates onto the delivery branch, except returns for files under Packages/gorav which goreda integrates on the gorav lane.

Secret scan: run `grep -rniE '(api[_-]?key|secret|password|token|private key)' <returned files>` and paste the command with its exit code. No credentials, no user data, no licensed fonts, no private source, no private tree paths in any file of the return.

Return the whole changed file, the whole test file, the base export you started from, and a README that names the run command and its output. Nothing else.
