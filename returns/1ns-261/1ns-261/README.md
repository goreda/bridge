# 1ns-261 PROP-seeking: the seek flag as a typed state that carries the origin it returns to

Product work from bridge round 265, packets/dia-20261211-1215/1ns-261. Row
milestone M1. Base pin gorav 1351be55. The product file is NEW (no
SeekReportReading.swift exists at 1351be55, so there is no base export for
it; the packet's SYMBOL-ABSENCE.txt shows zero occurrences of seekReport,
SeekReport and SeekReturnState in the 125-file export, re-verified here over
the 146-file closure at 1351be55, snapshot d99339ca: 0 hits). The packet's
files/PlayerControlPlane.swift (sha256
39b9a597dc994ff60b37c2c890604b6cda7277e9a297b142e3a365ada1e601a2) was
verified byte-identical to the packet copy; per the card it is reference
only: the reading agrees with seekOrigin at :40 and the file is not edited.
No held Photon/Grain file was read or used.

## What the product adds (new file SeekReportReading.swift)

- SeekReturnState: exactly two cases, .playing and .paused, raw values
  "playing" and "paused".
- SeekReport: exactly three cases, .unavailable, .idle,
  .seeking(returnTo: SeekReturnState).
- SeekReportRefusal: exactly five cases (.empty, .notABool(reported:),
  .returnStateMissing, .returnStateOnIdle(reported:),
  .returnStateUnrecognised(reported:)), CustomStringConvertible naming the
  field and the value in the module's refusal style.
- seekReport(reported:returnTo:): nil reported -> .success(.unavailable)
  (absent is not "not seeking"); trim; empty -> .empty; bool spellings
  case-insensitive yes/true/1 and no/false/0, anything else -> .notABool
  carrying the string as passed; false with a non-nil origin ->
  .returnStateOnIdle as passed, otherwise .idle; true with nil origin ->
  .returnStateMissing, never defaulted to playing; trimmed case-insensitive
  origin match -> .seeking(returnTo:); anything else ->
  .returnStateUnrecognised as passed, never mapped to the nearest state.
  Check order: absent, empty, bool spelling, then the origin rules. All ten
  check expectations reproduced with an independent reimplementation.
- No player coupling, no observation registration, no shell code. Pure
  function and values, as the card orders; PlayerControlPlane untouched.

## Files

- SeekReportReading.swift   90dc6f39b307999a3127aec979746320400f97c5ea7a3169f50b5ab652bf3b0f  (product, new)
- SEEKREPORT-tests.swift    98f3e3fc970fbedfe2698c6ec4df0a5b0c9bad0936e2ac91d814ee07a52918aa  (runner; the packet's runner file is carried verbatim with the standard @main wrapper appended)

## Tests

The packet's own counting runner (enum SEEKREPORTRunner, template shape) is
carried byte for byte with @main struct Main appended as the entry point. 10
top-level check statements (S1-S10), no loop, so the run must print
ALL_CHECKS_PASS n=10; a zero-check green exits 1 by the runner's own guard.

## Card run (NOT_RUN here: no Swift toolchain in this lab; Linux Swift 6.0.3 via the ops batch route)

```
mkdir -p .build
swiftc -emit-module -emit-library -module-name GorAVPlaybackCore \
       -o .build/libGorAVPlaybackCore.so Sources/GorAVPlaybackCore/*.swift
# with SeekReportReading.swift sha256 90dc6f39b307999a3127aec979746320400f97c5ea7a3169f50b5ab652bf3b0f inside the module glob, against the
# 146-file dependency closure at 1351be55 (snapshot d99339ca)
swiftc -parse-as-library -I .build -L .build -lGorAVPlaybackCore \
       SEEKREPORT-tests.swift -o .build/261-tests
LD_LIBRARY_PATH=.build ./.build/261-tests
```

Per the round-213 recipe the glob builds the whole module; per round 220 the
146-file closure at 1351be55 compiles on Linux. Expected: ALL_CHECKS_PASS
n=10, exit 0. The count 10 is derived from the file before any run and is not
adjusted after; it is the predicted count, kept separate from any observed
run.

## Base run (NOT_RUN here, same prerequisite)

Same runner against the 146-file dependency closure of GorAVPlaybackCore at
1351be55 exactly as captured, SeekReportReading.swift NOT added.

Predicted red: the closure has no SeekReport, SeekReturnState,
SeekReportRefusal or seekReport (SYMBOL-ABSENCE.txt, re-verified over the
closure here), so the runner does not compile; the red names cannot find
'seekReport' in scope at the S1 check. Base: does not compile,
seekReport/SeekReport/SeekReturnState absent from the 1351be55 closure
(snapshot d99339ca).

## gor call-site

NOT_RUN on macOS, as the card itself marks it; not faked. Per the card, this
card adds no observation registration and no shell call-site work.

## LEDGER row line (row PROP-seeking)

PROP-seeking: counted run used product sha256 90dc6f39b307999a3127aec979746320400f97c5ea7a3169f50b5ab652bf3b0f, run count n=10 (predicted
from the file before any run; NOT_RUN here, the ops run confirms the observed
count).

Credential scan: clean. The card's standard grep -rniE credential pattern ran
over every returned file; exit 1, no matches. This README stays outside the
scanned glob so documenting the scan does not trip it.

waiting on: 1ns-261 since 2026-12-11 09:17 UTC.
