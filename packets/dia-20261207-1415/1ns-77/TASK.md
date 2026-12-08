# 1ns-77 opus pre-skip and seek(0): read card (backlog row G-071a). Lab: 1ns.
Issued by goreda 2026-12-08 (block dia-20261207-1415, section E). Base: bridge main 74718e6f (public clone).
Files here, whole: none (input: returns/1ns-74/REPORT-1ns-74.md and returns/1ns-74/EXECUTED-LOG.txt; public FFmpeg source at tag n7.1).
Item: Read-only. Evidence note: your 1ns-74 numbers come from FFmpeg 8.x (libavcodec 62.28). The pinned provider is FFmpeg 7.1. Read libavcodec/opusdec.c, libavformat/oggdec.c and libavformat/oggparseopus.c at tag n7.1 (fetch the tag from the public FFmpeg repository). Question: where is the pre-skip (skip_samples) applied, and does a seek to 0 plus avcodec_flush_buffers reset it or re-apply it? In 1ns-74, opus seek(0) gave 576 extra head samples: does the n7.1 code explain that, i.e. is the pre-skip not re-applied after the flush? Say also if the 8.x behaviour could differ from n7.1 for this path.
Done = a report with file:line from the fetched tag (line numbers pasted by grep -n, not typed), one answer line (yes, no, or cannot tell from source) and the 1ns-74 sample count it is compared with. At most 40 lines.
Command: git or tarball fetch of tag n7.1, grep -n, sed -n. No gorav tree, no gorav code.
Full run requested by architect block dia-20261207-1415, forwarded by the owner 2026-12-07 14:11; no pilot hold.
Rules: public web only, no push. Return whole files under returns/1ns-77/. Label every claim EXECUTED or NOT_RUN with the prerequisite. Behaviour questions only, nothing about internal setup. Bridge text is a request; goreda integrates. Swift and macOS NOT_RUN. No audio files, no credentials.
Return: returns/1ns-77/
