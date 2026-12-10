# 1ns-206 return - SubtitleAutoLoad: embeddedfonts=no refuses the film's attached fonts

Card: packets/dia-20261210-1150/1ns-206/TASK.md. LEDGER row CONF-global-embeddedfonts, "mpv.conf [global] embeddedfonts=no".
BASE FLAG: the card base is goreda/gorav main b2521a2, not publicly readable. The changed file CHAINS ON 1ns-203's changed file (apply 1ns-202 and 1ns-203 first, or take this whole file, which contains all three). Base text: public gorav tree d323efd5 (identical to LATEST 07091c9c for this file, desk cmp). Find each site by its text.

## Change (Sources/GorAVSubtitles/SubtitleAutoLoad.swift, whole changed file returned)

- New `FontRefusal` enum (typed refusal reason, today only `.embeddedFontsDisabled`), new `FontAttachment` enum (`.available(name:)` / `.refused(name:reason:)`, carrying the attachment NAME only, never a path), and pure `fontAttachments(_:embeddedFonts:)`: the input IS the film's attachment list and the output only echoes names from it, in input order. With `embeddedfonts=no` every attachment is `.refused` with the typed reason and the caller gets no font (no available case exists in the result, so no font paths); with yes every attachment is `.available`. No font is ever read from, or resolved against, a path outside the film's own attachments. Pure, no I/O.

## Host (main.swift)

Pure (no I/O), 6 checks: yes returns every attachment available; no refuses every one with the typed reason; no yields no available case at all; empty list stays empty; names echoed verbatim (never resolved into paths); input order preserved.
Run status here: NOT_RUN - no Swift toolchain on this machine; prerequisite: a Linux Swift toolchain (goreda or in2 runs it; build GorAVSubtitles per the subtitle-tests convention, then main.swift with -I/-L).

## Files

- SubtitleAutoLoad.swift: the whole changed file (1ns-203's file + the addition above).
- base-SubtitleAutoLoad.swift: the file this change started from (= 1ns-203's changed file).
- main.swift: the host.

EXECUTED here: base identity (1ns-203's file) and anchor uniqueness.
NOT_RUN here: the host and any compile (no Swift toolchain); b2521a2 was not read.
