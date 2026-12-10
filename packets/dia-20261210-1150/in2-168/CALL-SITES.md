# in2-168 call sites (gorav b2521a2, read 2026-12-10 11:47)

- `Sources/GorAVMetalPresenter/core/MetalPresenter.swift:82`: SubtitleTypography.renderedFontSize(scale:) draws the cue label with the scale
- `Sources/GorAVMetalPresenter/core/MetalPresenter.swift:419`: SubtitleTypography.adjustedScale(current:delta:reset:) accepts a scale change
- `Sources/GorAVEmbeddedShell/GorAVEmbeddedSession.swift:718`: SubtitleTypography.adjustedScale(current:delta:reset:) is the session-side setter

Test target file for the new lines: `Sources/subtitle-tests/SubtitleTrackTests.swift`.

Every file in files/ is the whole file at gorav b2521a2, copied by the desk through the repository read; the lab installs nothing from an older snapshot.
