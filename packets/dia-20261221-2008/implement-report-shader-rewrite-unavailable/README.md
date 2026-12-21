# implement-report-shader-rewrite-unavailable

Project: gor. Kind: change.
Base: gor 18e767792

A product change: report a failed shader-rewrite preparation separately from valid unchanged output, keep the legacy bake output bytes and the main/temporal route composition, and exercise the failure through a deterministic injected preparer. The card asks the product lane for the implementation; it supplies none.

The baseline slice is carried in the packet (`files/slices/PhotonSharpShaderGenerator.swift`, 28624 bytes, sha256 `1a596d389891e825941971244b29ddeff6e43e2c773294bd3c7fc6ebed5c3d59`, 738 lines) with six named line anchors, so the pin and the bytes travel together.

**This image is baseline, not a changed candidate.** The four checks are line-claim checks over the pinned bytes (`bash run.sh`, 4 checks, fail=0); the product change is NOT_RUN.

Fields the claim turns on: `bytes`, `sha256`, `line`, `first_line` - `files/claim-fields.txt`, read by `files/check.py`.
