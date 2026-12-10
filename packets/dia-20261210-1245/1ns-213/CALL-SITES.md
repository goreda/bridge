# 1ns-213 call sites (goreda/gorav main, read 2026-12-10 12:49 +03)

- `Sources/GorAVSubtitles/ASSParser.swift`: `ASSParser.Style` carries `fontName`; there is no resolution of the configured family against what the renderer has

Test target: `Sources/subtitle-tests`, target `subtitle-ass-tests` (`ASSTests.swift`).
Every file in files/ is the whole file at that read; the lab installs nothing from an older snapshot.
