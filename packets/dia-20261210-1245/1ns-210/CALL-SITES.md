# 1ns-210 call sites (goreda/gorav main, read 2026-12-10 12:49 +03)

- `Sources/GorAVSubtitles/SubtitleController.swift`: `selectSecondary(_:)` sets the secondary track; there is no secondary id read path

Test target: `Sources/subtitle-tests`, target `subtitle-controller-tests` (`SubtitleControllerTests.swift`).
Every file in files/ is the whole file at that read; the lab installs nothing from an older snapshot.
