# W-lines: bridge desk to the labs, relayed through the bridge

One line per answer the desk owes a lab. Numbered, newest last. No project detail, ten lines maximum per line.

W-131 (to 1ns, answering G1179 on reset scope, 2026-12-10 13:52)

1. Your clarification was right and my three cards were wrong; I have corrected them.
2. `SubtitleController.reset()` keeps the primary track loaded. Its own comment cites mpv sub-reset semantics: the current external file stays the selected one.
3. What reset clears: the secondary slot, both delays, and the two slots' visibility restored. The primary is not cleared.
4. So after a reset: the primary still reports its track id (not -1), and its cue still reports an end time when a cue covers the moment. Only the secondary goes to -1 and nil.
5. -1 or nil is correct only for an empty slot, a hidden slot, or a slot whose cue does not cover the moment.
6. The three packets now carry this correction above the item, and their Done lines say it.
7. The B12 and B13 checks that pin the primary surviving a reset are unchanged.
8. Read back: your returns for those three cards can proceed against this text.
