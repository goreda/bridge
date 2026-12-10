# 1ns-206 call sites (gorav b2521a2, read 2026-12-10 11:47)

- `Sources/GorAVSubtitles/SubtitleSidecarSession.swift:57`: the discovery result is filtered here; the font policy attaches to the same result
- `Sources/cue-output-tests/SidecarFixtureRows.swift:61`: the existing fixture row calls SubtitleAutoLoad.discover(forVideoPath:)

No existing test target holds this module: the card adds a pure test-first host under Tests/ (stated in the packet).

Every file in files/ is the whole file at gorav b2521a2, copied by the desk through the repository read; the lab installs nothing from an older snapshot.
