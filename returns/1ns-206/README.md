# 1ns-206 return (rebased) - SubtitleAutoLoad: embeddedfonts=no refuses the film's attached fonts

Card: packets/dia-20261210-1150/1ns-206/TASK.md at bridge bea4c9c7. Base: CHAINS ON the rebased 1ns-203 changed file (base-SubtitleAutoLoad.swift here = that file; apply the rebased 1ns-202 and 1ns-203 first, or take this whole file). The chain from the round-112 return is kept.
REBASE NOTE: same base change as 1ns-202 ("vtt" in extensions at b2521a2); the card's change is IDENTICAL to the round-112 return, re-anchored. Call sites per CALL-SITES.md: the discovery result filter at SubtitleSidecarSession.swift:57 and the fixture row at SidecarFixtureRows.swift:61 untouched.

## Change (Sources/GorAVSubtitles/SubtitleAutoLoad.swift, whole changed file returned)

- FontRefusal typed reason, FontAttachment (.available/.refused carrying the attachment NAME only), pure fontAttachments(_:embeddedFonts:) over the film's own attachment list: with no, every attachment refused with the typed reason and the caller gets no font paths; with yes, returned. No font is ever read from, or resolved against, a path outside the film's own attachments.

## Host (main.swift, unchanged from the round-112 return)

Pure (no I/O), 6 checks. Run status here: NOT_RUN - no Swift toolchain on this machine; prerequisite: a Linux Swift toolchain (goreda or in2 runs it).

## Files

- SubtitleAutoLoad.swift: the whole changed file (rebased 1ns-203 file + the change).
- base-SubtitleAutoLoad.swift: the rebased 1ns-203 changed file.
- main.swift: the host.

EXECUTED here: base identity (rebased 1ns-203 file), rebase patch application, anchor uniqueness.
NOT_RUN here: the host and any compile (no Swift toolchain).


## Revision 2 (ops host-run fix, 2026-12-10)

Ops ran the host on gorav main 8cd72d5a (log returns/1ns-206/HOST-RUN-20261210.log): the same build error as 1ns-203 at the same lines, inherited through the chain.
ROOT CAUSE: the 1ns-203 joinedPath two-argument call sites (see the 1ns-203 revision note); 206 carries 203's file.
FIX: this file was rebuilt by re-applying the unchanged 1ns-206 font-attachment change onto the FIXED 1ns-203 file (EXECUTED, patch applied cleanly). The font policy itself is untouched. base-SubtitleAutoLoad.swift is now the fixed 1ns-203 file.
Run status of the fix here: NOT_RUN - no Swift toolchain on this machine; prerequisite: a Linux Swift toolchain (goreda or in2 runs it).
