# 1ns-204 call sites (gorav b2521a2, read 2026-12-10 11:47)

- `Sources/GorAVSubtitles/SubtitleController.swift:39`: selectPrimary(_:) takes a SubtitleTrack.Track; the automatic pick is made above it
- `Sources/GorAVSubtitles/SubtitleSidecarSession.swift:38`: SubtitleTrack.load(path:) is the loader

Test target file for the new lines: `Sources/subtitle-tests/SubtitleTrackTests.swift`.

Every file in files/ is the whole file at gorav b2521a2, copied by the desk through the repository read; the lab installs nothing from an older snapshot.
