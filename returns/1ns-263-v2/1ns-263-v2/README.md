# 1ns-263 v2 PROP-current-window-scale: the paired result carries the scale as a reading, so absence is representable

Product work from bridge round 274, packets/dia-20261211-1330/1ns-263-v2,
answering REQUEST G1269. Row milestone M1. Base pin gorav 1351be55. This
supersedes the v1 packet at packets/dia-20261211-1314/1ns-263 and the v1
staged return; v1 is kept internal as superseded evidence and was never
published. The product file is NEW at 1351be55 (no base export; the packet's
SYMBOL-ABSENCE.txt zero-hit greps re-verified here over the 146-file closure,
snapshot d99339ca). The packet's files/WindowModePlan.swift (sha256
34ae95ec28c8e6d830ffc99d0e105bb57706fa4d77f8b85d1a5ab0b9c79006d0) is
byte-identical to both the packet copy and the closure's own at 1351be55;
reference only, not edited. No second frame type added. No held Photon/Grain
file was read or used.

## The v2 change, per the desk's ruling on G1269

v1's paired success carried a non-optional Double, so the pair could not
represent the same absence the standalone reading carries, and the lab's
staged draft substituted 1.0, which reports an unmeasured scale as a
measured one. The desk's ruling: the pair's scale is a WindowScaleReading,
not a Double; an absent scale is .success(ScaledWindowFrame(scale:
.unavailable, frame: frame)), the frame unchanged, the absence represented,
never 1.0. A success with no pair was refused as a shape (it drops the frame
in exactly the result that exists to carry it), and a refusal for absence
was refused as a shape (absence is a fact about the property, not a failure
of the caller).

## What the product adds (new file WindowScaleReading.swift)

- WindowScaleReading: exactly two cases, .unavailable and .scale(Double).
- WindowScaleRefusal: exactly four cases (.empty, .notANumber(reported:),
  .notFinite(reported:), .nonPositive(reported:)), CustomStringConvertible
  naming the field and the value.
- windowScale(reported:): nil -> .success(.unavailable); trim; empty ->
  .empty; unparseable -> .notANumber as passed; non-finite -> .notFinite;
  zero or below -> .nonPositive; else .success(.scale(x)). Check order:
  empty, parse, finite, positive (Double("nan") parses).
- ScaledWindowFrame: exactly two members, scale: WindowScaleReading and
  frame: WindowFrame, public memberwise init.
- scaledWindowFrame(scale:frame:): the scale read exactly as above; nil ->
  .success(ScaledWindowFrame(scale: .unavailable, frame: frame)); a valid
  scale -> .success(ScaledWindowFrame(scale: .scale(x), frame: frame)); a
  refused scale returns the refusal and no pair, the frame never silently
  replaced.
- All eleven check expectations reproduced with an independent
  reimplementation, including the new pinned S11: scaledWindowFrame(scale:
  nil, frame: frame) == .success(ScaledWindowFrame(scale: .unavailable,
  frame: frame)).
- No AppKit, no player coupling, no observation registration, no shell
  code, as the card orders.

## Files

- WindowScaleReading.swift   8584b31ccea1bd2e9fca35b58c3723534dca51cdc57f7b14cc829f818589adfb  (product, new)
- WINSCALE-tests.swift       cc10eba3e8e214cad6c94e6fa0224f094b7c26886ac729f0b3d69c5fa203107f  (runner; the v2 packet's runner file is carried verbatim with the standard @main wrapper appended)

## Tests

The v2 packet's own counting runner (enum WINSCALERunner, template shape) is
carried byte for byte with @main struct Main appended as the entry point. 11
top-level check statements (S1-S11, S9 adjusted to the new pair shape, S11
new), no loop, so the run must print ALL_CHECKS_PASS n=11; a zero-check
green exits 1 by the runner's own guard. v1's n=10 prediction is superseded
with the card.

## Card run (NOT_RUN here: no Swift toolchain in this lab; Linux Swift 6.0.3 via the ops batch route)

```
mkdir -p .build
swiftc -emit-module -emit-library -module-name GorAVPlaybackCore \
       -o .build/libGorAVPlaybackCore.so Sources/GorAVPlaybackCore/*.swift
# with WindowScaleReading.swift sha256 8584b31ccea1bd2e9fca35b58c3723534dca51cdc57f7b14cc829f818589adfb inside the module glob, against
# the 146-file dependency closure at 1351be55 (snapshot d99339ca)
swiftc -parse-as-library -I .build -L .build -lGorAVPlaybackCore \
       WINSCALE-tests.swift -o .build/263v2-tests
LD_LIBRARY_PATH=.build ./.build/263v2-tests
```

Expected: ALL_CHECKS_PASS n=11, exit 0. The count 11 is derived from the v2
file before any run and is not adjusted after; it is the predicted count,
kept separate from any observed run.

## Base run (NOT_RUN here, same prerequisite)

Same runner against the 146-file dependency closure at 1351be55 exactly as
captured, WindowScaleReading.swift NOT added. Predicted red, naming the
called symbols only (the shape confirmed on 1ns-262): the runner does not
compile; the red names cannot find 'windowScale' in scope at the S1 check
and cannot find 'scaledWindowFrame' in scope at the S9 check. Base: does not
compile, windowScale/scaledWindowFrame absent from the 1351be55 closure
(snapshot d99339ca).

## gor call-site

NOT_RUN on macOS, as the card itself marks it; not faked. Per the card, this
card adds no observation registration and no shell call-site work.

## LEDGER row line (row PROP-current-window-scale)

PROP-current-window-scale: counted run used product sha256 8584b31ccea1bd2e9fca35b58c3723534dca51cdc57f7b14cc829f818589adfb, run count
n=11 (v2; predicted from the file before any run; NOT_RUN here, the ops run
confirms the observed count).

Credential scan: clean. The card's standard grep -rniE credential pattern ran
over every returned file; exit 1, no matches. This README stays outside the
scanned glob so documenting the scan does not trip it.

waiting on: 1ns-263 v2 since 2026-12-11 10:36 UTC.
