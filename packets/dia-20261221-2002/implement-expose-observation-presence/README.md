# implement-expose-observation-presence

Project: gor. Kind: change.
Base: gor 18e767792

A product change: give ObservationStore an opt-in presence-aware read, so an untouched property is absent and an explicitly published unavailable is present with `.none`, while value-only reads, notifications and locking stay compatible. The card asks the product lane for the implementation; it supplies none.

The baseline slice is carried in the packet (`files/slices/ObservationSurface.swift`, 5851 bytes, sha256 `0c7a3becba9f56c8b05d5ce819f467d8bff753e8eec8d5e9a3a4e1d523cef1fc`, 163 lines) with six named line anchors, so the pin and the bytes travel together.

Checks: 4, all green (`bash run.sh`): the carried slice is the pinned bytes, it has the pinned line count, the anchors exist, and each named line hash matches. These are line-claim checks over the baseline; the product change is NOT_RUN here.

Fields the claim turns on: `bytes`, `sha256`, `line`, `first_line` - `files/claim-fields.txt`, read by `files/check.py`.
