# 1ns-B07 PROP-sub-scale (BACKLOG-1NS rank 7, pulled 2026-12-10 21:15 UTC)

waiting on: cue/track test target file (gorav main tip; not bridge-readable), since 2026-12-10 21:09 UTC

Files:
- SubtitleCue.swift (whole changed file; CHAINED on 1ns-223's changed file:
  apply 1ns-223 first, or take this whole file. INDEPENDENT of 1ns-B06:
  either order lands, both append to the same file end)
- base-SubtitleCue.swift (1ns-223's changed file, for the diff)
- BASE-SHA256.txt
- B07-tests.swift (test block for the cue/track target's main-tip test
  file, not bridge-readable; same REQUEST file prerequisite as 1ns-223)

Change (pure): the sub-scale property read path, same shape as 1ns-B06's
sub-pos read, with the launch sub-scale value as the fallback and the
SOURCE of the value reported on every read: SubScale (factor), SubScaleSource
(.property / .launchFallback), SubScaleRead (.nonFinite / .value(_:source:)),
readSubScale(raw:launchFallback:) -> SubScaleRead. A present but non-finite
report is .nonFinite and never silently falls back; an unset property falls
back to the caller's launch value with source .launchFallback; a non-finite
fallback is refused.

LAUNCH VALUE: the fallback is the caller's input. gor's launch line is
--sub-scale=\(SubtitleSizePreference.restored() ?? 1) (LAUNCH-sub-scale,
snapshots/LATEST/gorav/docs/LEDGER.tsv:60), so the launch default factor is
1 when no preference was restored; this module never invents it.

UNIT: sub-scale is a font-size multiplier (mpv manual), default 1; carried
uninterpreted, no re-clamp.

LEDGER evidence line: PROP-sub-scale | mpv property sub-scale | gor
poll/observe table plus input.conf:31-32 plus PPController bounded property
guard (snapshots/LATEST/gorav/docs/LEDGER.tsv:20).

gor call-site diff: none named by the card; stated, not invented.

EXECUTED here: construction. NOT_RUN: cue/track target run; prerequisite:
Linux Swift 6.0.3 plus the main-tip cue/track test file; goreda or in2
runs it.

Secret scan: `grep -rniE '(api[_-]?key|secret|password|token|private key)'
SubtitleCue.swift B07-tests.swift` -> exit 1 (no matches; clean).
No private tree paths. Not pushed.

REVISION 2 (desk run 2026-12-11 00:45, test-side revise: the fragment
called a member on the wrong type; SubScale and SubScaleSource is a file-level public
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
