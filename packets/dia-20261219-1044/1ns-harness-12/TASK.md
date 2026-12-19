# 1ns-harness-12 - de-duplication identity: which cue survives, in what order, keyed on what

Synthetic only: no product source, nothing outside this packet. Your report on `1ns-harness-11` named
the behaviour worth stating instead of leaving implied: one of two adjacent cues with equal parsed
start, end and body was dropped even though their SRT numbers differ, so identity is keyed on parsed
content, not on the index.

**The identity this packet intends, stated once: the parsed `(start, end, body)` triple.** Not the
cue's number, not its raw bytes. Two cues that parse to the same triple are the same cue whatever
number they carry and whatever spacing their timestamp line used. The corpus tests that triple, and
shows the alternatives are not accidentally in use.

Four rules over three timelines: non-adjacent duplicates (two identical cues separated by a different
one - caught, and the first occurrence in file order survives), survivor order on unsorted input (the
surviving order is the file order, and it differs from the time order), parsed equality where the
bytes differ (timestamp spacing), and the raw comparison, shown for contrast.

    sh run.sh        # -> ALL_CHECKS_PASS n=10

Red arm, measured before the cut: key de-duplication on the cue's index in the file - the run
prints `CHECKS_FAILED n=4`, because every case that expects a drop stops seeing one.

Limits: identity and de-duplication over synthetic cues. It does not parse real subtitle files, does
not test a player or product behaviour, and it makes no claim about how a real parser assigns cue
identity - only about the identity this packet states and tests.
