# 1ns-208 return (rebased) - SubtitleCueOutput: blend-subtitles composes the secondary track under the primary

Card: packets/dia-20261210-1150/1ns-208/TASK.md at bridge bea4c9c7. Base: the packet's own export of Sources/GorAVSubtitles/SubtitleCueOutput.swift at gorav b2521a2 (base-SubtitleCueOutput.swift here).
REBASE NOTE: the b2521a2 export of this file is byte-identical to public gorav d323efd5 (cmp EXECUTED), so the changed file is IDENTICAL to the round-112 return; the rebase changes nothing here and says so plainly, per the desk's instruction. What this return adds over the round-112 return: the blend cases in the packet's named test file. Call site per CALL-SITES.md: SubtitleCueOutput(session:) at SubtitleCueDelivery.swift:27 untouched (the new parameter defaults to true).

## Change (Sources/GorAVSubtitles/SubtitleCueOutput.swift, whole changed file returned)

- blendSubtitles Bool, init parameter default true: with yes the secondary cue is emitted under the primary in its own .secondary style slot, primary events first within a sample; with no only the primary slot is iterated. The two slots never overwrite each other. Fencing, the non-finite clock rule, reset and the counters are unchanged.

## Test target (cue-output-main.swift, whole file returned; named in CALL-SITES.md as Sources/cue-output-tests/main.swift)

New block marked 1ns-208 (B1-B8): default yes; both slots with primary first; secondary end on the secondary slot only; disappeared precedes appeared within a slot with old/new identities and the new cue; reset clears the active primary; blend no emits primary only, no secondary event at any clock, counters count primary transitions only.

## Host (main.swift, unchanged from the round-112 return)

Pure (no I/O), 11 checks. Run status here: NOT_RUN - no Swift toolchain on this machine; prerequisite: a Linux Swift toolchain plus GorAVPlaybackCore for the test target (goreda or in2 runs both).

## Files

- SubtitleCueOutput.swift: the whole changed file (identical to the round-112 return).
- base-SubtitleCueOutput.swift: the packet's export (byte-identical to the round-112 base).
- cue-output-main.swift: the packet's test file plus the 1ns-208 block.
- main.swift: the host.

EXECUTED here: base identity (cmp of the packet export against the round-112 base: identical).
NOT_RUN here: the host, the test target and any compile (no Swift toolchain).
