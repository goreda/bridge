# 1ns-209 call sites (goreda/gorav main, read 2026-12-10 12:49 +03)

- `Sources/GorAVSubtitles/SubtitleController.swift`: `primaryContentID` and `secondaryContentID` are private; `activeCueIdentity(at:slot:)` is the only public identity today

Test target: `Sources/subtitle-tests`, target `subtitle-controller-tests` (`SubtitleControllerTests.swift`).
Every file in files/ is the whole file at that read; the lab installs nothing from an older snapshot.
