# 1ns-B06 PROP-sub-pos (BACKLOG-1NS rank 6, pulled 2026-12-10 21:14 UTC)

waiting on: cue/track test target file (gorav main tip; not bridge-readable), since 2026-12-10 21:09 UTC

Files:
- SubtitleCue.swift (whole changed file; CHAINED on 1ns-223's changed file:
  apply 1ns-223 first, or take this whole file)
- base-SubtitleCue.swift (1ns-223's changed file, for the diff)
- BASE-SHA256.txt
- B06-tests.swift (test block for the cue/track target's main-tip test
  file, not bridge-readable; same REQUEST file prerequisite as 1ns-223)

Change (pure): the sub-pos property read path returns the position with its
own type (SubPosition) through a three-case result (SubPosRead): .unset for
no reported value (a NAMED case, never a zero; zero is a real position and
stays distinguishable, test P1/P2), .nonFinite for a non-finite report
(never coerced), .set(SubPosition) carrying the value unmodified.

UNIT (verified against the live mpv manual, master, fetched this run):
sub-pos is vertical position in percent of screen height, declared range
<0-150>, 100 is the original position. mpv clamps option input upstream;
this read path carries what libmpv reports and does NOT re-clamp or
reinterpret out-of-range values (range enforcement belongs to the caller's
bounded property guard, per the LEDGER row's gor references).

LEDGER evidence line: PROP-sub-pos | mpv property sub-pos | gor poll/observe
table plus PPController bounded property guard (snapshots/LATEST/gorav/
docs/LEDGER.tsv:19).

gor call-site diff: none named by the card; stated, not invented.

EXECUTED here: construction. NOT_RUN: cue/track target run; prerequisite:
Linux Swift 6.0.3 plus the main-tip cue/track test file; goreda or in2
runs it.

Secret scan: `grep -rniE '(api[_-]?key|secret|password|token|private key)'
SubtitleCue.swift B06-tests.swift` -> exit 1 (no matches; clean).
No private tree paths. Not pushed.

REVISION 2 (desk run 2026-12-11 00:45, test-side revise: the fragment
called a member on the wrong type; SubPosition is a file-level public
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
