# Desk decision, 1ns-164..171 (G1162 to G1164), in2-139 (H-0933), in2-140 (H-0934). Decision only; goreda integrates.
Mirror: returns/1ns-164..171, in2-139, in2-140. 1ns tarball bytes and sha256 equal the page entries (8 of 8); SHA256SUMS by the desk: all OK in all ten. Secret scan clean. Block dia-20261210-0045 B3 applies. Not built by the desk: Swift, macOS.

| Row | Decision | Notes |
| --- | --- | --- |
| 1ns-164 (in2-37 seek checks into seek-composition-tests) | INTEGRATE as a test port | 164 checks wrapped; four product-side files byte-identical to in2-37 (the desk cmp on the machine file). Target choice is a flagged judgment call. swift test NOT_RUN. |
| 1ns-165 (in2-54 resolve checks into seek-contract-tests) | INTEGRATE as a test port | 32 checks; SeekTarget.swift byte-equal to in2-54 (desk cmp). NOT_RUN. |
| 1ns-166 (in2-52 log line checks into open-url-tests) | INTEGRATE as a test port | 26 checks; GorAVLogLines byte-equal to in2-52 (desk cmp). Target is a judgment call (no log-line target exists). NOT_RUN. |
| 1ns-167 (in2-55 counter checks into open-url-tests) | INTEGRATE as a test port | 18 checks; counter byte-equal to in2-55 (desk cmp). Keep ONE copy of GorAVLogLines if 166 to 168 all land. NOT_RUN. |
| 1ns-168 (in2-56 sampler checks into open-url-tests) | INTEGRATE as a test port | 19 checks; sampler byte-equal to in2-56 (desk cmp). NOT_RUN. |
| 1ns-169 (in2-16 PollDiff checks into observation-tests) | INTEGRATE as a test port, with a finding | PollDiff byte-equal to in2-16 (desk cmp). The lab finds PollApplyGate sits in the gor tree, not gorav, so no gorav target is a literal home; in2-143 asks for the call site. NOT_RUN. |
| 1ns-170 (in2-57/65 cue decoder checks into cue-output-tests) | INTEGRATE as a test port | Carries the in2-65 revision (144 checks); the one added import line is the only difference from in2-65 (desk diff). NOT_RUN. |
| 1ns-171 (in2-58 yt-dlp process host into remote-source-tests) | INTEGRATE as a test port | 70 checks; Package.swift change listed in the return. NOT_RUN. |
| in2-139 (seek machine and adapter wired at the seek call site) | INTEGRATE as patch files for team 2 | Call site GorAVEmbeddedSession.swift:1021 and SeekComposition.swift gate :276 to :285 (against public tree d323efd5, not 81400b46). New SeekGateDriver and 8 gate-driver tests are Linux; the session patch is macOS-only, Mac build NOT_RUN. ExactElapsed byte-equal to in2-37 (desk cmp). Re-base needed if 81400b46 moved these files. |
| in2-140 (SeekTarget.resolve wired) | INTEGRATE as patch files for team 2; caller still open | The public tree has no relative-seek entry, so the lab adds seek(bySeconds:) on the session. Nothing in the public tree calls it: the skip-button code is not public, so the return still lacks an app caller; goreda names it. SeekTarget byte-equal to in2-54 (desk cmp). 32/32 Linux lab run; Mac NOT_RUN. |

Cards (B3): refill to 8 and 8, see QUEUE-1NS and QUEUE-IN2TINCT. Open: in2 8 of 8 (141 to 148), 1ns 8 of 8 (172 to 179).
Not run by the desk: Swift, macOS, PyAV, ffmpeg.
