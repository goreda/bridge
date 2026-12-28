BASE a1b15f6a3f5b35316a14e3441c43974c7c75171d

This base is **goreda/gorav main at a1b15f6a3** - the product repository's main branch. It is NOT the lab
delivery tree, and it is not the instinct delivery archive. Every byte under files/ was read from that commit.

Card: commentary-aware default audio track. The card needs the exact bytes at this base because its seam
slice is not at this base, and it has no repository access.

## Files, with sha256 at the base

| path | bytes | sha256 |
|---|---|---|
| `Package.swift` | 55674 | `fad638fa4a8bc3fb32df5a79e947bcae9c6116fb25a7dc9001c1c8128e7cf2a8` |
| `Sources/GorAVEmbeddedShell/GorAVEmbeddedSession.swift` | 185243 | `7efb34f41e2ce87ffcec524174d9394a6b4909ec25b0c467973bc4a276c2f0eb` |
| `Sources/GorAVFFmpegAdapter/FFmpegSoftwareAudioDecoder.swift` | 75446 | `0156456cd8936ad8ea94b9b6e05c21d7d74f53816bee13ebbeca218bce3fd2ac` |
| `Sources/GorAVPlaybackCore/AudioTrackPlan.swift` | 8210 | `e8e1e1603d05a1d70400b655365001462b43e865bc25bf0b9723dc528f09cbba` |
| `Sources/audio-selection-tests/main.swift` | 8717 | `7be679161bb0ff85f5aab60037784fbfddfe1d213a57db32db5f4d0244884d79` |
| `Sources/audio-track-selection-tests/main.swift` | 3651 | `b7742047c85ccab4a776658b2f4a7c79799c7f33b5f2e92d8efbcca594c1abbc` |
| `Sources/track-chapter-tests/main.swift` | 14834 | `ea0caf3dd1b5969fcb0edb618502c50fa05193d766d9efe90761fea0efe37674` |
| `tools/gorav-audio-track-fixture.sh` | 1098 | `fd348d1c54e8546a7ad9f55d3bb25cd4a01da7689ab056f80e274c991a0a2373` |

## What each file imports directly from the package

Listed so the card is not left guessing what else it must build against. Only the files above are in the
packet; these are the package modules they name.

- `Package.swift` - the package manifest itself
- `Sources/GorAVEmbeddedShell/GorAVEmbeddedSession.swift` - AppKit, Foundation, Metal, StereoLookNativeContract, GorAVAudioClockSwift, GorAVCore, GorAVFFmpegAdapter, GorAVMacShell, GorAVMetalPresenter, GorAVNativeProbeKit, GorAVPlaybackCore, GorAVPlaybackCorePhoton, GorAVPlaybackCoreSeek, GorAVSeekComposition, GorAVSourceCache, GorAVStateModels, GorAVSubtitles, GorAVTimePosition
- `Sources/GorAVFFmpegAdapter/FFmpegSoftwareAudioDecoder.swift` - CFFmpeg, Darwin, Foundation, GorAVCore, GorAVNativeProbeKit
- `Sources/GorAVPlaybackCore/AudioTrackPlan.swift` - Foundation only
- `Sources/audio-selection-tests/main.swift` - Foundation, Glibc, GorAVCore
- `Sources/audio-track-selection-tests/main.swift` - Foundation, GorAVCore, GorAVFFmpegAdapter, GorAVNativeProbeKit
- `Sources/track-chapter-tests/main.swift` - Foundation, GorAVPlaybackCore, GorAVStateModels
- `tools/gorav-audio-track-fixture.sh` - no Swift imports; a shell fixture

Two path notes, so the card does not go looking for something that is not there:
- the embedded session lives at `Sources/GorAVEmbeddedShell/GorAVEmbeddedSession.swift`; there is no
  `Sources/GorAVEmbedded/` directory at this base.
- the three test executables are `Sources/audio-track-selection-tests/`, `Sources/audio-selection-tests/` and
  `Sources/track-chapter-tests/`, each with its `main.swift` as shown above.

## What is not in this packet, on purpose

No credentials, no user data, no licensed font or capture bytes. Product source only.
