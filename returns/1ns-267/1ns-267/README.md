# 1ns-267 PROP-estimated-vf-fps + PROP-decoder-frame-drop-count: two rows, one seam, and the count's zero is a value

Product work from bridge round 285, packets/dia-20261211-1421/1ns-267. Row
milestone M1. Chained card: the base is the 1ns-266 return,
ContainerFpsReading.swift sha256
673bb78668c00a94a597156abcf6c1a4e579a9833c13d01a5ebae5611258889e, which is
not in gorav 1351be55 (1ns-266 has not landed). That base file is verified
byte-identical three ways: the packet copy, the lab's own 266 staging, and
the desk's mirror at returns/1ns-266/. The packet's SYMBOL-ABSENCE.txt
zero-hit grep (estimatedVfFpsReading, decoderFrameDropCountReading,
FrameDropCountReading, FrameDropCountRefusal over 119 files) re-verified
here over the 146-file closure at 1351be55, snapshot d99339ca: 0 hits.
Surface cases re-verified in the closure: estimatedVfFps at :38,
frameDropCount at :39, decoderFrameDropCount at :40; the architect table's
lines (:37, :38) are short and the drift is the desk's recorded correction.
No held Photon/Grain file was read or used; PumpStats is not read, as the
card orders.

## The ContainerFpsReading.swift change (verified, not asserted)

Base export carried as base-ContainerFpsReading.swift, sha256 673bb786 (the
266 return). The returned ContainerFpsReading.swift (sha256 6fa15f10969f3d26b29ba3bd0afe1b037efdb9431deae669cfd4c1fe937f100c) differs
from that base by additions only: diff prints zero removed lines. The one
carded refactor - containerFpsReading's body moves into a private readRate
helper that both rate readers call - is insertion-only around the existing
body; the existing body itself is byte for byte. Additions: the readRate
wrapper, estimatedVfFpsReading, FrameDropCountReading,
FrameDropCountRefusal, decoderFrameDropCountReading. No second rate type:
estimatedVfFpsReading returns the same
Result<ContainerFpsReading, ContainerFpsRefusal>, so the two rate
properties cannot drift (and S15 asserts it).

## What the extension adds

- estimatedVfFpsReading(_:): exactly the same rules and the same order as
  containerFpsReading, one shared path (private readRate).
- FrameDropCountReading: exactly two cases, .unavailable and .count(Int64).
- FrameDropCountRefusal: exactly four cases, .empty,
  .notAnInteger(reported:), .negative(reported:), .wrongShape(ObservationValue);
  CustomStringConvertible, description names the field
  (decoder-frame-drop-count) and the value.
- decoderFrameDropCountReading(_:): .none -> .success(.unavailable); .int
  reads directly, n >= 0 -> .count(n), n < 0 -> .negative(String(n));
  a string trimmed first, empty -> .empty, parses as an integer and >= 0 ->
  .count, parses and < 0 -> .negative carrying the string as passed, does
  not parse -> .notAnInteger as passed; .double, .bool, .stringDict ->
  .wrongShape, a 2.0 never truncated into a count of 2.
- The rule the card pins: a rate of zero is refused (it describes no
  frames), a count of zero is a value (a healthy decoder reports it), so
  .int(0) is .success(.count(0)) and .double(0) stays .nonPositive on the
  rate side.
- All fifteen check expectations reproduced with an independent
  reimplementation, including S9 (zero count is a count), S14 (a double is
  the wrong shape for a count) and S15 (the anti-drift assertion holds by
  construction: both rate readers are the same function).
- No player coupling, no observation registration, no shell code; carrying
  either source (demuxer rate, decoder counter) is out of scope and is not
  claimed.

## Files

- ContainerFpsReading.swift       6fa15f10969f3d26b29ba3bd0afe1b037efdb9431deae669cfd4c1fe937f100c  (extended 266 return)
- RATE-tests.swift                3500b408c1f3d27d18341d2491f89d152f86fa540a2de1f4ef7e76356748048f  (runner, the packet's own file carried fully verbatim, @main included)
- base-ContainerFpsReading.swift  673bb78668c00a94a597156abcf6c1a4e579a9833c13d01a5ebae5611258889e  (base export, the 1ns-266 return)

## Tests

The packet's own counting runner (enum RATERunner, template shape, @main
struct Main already included in the packet) is carried byte for byte. 15
top-level check statements (S1-S15), no loop, so the run must print
ALL_CHECKS_PASS n=15; a zero-check green exits 1 by the runner's own guard.

## Card run (NOT_RUN here: no Swift toolchain in this lab; Linux Swift 6.0.3 via the ops batch route)

```
mkdir -p .build
swiftc -emit-module -emit-library -module-name GorAVPlaybackCore \
       -o .build/libGorAVPlaybackCore.so Sources/GorAVPlaybackCore/*.swift
# with the extended ContainerFpsReading.swift sha256 6fa15f10969f3d26b29ba3bd0afe1b037efdb9431deae669cfd4c1fe937f100c inside the module
# glob, against the 146-file dependency closure at 1351be55 (snapshot
# d99339ca) plus this card's base (the 266 return)
swiftc -parse-as-library -I .build -L .build -lGorAVPlaybackCore \
       RATE-tests.swift -o .build/267-tests
LD_LIBRARY_PATH=.build ./.build/267-tests
```

Expected: ALL_CHECKS_PASS n=15, exit 0. The count 15 is derived from the
file before any run and is not adjusted after; it is the predicted count,
kept separate from any observed run.

## Base run (NOT_RUN here, same prerequisite)

Same runner against the module glob with the 1ns-266 file as returned (sha
673bb786) and this card's extension absent - the base for the new symbols
only.

Predicted base red, per rule 39: estimatedVfFpsReading and
decoderFrameDropCountReading cannot be found on the checks that call them
(S1-S8 rate side, S8-S14 count side as applicable), FrameDropCountReading
and FrameDropCountRefusal named where the tests construct them directly
(S8-S14), and no name that already exists at that base: ContainerFpsReading
and ContainerFpsRefusal must not appear in any red line, because 1ns-266
already provides them. If they do, the base was built wrong, not the card.

## gor call-site and registration

gor call-site NOT_RUN on macOS, as the card marks it; not faked. Carrying
either source is out of scope per the card and is not claimed.

## LEDGER row line (rows PROP-estimated-vf-fps, PROP-decoder-frame-drop-count)

PROP-estimated-vf-fps + PROP-decoder-frame-drop-count: counted run used
product sha256 6fa15f10969f3d26b29ba3bd0afe1b037efdb9431deae669cfd4c1fe937f100c, run count n=15 (predicted from the file before any run;
NOT_RUN here, the ops run confirms the observed count).

Credential scan: clean. The card's standard grep -rniE credential pattern ran
over every returned file; exit 1, no matches. This README stays outside the
scanned glob so documenting the scan does not trip it.

waiting on: 1ns-267 since 2026-12-11 11:26 UTC.
