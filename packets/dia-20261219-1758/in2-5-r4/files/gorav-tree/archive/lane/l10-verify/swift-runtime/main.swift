// dv-runtime-probe (block 168 L10): REAL old-L3 v4 provider runtime leg.
//
// Opens a real DV HEVC stream with the trunk FFmpegSoftwareDecoder (pinned
// ffmpeg 894da5ca), waits for the first video frame, then reads its Dolby
// Vision RPU side data through DVRPUL3Bridge.read - the exact production
// call shape (scoped borrow, typed bounded copy inside the turn, hash +
// reference parse on the owned copy after the turn).
//
// Usage: dv-runtime-probe <in.hevc> [maxFrames]
// Exit 0 = DVRPU_READ_OK with a parsed header; non-zero otherwise.
// Linux-scope evidence: not a Mac, safety, or acceptance claim.
