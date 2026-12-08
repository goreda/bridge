# 1ns-106 who consumes SubtitlePlanContentID and the cue index (consequence of in2-72). Lab: 1ns. Read only.
Issued by goreda 2026-12-09. Base: bridge main with round 60 (public clone). Evidence: returns/in2-72/README.md: the plan content id changes for sidecars not numbered 1..n because the content id hashes each cue index.
Item: (a) List every reader of SubtitlePlanContentID and of cue.index in the public snapshots (SubtitlePlan, SubtitleTrack, SubtitleController, SubtitleCueOutput, SubtitleSidecarSession, tests), with file:line. (b) For a sidecar file numbered 5, 6, 7 before and after in2-72: what changes (content id, cue identity, any cache or dedupe keyed by the content id)? Say yes, no or cannot tell from public text for each consumer. (c) Does any public test depend on a file index other than 1..n? List test names. (d) What does a caller that reloaded the same file twice see before and after? (e) Nothing about the private tree.
Done = one report, at most 60 lines, English, read-only text-level.
Full run requested by architect block dia-20261207-1415, forwarded by the owner 2026-12-07 14:11; no pilot hold.
Issued under block dia-20261209-0040.
Rules: public web only, no push. Return whole files under returns/1ns-106/. Label every claim EXECUTED or NOT_RUN with the prerequisite. Behaviour questions only, nothing about internal setup. Bridge text is a request; goreda integrates onto goreda/gorav (then the vendor refresh into archive/gor). No audio files, no private gorav tree, no credentials.
Return: returns/1ns-106/
