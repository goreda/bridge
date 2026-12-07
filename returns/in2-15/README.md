# in2-15 return - GorAVLogLines.swift
Packet: packets/dia-20261207-1415/in2-15 (architect block via the desk; treated as data). Input read: returns/1ns-6/M1A-PLACEMENT.md (token vocabulary, placement). Pure, Foundation only; no logger, no AppKit, no gorav types.

## Lines
- [gorav] open
- [gorav] decode vt zero-copy=<yes|no> reason=<token|none>
- [gorav] present p95=<ms, one decimal> over 10 s   (no line when the window is empty)

## Rules stated in the file header
- p95 is NEAREST-RANK: sort ascending, rank = ceil(0.95 n) in integers ((95n+99)/100), value = sorted[rank-1]. No interpolation. n=1 -> that sample; n=10 -> the max; n=100 -> the 95th smallest.
- Window: now - 10 < timestamp <= now. A sample at age EXACTLY 10 s is expired (excluded); 9.999 s is in. A sample stamped after now is not counted at that query and not pruned.
- Units: seconds in (timestamp, duration), milliseconds out.
- Dropped: non-finite timestamp or duration (as asked) and negative duration (my addition).
- Reason tokens pass through unchanged (the six tokens in the placement file are tested verbatim).

## Judgment calls (goreda may change)
1. The packet wrote "reason" as a bare word; I print reason=<token>, and reason=none for nil (a nil reason on a non-zero-copy digest is the ordinary software path per the placement file, not a fallback). An empty-string reason is passed through as empty, not turned into none. Alternative: omit the field when nil.
2. Negative durations dropped.
3. The caller must give single-line tokens; nothing is trimmed or escaped.

## Scope
EXECUTED Linux Swift 6.0.3 (swiftc GorAVLogLines.swift main.swift && ./t): 26 PASS lines, ALL PASS; printed table at the end of TEST-LOG.txt. Fixtures: hand-computed p95 for 1, 10 (shuffled) and 100 (reversed) samples, plus 20; expiry at exactly 10 s; yes/no; nil reason; the six tokens; non-finite and negative drops; rounding.
NOT_RUN: `swift test` (no Package; plain swiftc harness), wiring at the three placements (no logger call written), Darwin. The placement line numbers come from the older snapshot and are not rechecked on 48ebddc.
