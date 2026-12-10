# 1ns-208 return - SubtitleCueOutput: blend-subtitles composes the secondary track under the primary

Card: packets/dia-20261210-1150/1ns-208/TASK.md. LEDGER row CONF-global-blend-subtitles, "mpv.conf [global] blend-subtitles=yes".
BASE FLAG: the card base is goreda/gorav main b2521a2, not publicly readable. Base text: public gorav tree d323efd5 (identical to LATEST 07091c9c for this file, desk cmp). Find each site by its text.

## Change (Sources/GorAVSubtitles/SubtitleCueOutput.swift, whole changed file returned)

- New `blendSubtitles: Bool` property, init parameter defaulting to true (existing callers unchanged). With YES the secondary track's active cue is emitted under the primary one in its own style slot: slot .secondary on every event, primary events precede secondary events within a sample, so the renderer stacks secondary under primary. With NO sample() iterates the primary slot only: the secondary slot produces no events and holds no state. The two slots never overwrite each other: each carries its own current identity (currentPrimary/currentSecondary, as today) and its own slot on every event. Session fencing, the non-finite clock rule, reset() clears and the counters are unchanged.

## Host (main.swift)

Pure (no I/O), 11 checks: default is blend yes; both slots appear with primary before secondary; a secondary cue end emits disappeared on the secondary slot only; within a slot disappeared precedes the replacing appeared, carrying old identity, new identity and the new cue; reset() clears the active primary slot; blend no emits the primary cue only, no secondary event at any clock, counters count primary transitions only; wrong session fenced, non-finite clock skipped (both unchanged).
Run status here: NOT_RUN - no Swift toolchain on this machine; prerequisite: a Linux Swift toolchain (goreda or in2 runs it; build GorAVSubtitles per the subtitle-tests convention, then main.swift with -I/-L).

## Files

- SubtitleCueOutput.swift: the whole changed file.
- base-SubtitleCueOutput.swift: the file this change started from (public gorav d323efd5, == LATEST 07091c9c).
- main.swift: the host.

EXECUTED here: base identity (cmp across public mirrors), anchor uniqueness.
NOT_RUN here: the host and any compile (no Swift toolchain); b2521a2 was not read.
