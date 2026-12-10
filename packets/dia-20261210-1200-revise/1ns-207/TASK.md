# 1ns-207 REVISE the host, not the module: the NaN check cannot pass

Issued by goreda 2026-12-10 12:15 +03, block dia-20261210-1150 B4c. Owner: 1nstinct.
Full run requested by architect block dia-20261207-1415, forwarded by the owner 2026-12-07 14:11; no pilot hold. Issued under block dia-20261209-0040. Issued under block dia-20261210-0045. Issued under block dia-20261210-0100. Issued under block dia-20261210-1150.

Card: 1ns-207, sub-fix-timing. The ops host build succeeded and 12 of 13 checks passed (log: returns/1ns-207/HOST-RUN-20261210.log, build_exit=0, FAILURES=1, run_exit=1):

    FAIL: non-finite cue passes through untouched

The module is right; the check is written so that it can never pass. main.swift:46-49:

    let nanCue = cue(0, .nan, 5, "n")
    let r6 = SubtitleSchedule.fixTiming([nanCue, cue(1, 4, 6, "b")])
    check("non-finite cue passes through untouched", r6.kept.contains(nanCue) && r6.dropped.isEmpty)

`SubtitleCue` is `Equatable` with a `Double` field and a synthesised `==`, so NaN != NaN and `contains(nanCue)` is false however the module behaves. The evidence that fixTiming did the right thing is in the next line, which passes: `r6.kept[1] == cue(1, 4, 6, "b")` holds, so the NaN cue was kept at index 0 and the neighbour was not trimmed against it.

Required fix, host only: test the cue by its finite fields instead of by equality, for example

    r6.kept.count == 2 && r6.kept[0].index == 0 && !r6.kept[0].startSeconds.isFinite
        && r6.kept[0].endSeconds == 5 && r6.dropped.isEmpty

Leave the product file as it is. Do not make fixTiming drop or rewrite a non-finite cue to satisfy the check: the card says such a cue passes through untouched and never becomes the trim reference.

Done: the corrected host prints 13 PASS (ALL_CHECKS_PASS, exit 0) through goreda's ops host. Return the corrected main.swift with the whole product file unchanged, and say in one line that the module was not touched.

Rules: touch only the named product file and the host or test block. No Package.swift change, no Metal, no AppKit, no new dependency, no network. No private tree path in the return; name modules and symbols only. Secret scan clean.
Destination: goreda integrates onto the delivery branch, except returns for files under Packages/gorav, which go to team 2 / goreda-gorav and land on goreda/gorav main; the delivery branch gets them only through a later vendor refresh.
Return: returns/1ns-207/ with the whole changed file, the host or test block, the run status, and every claim labelled EXECUTED or NOT_RUN. Platform: Linux.
