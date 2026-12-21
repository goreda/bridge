# implement-media-title-reads-with-its-own-fallback

Project: gor. Kind: change.
Base: gor 938f29ea0

A product change: give one existing display consumer an opt-in read of `mediaTitle`, keeping its current title as the fallback when the value is absent, unavailable or blank, without changing the generic observation or metadata payload and without putting media names, URLs or raw metadata into logs. The card asks the product lane for the implementation; it supplies none.

The baseline slice is carried in the packet (`files/slices/ObservationSurface-for-media-title.swift`, 5851 bytes, sha256 `0c7a3becba9f56c8b05d5ce819f467d8bff753e8eec8d5e9a3a4e1d523cef1fc`, 163 lines) with six named line anchors. The name is distinct because other packets already carry `ObservationSurface.swift` (rule 71); the bytes are the pinned baseline.

**This image is baseline, not a changed candidate.** The four checks are line-claim checks over the pinned bytes (`bash run.sh`, 4 checks, fail=0); the product change is NOT_RUN.

Fields the claim turns on: `bytes`, `sha256`, `line`, `first_line` - `files/claim-fields.txt`, read by `files/check.py`.
