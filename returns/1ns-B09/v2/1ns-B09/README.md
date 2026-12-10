# 1ns-B09 PROP-sub-start / PROP-sub-end (BACKLOG-1NS rank 9, pulled 2026-12-10 21:16 UTC)

waiting on: cue/track test target file (gorav main tip; not bridge-readable), since 2026-12-10 21:09 UTC

Files:
- SubtitleCue.swift (whole changed file; CHAINED on 1ns-223's changed file:
  apply 1ns-223 first, or take this whole file. INDEPENDENT of B06/B07:
  all three append to the same file end in any order)
- base-SubtitleCue.swift (1ns-223's changed file, for the diff)
- BASE-SHA256.txt
- B09-tests.swift (test block for the cue/track target's main-tip test
  file, not bridge-readable; same REQUEST file prerequisite as 1ns-223)

Change (pure): ONE card for the cue-time property pair, the family rule
applied to two rows on one read path. CueTimeRead (cueIndex + seconds),
CueTimeReadResult (.noActiveCue / .nonFinite / .value), and the pair
readSubStart(activeCue:) / readSubEnd(activeCue:). Both ends report the
SAME cue (test T1/T1b) and refuse the SAME way when no cue is active:
.noActiveCue for both (test T2/T2b), matching mpv reporting these
properties as unavailable when no subtitle line is current. Zero is a real
start time, not a refusal (test T3). Times are seconds, the mpv unit for
these properties.

LEDGER evidence lines: PROP-sub-start | gor MPVCommand poll/observe table
plus PPController literal/table references (snapshots/LATEST/gorav/docs/
LEDGER.tsv:21); PROP-sub-end | same shape (LEDGER.tsv:18).

gor call-site diff: none named by the card; stated, not invented.

EXECUTED here: construction. NOT_RUN: cue/track target run; prerequisite:
Linux Swift 6.0.3 plus the main-tip cue/track test file; goreda or in2
runs it.

Secret scan: `grep -rniE '(api[_-]?key|secret|password|token|private key)'
SubtitleCue.swift B09-tests.swift` -> exit 1 (no matches; clean).
No private tree paths. Not pushed.

REVISION 2 (desk run 2026-12-11 00:45, test-side revise: the fragment
called a member on the wrong type; CueTimeRead is a file-level public
type, not a member of SubtitleCue). TEST FRAGMENT ONLY: the product file is
byte-identical to the mirrored return the desk byte-checked, and the
fragment now references the file-level types directly. The read entry
points (SubtitleCue.readSubPos / readSubScale / readSubStart / readSubEnd)
ARE extension members and keep their qualifier.

Run command (desk convention, named so the next batch does not rebuild the
invocation): Linux Swift 6.0.3, module GorAVSubtitles built alone, swiftc
-parse-as-library -I <module dir> -L <module dir> -lGorAVSubtitles
<runner carrying this fragment> -o run && ./run; target named for the
block: SubtitleTrackTests runner shape (check(cond, name), ALL_CHECKS_PASS/
exit 0, FAILURES=n/exit 1). The mirrored main-tip SubtitleTrackTests.swift
(69b29210...) is now on the bridge if the desk prefers appending to the
real file. NOT_RUN here; ops batch route.
