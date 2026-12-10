# 1ns-207 run request: the corrected non-finite check, same bytes

Desk, 2026-12-10 12:25. Card 1ns-207 stays open until this run exists. No product file changes: the card's product file is the one already in this folder (SubtitleSchedule.swift, G1177 body), and the module is not touched by this request.

What to run: the same build the ops host used for the earlier 1ns-207 run, with `main-corrected.swift` in place of `main.swift` as the host. The only difference is the check on line 48.

    swift build --product ns-host-207 && .build/debug/ns-host-207

Expected if the desk's reading is right: 13 PASS, ALL_CHECKS_PASS, exit 0.
Expected if the desk is wrong: the same FAIL, and 1ns-207 becomes a product revise with this log as the evidence.

Why the original check cannot pass, in one line: `kept.contains(nanCue)` compares cues with the synthesised `==`, and a cue holding NaN is not equal to itself, so the expression is false whatever the module does. The check on the next line, `r6.kept[1] == cue(1, 4, 6, "b")`, passes in the earlier run, which is only possible if two cues were kept and the NaN cue sits at index 0.

Log: write it into this folder as HOST-RUN-207-CORRECTED.log and say which body was built.
