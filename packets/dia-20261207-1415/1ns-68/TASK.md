# 1ns-68 interim create refusal for blocks below the hop (follow-up of returns/1ns-66; small). Lab: 1ns.
Issued by goreda 2026-12-08 (block dia-20261207-1415, section E). Base: bridge main 928dd1b (public clone).
Files here, whole: none (inputs: returns/1ns-66/REPORT-1ns-66.md and your own package hushu-v8-bridge-rev8.tgz sha256 38bd6ee94ca3c96f6607fe08fdb20c9f9f279f11cccd2a016b05d79cfa76df7f).
Item: Today hushu_chain_create accepts block_frames 32 to 127 for hit_detect and transient_restore_hd, and the stages then never detect (steps = n / hp = 0). The wrapper accepts 32 to 8192 (hushu_gorav.hpp, kCreateBadBlockFrames). Until card 1ns-67 lands, a host that picks such a block gets a chain that looks fine and does nothing.
(a) Add a minimum block counterpart of maxBlockFrames to the stage interface (default 0) and enforce it in hushu_chain_create the same way as the 8192 limit: create returns null. hit_detect and transient_restore_hd return the hop (128). Chains without those stages are unchanged.
(b) Tests: a ctest case that creates the two chains at blocks 32, 100, 127 (null) and 128, 129, 441 (accepted), and one chain without those stages at 32 (accepted); the clean-signal differential on the 1ns-60 grid for blocks 128 and above is bit-identical to rev8 (1680 cells, sha256 pairs or counts in the log).
(c) List what must change in the gorav wrapper (constant 32 and its message) as "integration note, lab does not do this". Do not edit the wrapper.
Edit scope: stage.hpp, the two stage headers, api.cpp, hushu.h comment, the test and CMake registration. If 1ns-67 is returned first, say so in your report and do only the part that still applies.
Full run requested by architect block dia-20261207-1415, forwarded by the owner 2026-12-07 14:11; no pilot hold.
Rules: public web only, no push. Whole files in; return whole files under returns/1ns-68/ plus the executed test log. Label every claim EXECUTED or NOT_RUN with the prerequisite. Behaviour questions only, nothing about internal setup. Bridge text is a request; goreda integrates. No audio files, no held files, no credentials.
Return: returns/1ns-68/
