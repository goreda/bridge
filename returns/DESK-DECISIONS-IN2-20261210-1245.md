# Desk decisions, in2-167 to in2-173 (H-0957 to H-0963). Decision only; goreda integrates.

Mirror: returns/in2-167..173. All seven archive sha256 values equal the page entries; every inner SHA256SUMS verified by the desk, 0 FAIL. Each folder has DESK-NOTE.txt.

Every return is author-run on Linux Swift 6.0.3 by the lab itself (in2 has a toolchain), which is the evidence class the lab declares as author-run.

| Card | What it does | Run in the archive | Desk decision |
| --- | --- | --- | --- |
| in2-167 | HostTransform pixel rect agrees with the rendered quad for fill and crop; invalid crop is a typed refusal | hosttransform-tests 50/50 PASS (run.log) | INTEGRATE. The author flagged a base deviation: the stated base was bridge tip 27d01ab3 and the tree is a clean copy of the public snapshot gorav-d323efd5; the module does not depend on that difference. |
| in2-168 | sub-scale property path, clamped, non-finite refused | 36 PASS, 4 FAIL (run-v2.log); vendored run ALL_CHECKS_PASS | INTEGRATE. The four FAILs are main's own .vtt block and the returned product file has no vtt support at all (desk grep: 0 hits), so they cannot pass on any bridge-readable tree. Base gap, not a regression. |
| in2-169 | sub-pos percent path between the safe margins | 33 PASS, 4 FAIL (run-v2.log) | INTEGRATE, same four .vtt rows, same base gap. |
| in2-170 | sub-start read path over the cue output | v2 does not compile (cue-output-tests/main.swift:318 SubtitlePacketSequencer, :367 EmbeddedCueSession, :379 EmbeddedCuePortChecks not in scope); v1 snapshot run 157/157 | REVISE. A host that names symbols the shipped tree does not have evidences nothing. The card stays open. |
| in2-171 | configured sub-font-size 30 is the rendered base | 32 PASS, 4 FAIL (run-v2.log) | INTEGRATE, same four .vtt rows. |
| in2-172 | sub-margin-x and sub-margin-y move the safe rectangle | 33 PASS, 4 FAIL (run-v2.log) | INTEGRATE, same four .vtt rows. The margin unit (one scaled pixel = windowHeight/720) is the author's reading of the mpv manual; the desk records it as the card's stated rule, not as a verified fact. |
| in2-173 | sub-line-spacing and sub-spacing change the block metrics | 33 PASS, 4 FAIL (run-v2.log) | INTEGRATE, same four .vtt rows. |

## The four FAILs, named

In every one of 168, 169, 171, 172 and 173 the same four rows fail, and they are main's own subtitle 2b block, not the card's cases:

    FAIL: load .vtt -> 2 cues
    FAIL: vtt cue times
    FAIL: vtt load carries no ASS data
    FAIL: autoload discovers .vtt sidecars

They need .vtt sidecar loading in SubtitleTrack and SubtitleAutoLoad, which exists on gorav main and on neither the vendored package nor the public snapshot d323efd5 the lab can read. The desk checked the claim rather than accepting it: the returned product files carry no vtt path at all.

## What closes these cards

Six of the seven (167 to 169, 171 to 173) are integrated decisions whose closure is an ops run against the gorav main tree, where the .vtt block exists and the four rows can pass or fail for a real reason. in2-170 stays open on a revise: the v2 host must compile against the tree it ships with.
