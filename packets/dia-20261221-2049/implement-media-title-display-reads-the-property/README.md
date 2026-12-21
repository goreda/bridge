# implement-media-title-display-reads-the-property

Project: gor. Kind: measure.
Base: gor 2ddfc14e

Where the on-screen media title comes from, and what the observation key does instead: the display block reads the
mpv property `media-title` (`PPController.swift:3000`), shows it at `:3006` and caches it at `:3008`; the fallback
when no title is supplied derives one from the file path (`SubtitleView.swift:1674-1677`); the surface's own
`mediaTitle` key is declared at `ObservationSurface.swift:31` and written into engine state at
`EngineObservation.swift:134`, and the carried display ranges hold no read of it.

**This image is a measurement, not a change.** The baseline surface travels whole and five source ranges travel with
their line digests; the eleven checks are line-claim checks over those bytes. The product is NOT_RUN.

Checks: 11, all green (`bash run.sh`). Fields the claim turns on: `media-title`, `state.mediaTitle`,
`parseMediaTitle`, `titleFallback`, `spineUI.setTitle` - `files/claim-fields.txt`, read by `files/check.py`.
