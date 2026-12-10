# 1ns-216 call sites (goreda/gorav main 5cb5d9a, read 2026-12-10 12:55 +03)

- `Sources/GorAVPlaybackCore/EmbeddedVolumeState.swift`: `EmbeddedVolumeState.isValidLevel(_:)` and the `EmbeddedAudioState` snapshot exist; `LaunchAudioState` already carries `initialVolume` and `initialMuted`, and there is no mapping from the app's stored default volume to that value.
- The gor call site the LEDGER row names is `archive/gor/Sources/gor/AppDelegate.swift:1281` (`--volume=\(Int(PPController.defaultVolume * 100))`). That file is in the gor repository, not in this one, so this card does not edit it: it names the one-line replacement in the return and labels it NOT_RUN (macOS).

Test target: `Sources/embedded-volume-tests`, target `embedded-volume-tests` (`main.swift`, portable, already imports GorAVPlaybackCore and builds on Linux).

Every file in files/ is the whole file at that read; the lab installs nothing from an older snapshot.
