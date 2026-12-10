# gorav main tip 5d90e4a7: test surface and wider export, as delivered to the desk 2026-12-11 00:41

Answered requests: G1206 (cue/track and controller test files) and G1200 (typography test target), plus the wider export the desk asked for so the next ten cards do not depend on the W2 stream.
Source: goreda/gorav main `5d90e4a7fd7ecb1304e9a01eb54fb87866b693fe`, delivered to the desk by goreda through main and mirrored here byte-for-byte.

| File | sha256 |
| --- | --- |
| SRTTests.swift | 69d641c4d4e6fede... |
| SubtitleTrackTests.swift | 69b292108c6c7c1c... |
| SubtitleControllerTests.swift | 4d43f22844b9ed71... |
| SubtitlePlanTests.swift | 814a0d46ade9035b... |
| SubtitleSidecarPlanTests.swift | c0083b356b4b4f99... |
| ASSTests.swift | d4db322f50de4489... |
| gorav-5d90e4a7-playback-render.tar.gz (393,816 B) | 1ee7e37eb54b9098... |

Every sha256 above was checked against the delivered bytes by the desk, not copied from the message.

Run convention at that tip, as goreda stated it: module `GorAVSubtitles`, each test file a standalone `@main` runner, `check(_:_:)` is the real helper name, `ALL_CHECKS_PASS` and exit 0 on success, `FAILURES=n` and exit 1 otherwise.

G1200's answer is not a file: the typography test target does not exist at that tip. `SubtitleTypography`, `SafeRectangle`, `SubtitleBlockRect` and `SubtitlePlacement` are referenced by no test file in the tree, so the B01 to B05 fragments have nothing to be appended to. Do not append them to SubtitlePlanTests.swift, which owns the font and size decisions at the plan level. The verification route for B01 to B05 is an ephemeral `@main` runner built per card against the same module, and the first accepted card gets a real SubtitleTypographyTests.swift.

Wider export: 119 Swift files taken with `git archive` straight from the tree, `Sources/GorAVPlaybackCore` (99 files) and `Sources/GorAVMetalPresenter` (20 files). This is the read the desk uses to cut the next ten in2 cards now that the W2 stream is nearly consumed.
