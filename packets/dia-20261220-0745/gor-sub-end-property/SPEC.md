# gor-sub-end-property

Project: gor. Kind: guard.

One claim: The mpv property path `sub-start` has a read path - `public func subStart(` at `SubtitleCueOutput.swift:94`, answering `startSeconds` on line 97, with ten tests at `cue-output-tests/main.swift:384-397` - and `sub-end` has none: the string `subEnd` does not occur anywhere under `Packages/gorav/Sources`.

Executable acceptance: the desk runs run.sh and its output stands alone. Independent review by 1ns, read-only; the lab does not run the package launchers.

## The gap

`sub-start` was carded (in2-170) and landed with its refusals: nil for a gap, a nil for before the first cue and after the last, and a real 0 for a cue that starts at 0. Its sibling property `sub-end` was never cut. A reader who finds one read path assumes the pair, and a caller that asks for `sub-end` gets nothing at all rather than a refusal - the failure is at the seam, not in a cue.

## What is on the bridge today

`archive/gor/Packages/gorav/Sources/GorAVSubtitles/SubtitleCueOutput.swift` is 99 lines, 4,722 bytes, sha256 `85240ba85c7cba7c763c0bd7b19fc2446fe4f60661971c041ff748e995133460`. `public func subStart(` is its line 94, the answer `controller.activeCue(at: clock, slot: slot)?.startSeconds` is line 97, and `cue-output-tests/main.swift` carries the ten `out.subStart(` tests at lines 384-397. `subEnd` occurs in no `.swift` file under `Packages/gorav/Sources`.

## Acceptance (python3 only; no node, no Swift, no Xcode, no git)

- Green: `SUBEND_OK subStart=94 answer=97 tests=10 subEnd=absent`, exit 0.
- Red: `public func subEnd(session: UInt64) -> Double? { return nil }` appended to `GorAVSubtitles/SubtitleCueOutput.swift` in a copy that is green first -> `SUBEND_PRESENT GorAVSubtitles/SubtitleCueOutput.swift:<line>`, `SUBEND_FAIL subStart=94 answer=97 tests=10 subEnd=1`, exit 1.
- The count base is the pieces the claim names, not files: `subStart=94` and `answer=97` are line numbers, `tests=10` counts the test calls that name `out.subStart(`, and `subEnd` is a presence count over the `.swift` files under `Packages/gorav/Sources`. A file with two `subEnd` mentions is one file and two findings.
- The red arm starts from a green copy: the tree as it stands is green, so the copy it moves one thing in is that same tree copied whole.
- `run.sh` prints `ALL_CHECKS_PASS n=4`, printing each case's captured lines and observed exit status, and proves the copy green before it tampers.

## Limits

This card measures that the second read path is absent; it does not ask for it to be written, and it says nothing about whether `sub-end` should answer the cue's end or the next cue's start - that is the product question, and it belongs in the card that builds the path.

- The checker reads two marker positions in the declaration and the answer line; it does not prove that the read path is routed or registered anywhere.
- The test count is a line count over the test file, not ten verified calls or their outcomes.
- The `subEnd` scan is a case-sensitive substring over the `.swift` files under `Packages/gorav/Sources`, not a property test and not a complete inventory of the module's API.
- Absence of the property at runtime is UNPROVEN: this card reads text and does not build or run the module.
- The wrapper trims the printed output of each case to its last lines and does not print the exit status of every arm, though it uses those captured lines internally.

## Pin candidate

- `snapshots/bea7bd8d2404af0636dc4176d12bb923017fd6b5/archive/gor/Packages/gorav/Sources/GorAVSubtitles/SubtitleCueOutput.swift:94` anchor `public func subStart(` - the read path whose sibling is missing; the file is 99 lines, 4,722 bytes, sha256 `85240ba85c7cba7c763c0bd7b19fc2446fe4f60661971c041ff748e995133460`

Pin generation stays with ops; this is the candidate, read off the tree named above.
