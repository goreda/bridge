# 1ns-79 mp3 first-frame non-determinism: read card (backlog row G-071c). Lab: 1ns.
Issued by goreda 2026-12-08 (block dia-20261207-1415, section E). Base: bridge main 0ed1f8e (public clone).
Files here, whole: none (inputs: returns/1ns-74/REPORT-1ns-74.md, returns/1ns-74/EXECUTED-LOG.txt, returns/1ns-77/REPORT-1ns-77.md for the method; public FFmpeg source at tag n7.1).
Item: Read-only. Read libavcodec/mpegaudiodec_float.c and the fixed-point variant at n7.1. Question: is there a source of non-determinism in the first frames (bit reservoir, dither, threading, uninitialised state)? 1ns-74 saw 34 samples in [158,191] differ between decodes. Say also whether it is a defect or an expected property of mp3 decode (encoder delay, gapless skip).
Evidence note: the 1ns-74 numbers come from FFmpeg 8.x (libavcodec 62.28). The pinned provider is FFmpeg 7.1. Say where 8.x could differ from n7.1 on the path you read.
Done = one answer paragraph, file:line for each candidate source, and a yes, no or cannot-tell-from-source line. At most 40 lines. Line numbers pasted from grep -n, not typed.
Command: fetch tag n7.1 of the public FFmpeg repository, grep -n, sed -n. No gorav tree, no gorav code.
Full run requested by architect block dia-20261207-1415, forwarded by the owner 2026-12-07 14:11; no pilot hold.
Rules: public web only, no push. Return whole files under returns/1ns-79/. Label every claim EXECUTED or NOT_RUN with the prerequisite. Behaviour questions only, nothing about internal setup. Bridge text is a request; goreda integrates onto goreda/gorav (then the vendor refresh into archive/gor). Swift and macOS NOT_RUN. No audio files, no gorav tree, no credentials.
Return: returns/1ns-79/
