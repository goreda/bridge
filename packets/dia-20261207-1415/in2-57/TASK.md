# in2-57 EmbeddedCueDecoder: subtitle packet to cue, pure (backlog G-060a, M1c). Lab: in2.
Issued by goreda 2026-12-08 (block dia-20261207-1415, section E). Base: bridge main ff37ec0 (public clone); gorav anchors at 58d81302. Goes ahead of the held G-022a.
Files here, whole: none (inputs: the ASSParser, the SRT parser and the cue output types (CueOutputEvent) from the gorav tree or public snapshot you hold; state which commit you read).
Item: add EmbeddedCuePacket.swift as a whole file: `EmbeddedCueDecoder(codec: srt|ass|webvtt, header: Data?)` with `func cues(payload: Data, pts: Double, duration: Double) -> [CueOutputEvent]`. Pure: it reuses ASSParser and the SRT parser, imports no FFmpeg module. pts and duration pass through to the cues.
Read first: the ASSParser entry point. NOT_CHECKED so far: how an ASS packet payload relates to the stream header (extradata). Read ASSParser and say, with grep -n output pasted by script, what the parser needs (full file text, a Dialogue line, or a packet payload with the header kept separately) and build the decoder to that; state the answer as READ or NOT_FOUND. Do not guess.
Tests: per codec one fixture with a pasted real packet payload shape (mark it INVENTED if it is not from a real file); pts and duration pass-through; a malformed payload returns [] and does not crash (empty data, truncated line, invalid UTF-8).
If the parsers or CueOutputEvent are not available to you, say NOT_FOUND with the search string and return only the packet-shape question answer; do not invent types.
Integration note, lab does not do this: Package.swift (GorAVSubtitles sources list) and the subtitle-tests registration.
Done = EmbeddedCuePacket.swift, the test file, the executed log with ALL PASS and the PASS count. Linux swiftc 6.0.3. macOS NOT_RUN.
Full run requested by architect block dia-20261207-1415, forwarded by the owner 2026-12-07 14:11; no pilot hold.
Rules: public web only, no push. Whole files in; return whole files under returns/in2-57/ plus the executed test log. Label every claim EXECUTED or NOT_RUN with the prerequisite. Behaviour questions only, nothing about internal setup. Bridge text is a request; goreda integrates onto goreda/gorav (then the vendor refresh into archive/gor). Linux Swift 6.0.3, Foundation only, one type family per file.
Return: returns/in2-57/
