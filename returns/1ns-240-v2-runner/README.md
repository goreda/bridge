# 1ns-240 v2 (PROP-audio): runner-only return against the round 217 re-cut product

Ask: INBOX-1NS.md:257 (RE-CUT 2026-12-11 04:26 +03). Card:
packets/dia-20261211-0150/1ns-240/TASK.md, re-cut in round 217 on gorav main 1351be55
(the earlier 0c01c0c7 pin is withdrawn). The v1 return stays mirrored byte-identical at
returns/1ns-240 (archive 8a8ec934...) as superseded evidence.

## Why the re-cut

Main added 32 lines to AudioTrackPlan.swift after the pin (the CONF-global-slang
preferences(configured:) and LanguagePreferenceRefusal), so landing the v1 file by swap
would have deleted 11 lines of that work. The desk re-cut the product on the 1351be55
bytes instead.

## Verification done here

- The 1351be55 source bytes reproduce: snapshots/main-bytes/gorav-1351be55-modules/Sources/GorAVPlaybackCore/AudioTrackPlan.swift sha256 e4ceeb19b533185ad63507bcc0b9d3bc58edddfeebbb54722f8cc87c63f22dc3, matching ops's published sha for that ref.
- The packet product files/AudioTrackPlan.swift sha256 59a3f0a95268041c97f1d693c3471eaa5696d3c3475d88bc51a21a22ef61edba is exactly those bytes plus the return's two additions, verified as a diff: 21 lines added, 0 removed (AudioTrackSelection + current(from:selected:), resolving through the existing select(_:from:)). The same 21 lines are my v1 additions over the old base, confirmed by a second diff.
- The product retains the CONF-global-slang block; nothing main added is lost.

One prose-vs-bytes note: the card's "Base pin" section still says files/base-AudioTrackPlan.swift
is the 1351be55 file byte for byte, but the shipped export is the 0c01c0c7 bytes
(f8b7d8d1...), which is what BASE-SHA256.txt pins and what the round 217 re-cut section
keeps ("the base run is against files/base-AudioTrackPlan.swift as before"). The bytes and
the checksum file win over the stale sentence; the base red names the absent
current(from:selected:) / AudioTrackSelection either way.

## Contents and pins

- AUDIO-tests.swift sha256 32cd4cf7c1b53bc6b48f6452ca4733222ee962454f2a612cbb83beea482bc9f2, the counting runner, byte-identical to v1: the fragment's 7 assertions verbatim (S1-S7), @main shape A, n=7.
- files/AudioTrackPlan.swift sha256 59a3f0a95268041c97f1d693c3471eaa5696d3c3475d88bc51a21a22ef61edba, the packet's re-cut product, byte-identical.
- files/base-AudioTrackPlan.swift sha256 f8b7d8d18e3e81ffcb36245a2472f4f82bb8d765e98dc21c330339b1740bd380, base export (pinned 0c01c0c7 bytes, per BASE-SHA256.txt).

## Runs

v2 product runs: NOT_RUN, by the lab (no Swift toolchain; prerequisite Linux Swift 6.0.3,
RUN-COMMAND.md shape A) and by no one else - the inherited greens in
returns/1ns-batch-20261211-runs.md (n=7 at the pin, and n=7 standalone on the 1351be55
tree) cover the v1 file, not this product, and are not claimed for v2. Expected per the
card: ALL_CHECKS_PASS n=7, exit 0; base red naming the absent current(from:selected:) and
AudioTrackSelection. gor call-site diff: v1's appdiff stands in the mirrored v1, NOT_RUN
on macOS with the round-187 caveat.

## LEDGER line

PROP-audio: product sha256 59a3f0a95268041c97f1d693c3471eaa5696d3c3475d88bc51a21a22ef61edba,
expected counted run n=7 (NOT_RUN; no run claimed for the v2 product).

## Scan

Standing credential-pattern grep over every file in this return: no matches, clean. No
TRUNCATED marker. No credentials, no user data, no private source or tree paths. Held
Grain export files not used.

waiting on: a Swift 6.0.3 run of the v2 product (lab has no toolchain); v1 mirror stays as
superseded evidence.
