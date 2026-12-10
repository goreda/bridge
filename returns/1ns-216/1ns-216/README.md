# 1ns-216 LAUNCH-volume (M1 gate set, 2026-12-10)

Files:
- EmbeddedVolumeState.swift (whole; base = packet export at gorav main 5cb5d9a)
- main.swift (embedded-volume-tests; V1-V8 appended, nothing existing touched)
- base-EmbeddedVolumeState.swift (byte-identical packet export, for the diff)

Product change (small, pure): LaunchVolumePercentOutcome (.exact(Double) /
.clamped(Double) / .refusedInvalid) and LaunchAudioState.launchVolumePercent
(storedDefault: Double). The stored default maps: finite and inside 0...1 ->
.exact(product); finite outside -> .clamped(bound percent), reported, never
trapped; non-finite -> .refusedInvalid. Rounding rule stated in the doc
comment and pinned by V4: the percent is the exact product default * 100,
never rounded; any integer form is display only (a small .percent accessor
carries the product, nil on refusal).

Unit check the card reserved BLOCKED_INPUT for: the mpv manual names the
--volume unit (percent). Not ambiguous, so no BLOCKED_INPUT branch exists;
nothing to name a key for. If a later read of the manual disagrees, that is
a one-line addition.

AppKit call site (archive/gor AppDelegate.swift:1281, gor repo, NOT in this
packet, not edited). Exact one-line replacement, NOT_RUN (macOS):
  --volume=\(LaunchAudioState.launchVolumePercent(storedDefault: Double(PPController.defaultVolume)).percent.map { Int($0) } ?? 100)
Reconciliation notes (what the packet supports, what is a choice):
- The Int truncation at the seam PRESERVES the evidenced existing rule: the
  card itself describes today's rule as "stored default (0...1) times 100,
  truncated to Int" and CALL-SITES.md quotes the existing line verbatim
  (Int(PPController.defaultVolume * 100)). That quote is the packet's own
  evidence; no private tree access used or needed for it.
- The function still carries the unrounded product, per the card's
  no-rounding rule; the truncation happens only where mpv consumes the
  argument, exactly as today.
- The "?? 100" branch is NEW behavior, not preserved behavior: on a
  non-finite stored default the OLD line would trap (Int(NaN)), so there is
  no existing behavior to keep. 100 = the documented launch default
  (1.0 * 100) is the proposed safe choice; the integrator should confirm it.
- PPController.defaultVolume's TYPE is not in the packet (unverified, gor
  repo). The Double(...) conversion compiles whether it is Float or Double;
  any other type makes this line unverified, NOT_RUN either way.

Tests V1-V8: 0->exact 0; 1->exact 100; 0.5->exact 50; 0.999->exact
0.999*100, and != .exact(100) (pins no rounding); 1.2->clamped 100;
-0.1->clamped 0; NaN/+inf/-inf -> refusedInvalid; accessor carries product,
nil on refusal. Every existing case unchanged.

EXECUTED here: construction; expectations re-derived (products computed in
both Swift expressions and Python; 0.999*100 = 99.89999999999999, pinned as
the product, not 100). NOT_RUN: swift build + swift run embedded-volume-tests
(no toolchain); prerequisite: Linux Swift 6.0.3; goreda or in2 runs it.
NOT_RUN (macOS): the AppKit one-liner above.

secret scan: clean (originals preserved at /tmp/secret-scan-1ns-216.txt).
No private tree paths; module/symbol names only. Not pushed.
