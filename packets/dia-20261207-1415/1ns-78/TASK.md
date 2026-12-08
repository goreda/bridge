# 1ns-78 aac state after avcodec_flush_buffers: read card (backlog row G-071b). Lab: 1ns.
Issued by goreda 2026-12-08 (block dia-20261207-1415, section E). Base: bridge main 0ed1f8e (public clone).
Files here, whole: none (inputs: returns/1ns-74/REPORT-1ns-74.md, returns/1ns-74/EXECUTED-LOG.txt, returns/1ns-77/REPORT-1ns-77.md for the method; public FFmpeg source at tag n7.1).
Item: Read-only. Read libavcodec/aacdec*.c (and aac/ if it exists at n7.1) and libavcodec/aac_defines or sbr files as needed. Question: which decoder state survives avcodec_flush_buffers (SBR, PS, overlap buffers, previous-frame data), and why would the first ~69127 samples differ after seek(0)+flush if that state is not reset? Also say which AAC profile the generated stream in 1ns-74 is (LC or HE), from the 1ns-74 log, not from memory.
Evidence note: the 1ns-74 numbers come from FFmpeg 8.x (libavcodec 62.28). The pinned provider is FFmpeg 7.1. Say where 8.x could differ from n7.1 on the path you read.
Done = one answer paragraph, file:line for each surviving state, and the profile with its log line. At most 40 lines. Line numbers pasted from grep -n, not typed.
Command: fetch tag n7.1 of the public FFmpeg repository, grep -n, sed -n. No gorav tree, no gorav code.
Full run requested by architect block dia-20261207-1415, forwarded by the owner 2026-12-07 14:11; no pilot hold.
Rules: public web only, no push. Return whole files under returns/1ns-78/. Label every claim EXECUTED or NOT_RUN with the prerequisite. Behaviour questions only, nothing about internal setup. Bridge text is a request; goreda integrates onto goreda/gorav (then the vendor refresh into archive/gor). Swift and macOS NOT_RUN. No audio files, no gorav tree, no credentials.
Return: returns/1ns-78/
