# 1ns-211 call sites (goreda/gorav main, read 2026-12-10 12:49 +03)

- `Sources/GorAVSubtitles/SubtitleController.swift`: `activeCue(at:slot:)` returns the cue; no end time is reported
- `Sources/GorAVSubtitles/SubtitleCue.swift`: `endSeconds` is the field to report

Test target: `Sources/subtitle-tests`, target `subtitle-controller-tests` (`SubtitleControllerTests.swift`).
Every file in files/ is the whole file at that read; the lab installs nothing from an older snapshot.
