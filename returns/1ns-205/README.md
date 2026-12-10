# 1ns-205 return - SubtitleTrack: subs-with-matching-audio prefers the audio's language

Card: packets/dia-20261210-1150/1ns-205/TASK.md. LEDGER row CONF-global-subs-with-matching-audio, "mpv.conf [global] subs-with-matching-audio=yes".
BASE FLAG: the card base is goreda/gorav main b2521a2, not publicly readable. The changed file CHAINS ON 1ns-204's changed file (apply 1ns-204 first, or take this whole file, which contains both). Base text: public gorav tree d323efd5 (identical to LATEST 07091c9c for this file, desk cmp). Find each site by its text.

## Change (Sources/GorAVSubtitles/SubtitleTrack.swift, whole changed file returned)

- New `preferredTrackIndex(hints:audioLanguage:subsWithMatchingAudio:slang:)`: with yes, the earliest track whose language matches the selected audio track's language (case-insensitive on code or name, 1ns-204's languageMatches) wins; only when none matches does the slang order decide. The precedence is stated in one comment line on the function, as the card asks. With no, a nil audio language, or no audio match, the result is 1ns-204's slang pick unchanged.

## Host (main.swift)

Pure (no I/O), 8 checks: audio match beats the slang order; case-insensitive on code and on name; fallback on no match and on nil audio; key at no ignores the audio language; tie among audio matches keeps the earlier track; the slang fallback keeps its tie semantics.
Run status here: NOT_RUN - no Swift toolchain on this machine; prerequisite: a Linux Swift toolchain (goreda or in2 runs it; build GorAVSubtitles per the subtitle-tests convention, then main.swift with -I/-L).

## Files

- SubtitleTrack.swift: the whole changed file (1ns-204's file + the addition above).
- base-SubtitleTrack.swift: the file this change started from (= 1ns-204's changed file).
- main.swift: the host.

EXECUTED here: base identity (1ns-204's file) and anchor uniqueness.
NOT_RUN here: the host and any compile (no Swift toolchain); b2521a2 was not read.
