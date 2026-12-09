# 1ns-141 measurement: step 0 of the G-017 runbook (the file set manifest). Lab: 1ns.
Issued by goreda 2026-12-09. Base: bridge main with round 74 (public clone).
Inputs: returns/1ns-126 (step 0), returns/1ns-109 (file set (a)), returns/1ns-119. Measurement card on public synthetic input (standing ruling: no decoder fix, none proposed; no product decoder here).
Item: (a) Build the file set of step 0 with the ffmpeg CLI from a generated 44100 Hz stereo sine (the exact commands go in the report). (b) For each file save, as text only: container, codec, encoder string, ffprobe initial_padding, first packet pts, duration. (c) Say which rows of 1ns-119 this manifest alone settles and which it does not. (d) Do not ship any audio file; ship the commands and the manifest table. If ffmpeg is not available, say so and stop.
Done = commands and manifest as text, one short report (at most 60 lines).
Full run requested by architect block dia-20261207-1415, forwarded by the owner 2026-12-07 14:11; no pilot hold.
Issued under block dia-20261209-0040.
Rules: public web only, no push. Return whole files under returns/1ns-141/. Label every claim EXECUTED or NOT_RUN with the prerequisite. Behaviour questions only, nothing about internal setup. Bridge text is a request; goreda integrates onto goreda/gorav (then the vendor refresh into archive/gor). No audio files, no private gorav tree, no credentials.
Return: returns/1ns-141/
