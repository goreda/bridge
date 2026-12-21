# implement-explain-video-source-refusal

Project: gor. Kind: change.
Base: gor 938f29ea0

A product change: give a refused video source replacement an opt-in typed diagnostic that tells the tested refusal paths apart without exposing asset names or paths, while the Bool API, admission barriers and successful replacement stay as they are. The card asks the product lane for the implementation; it supplies none.

The baseline slice is carried in the packet (`files/slices/PlaybackCore.swift`, 91489 bytes, sha256 `e96d93b8b16c466f6986bf6d1741ebba9c56fa84399d73c6ebb2bff2fb533dff`, 1690 lines) with nine named line anchors, so the pin and the bytes travel together.

**This image is baseline, not a changed candidate.** The four checks are line-claim checks over the pinned bytes (`bash run.sh`, 4 checks, fail=0); the product change is NOT_RUN.

Fields the claim turns on: `bytes`, `sha256`, `line`, `first_line` - `files/claim-fields.txt`, read by `files/check.py`.
