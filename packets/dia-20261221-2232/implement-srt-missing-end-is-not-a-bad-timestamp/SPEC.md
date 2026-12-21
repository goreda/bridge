# implement-srt-missing-end-is-not-a-bad-timestamp

Project: gor. Kind: change.

Base: gorav ed616158

The ask, from the pool row `cand-1ns-015` (nullable-default at `SRTParser.swift:90`). A timing line that carries no end field
is turned into an empty string and then refused as a bad timestamp: `parseTiming` splits the line on `" --> "`, takes
`parts[1]`, and does `.split(separator: " ", maxSplits: 1, omittingEmptySubsequences: false).first.map(String.init) ?? ""`
before calling `parseTimestamp` on the result. For `"00:00:01,000 --> "` the token is `""`, `parseTimestamp("")` returns nil,
and the caller is told `badTimestamp` - the same refusal it gets for a malformed timestamp, when what is wrong is the timing
line's own shape. The `?? ""` is also dead: the split with `omittingEmptySubsequences: false` always yields at least one
element, so the default never fires and only hides the difference.

Pre-check, as each cut carries one: the property is not in the base. The bytes the tree carries today (sha256 in
`files/pins.tsv`, unchanged from the `4b651d8d` snapshot) still hold the `?? ""` default at `:90` and still answer
`badTimestamp` for a missing end field. The witness in this package prints that refusal from the base and the refusal the
change must produce.

| what | value |
| --- | --- |
| the entry point | `:85` `parseTiming(_:line:) throws -> (Double, Double)` |
| the default | `:90` `.first.map(String.init) ?? ""` |
| the refusal it collapses into | `:91` `guard let end = parseTimestamp(endToken) else { throw ParseError.badTimestamp(line: number) }` |
| the shape refusal that already exists | `:88` `guard parts.count == 2 else { throw ParseError.badTimingLine(line: number) }` |
| the optional coordinate tail | `:89-90`, `" X1:a X2:b Y1:c Y2:d"` after the end timestamp |

## What the change must do

1. A timing line whose end field is empty is refused as the line's shape - `badTimingLine` - not as a bad timestamp, and the
   silent `?? ""` default is gone.
2. A non-empty end field that is not a timestamp still refuses as `badTimestamp`, and a line whose end is not after its start
   still refuses as `endNotAfterStart`.
3. The optional coordinate tail after the end timestamp still parses: `"00:00:01,000 --> 00:00:02,000 X1:1 X2:2"` still yields
   the pair `(1.0, 2.0)`.

## What it must not break

`parseTimestamp` and the `ParseError` cases byte-identical to the base, the `" --> "` separator rule, the start timestamp's
refusal, and the tail rule.

## The package

`files/slices/SRTParser.swift` is the file the tree carries, byte-identical to it (109 lines, sha256 in `files/pins.tsv`).
`files/candidate/SRTParser.swift` is the desk's reference candidate: the same file with the end field taken as its own token
and the empty case refused as the line's shape. It is not the lab's patch; it exists so the checks are known passable and so
the arms derive from a file that passes. `files/witness/main.swift` with `files/witness/SubtitleCue.swift` compiles the given
`SRTParser.swift` against a stub cue and prints four named witnesses; `run.sh` builds it for the candidate, the base and each
arm. `files/check.py` measures the two text properties (the default is gone; `parseTimestamp` and the `ParseError` cases are
unchanged). `files/fixture/arm1` keeps the detection but refuses as `badTimestamp`; `files/fixture/arm2` keeps the `?? ""`
default; `files/fixture/arm3` refuses a line that carries a coordinate tail. `files/arms.tsv` names the check each arm
breaks, and `run.sh` requires each arm to break that one and nothing else.

## What the lab owes

A patch applicable to `ed616158` - a patch that lands where these line numbers have moved rebases them and says so - a
candidate of its own, the three negative arms in the shape this package uses, and one LEDGER row.

Executable acceptance: the desk runs `bash run.sh` and its output stands alone - the candidate passes every check and all four witnesses, the carried base fails both added checks and no preservation check, and each arm shows its own diagnosis and nothing else; the lab's patch lands on `ed616158` with its LEDGER row.
