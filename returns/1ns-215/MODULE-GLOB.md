# Module glob for a 1ns-215 v2 run, from the bridge alone

Two runs, and each one's files are named with their sha256. Nothing here needs the private tree.

## The returned product file

`returns/1ns-215/1ns-215/ASSParser.swift` sha256 `82549e219ef01fb69472b42d3b760a8ba5dd5f9eafc435daeb84485ac16d7d23`. It carries the card's work: `SubtitleColour` at `:95` and `MpvColourRefusal: Error, Equatable, Sendable` at `:76`. (Line numbers read from the blob on origin/main, not from a description.)

## The base product file

`returns/1ns-215/1ns-215/base-ASSParser.swift` sha256 `094c5019c10d8ca10b439044ba6a9b12a5e8decf5e843bf1049c9f091307cd37` (214 v3's returned ASSParser.swift).

## How the module is built for each run

- **Card run:** the main-tip `Sources/GorAVSubtitles/*.swift` with the returned file above **replacing** the main-tip `ASSParser.swift` in the glob, then the card's `ASSTests.swift` against it.
- **Base run:** the same glob with the base export **replacing** the main-tip `ASSParser.swift`, and the **card's** test file against it (never the base test file, which ships for reference only). `SubtitleColour` is absent from the base, so the expected red is a compile failure naming it.
- State the sha256 of every file you put in the glob, for both runs.

The invocation itself is `packets/dia-20261211-0040/RUN-COMMAND.md` (step 0 creates `.build`).
