# 1ns-202 call sites (gorav b2521a2, read 2026-12-10 11:47)

- `Sources/GorAVSubtitles/SubtitleSidecarSession.swift:57`: SubtitleAutoLoad.discover(forVideoPath:) is called here
- `Sources/cue-output-tests/SidecarFixtureRows.swift:61`: the existing fixture row calls SubtitleAutoLoad.discover(forVideoPath:) and compares discovery.order/tags/formats
- `Sources/GorAVSubtitles/SubtitleSidecarSession.swift:62`: SubtitleAutoLoad.Candidate is built here
- `Sources/GorAVEmbeddedShell/GorAVEmbeddedSession.swift:638`: subtitleCandidates exposes SubtitleAutoLoad.Candidate to the shell

No existing test target holds this module: the card adds a pure test-first host under Tests/ (stated in the packet).

Every file in files/ is the whole file at gorav b2521a2, copied by the desk through the repository read; the lab installs nothing from an older snapshot.
