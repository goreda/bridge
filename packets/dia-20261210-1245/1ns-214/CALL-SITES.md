# 1ns-214 call sites (goreda/gorav main, read 2026-12-10 12:49 +03)

- `Sources/GorAVSubtitles/ASSParser.swift`: `ASSParser.Style.primaryColourARGB` is the only colour representation; there is no parser for mpv's `r/g/b/a` syntax

Test target: `Sources/subtitle-tests`, target `subtitle-ass-tests` (`ASSTests.swift`).
Every file in files/ is the whole file at that read; the lab installs nothing from an older snapshot.
