# in2-184 SIDECAR-PREFERENCE-MATCH (PROP cut, 2026-12-10)

Full run requested by architect block dia-20261207-1415, forwarded by the owner 2026-12-07 14:11; no pilot hold.
Issued under block dia-20261210-1425.

Target tree: goreda/gorav. Source: `Sources/GorAVSubtitles/SubtitleSidecarPlan.swift` at gorav main tip 5cb5d9a. Base export: `files/base-SubtitleSidecarPlan.swift`, sha256 in BASE-SHA256.txt.

## Why this card exists

`selectPreferred` (119-132) lowercases each preference and takes the first candidate whose tag is exactly equal, then falls through to `.auto`. A preference of `en` therefore misses a sidecar tagged `en-US`, and a preference of `pt-BR` misses one tagged `pt`. The caller cannot tell which rule matched, or whether the fall-through happened at all.

## What to build

1. Match in two passes: exact tag equality first, then a region fallback where a preference matches a tag whose primary subtag is equal (`en` matches `en-US` and `en-GB`; `pt-BR` matches `pt`), keeping discovery order inside each pass.
2. Return which rule matched as a typed value (exact, regionFallback, defaulted) beside the candidate, so the caller can report a fall-through instead of guessing.
3. Duplicate tags stay a refusal exactly as today, and an unsupported format for the chosen candidate stays a refusal with the same case.
4. No language ranking beyond the two passes, no network, no guessed default.

## Done means

- P1..P6 in `subtitle-sidecar-plan-tests`: exact match still wins over an earlier region match; `en` finds `en-US`; `pt-BR` finds `pt`; an unrelated preference falls through and the result says defaulted; a duplicate tag is still refused; the existing select and selectPreferred cases are unchanged apart from the added rule value.
- Run: `swift run subtitle-sidecar-plan-tests`. Paste the command, the PASS/FAIL counts and the exit code.

This lab has Swift 6.0.3 on Linux: the card is expected to RUN here, not to be parked as NOT_RUN. A row that cannot run is written NOT_RUN with the reason, never as passed.

Destination: goreda integrates onto the delivery branch, except returns for files under Packages/gorav which goreda integrates on the gorav lane.

Secret scan: run `grep -rniE '(api[_-]?key|secret|password|token|private key)' <returned files>` and paste the command with its exit code. No credentials, no user data, no licensed fonts, no private source, no private tree paths in any file of the return.

Return the whole changed file, the whole test file, the base export you started from, and a README that names the run command and its output. Nothing else.
