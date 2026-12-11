# 1ns-253 v5 (CALLER-video): runner-only return against the round 217 packet products

Ask: INBOX-1NS.md:259 (RE-CUT 2026-12-11 04:26 +03): the v5 return is the counting runner
plus SHA256SUMS against the packet products; the products are not edited. Card:
packets/dia-20261211-0435/1ns-253/TASK.md. v4 stays published as superseded evidence
(return page + G1253 pointer, archive 6def4171...).

## Why v5

v4 does not compile, and the defect is the return's own telemetry file:
MetalPresenterTelemetry.swift:169, `ambiguous use of 'line(for:)'` - the non-optional
overload and the optional overload containing the call are both applicable to a
non-optional event. Round 217's desk re-cut binds that call to a String first
(`let text: String = line(for: event)`), which reaches the non-optional overload; no
overload was added. Verified here as a diff against my returned v4 file: one call site
rewritten (plus its explaining comment), nothing else changed.

## Contents and pins

- PRESENTLOG-tests.swift sha256 f58aabc58ce0f03ed3d1f7db6089dce1e76c5f7ed9eabd8f6bebe1ed2118d094, the counting runner, byte-identical to v4: 15 assertions from fragment 3dffc3bd verbatim (V1-V15 incl. the V14/V15 stdout-capture checks), @main shape A, n=15.
- files/MetalPresenterTelemetry.swift sha256 2f375220704c714eb15284c6bd67794de9c61ac60e51f8e608066a806342777e, the packet's re-cut product, byte-identical.
- files/MetalPresenter.swift sha256 071135d1e92e96fac81091bb3afb4932b9a9d7177b97bb69a80804f764120eea, the wiring product as returned in v4, byte-identical (logSink = MetalPresenterLogLine.defaultSink).
- files/base-MetalPresenterTelemetry.swift sha256 8614772792fec5d4821eac17f72a9b03d1824c75afd75db1b4ed709437d6d644, base export unchanged.

## Runs

v5 has not been run by anyone: NOT_RUN here (no Swift toolchain; prerequisite Linux Swift
6.0.3, RUN-COMMAND.md shape A), and no inherited run exists for the v5 product. Nothing in
this return infers a passing v5 run. Expected per the card: ALL_CHECKS_PASS n=15, exit 0;
base red at PRESENTLOG-tests.swift:53 on `cannot find 'MetalPresenterLogLine'`. v4's
inherited run record (round 216, ops batch) is the failure this re-cut answers, kept as
evidence, not as v5 evidence.

The formatter/privacy posture is unchanged from v4: every log field bounded by
construction, no print( added, sink through the module default. The privacy-audit section
and the flagged pass-through tension from the v4 README stand.

## LEDGER line

CALLER-video: telemetry product sha256 2f375220704c714eb15284c6bd67794de9c61ac60e51f8e608066a806342777e,
wiring product 071135d1e92e96fac81091bb3afb4932b9a9d7177b97bb69a80804f764120eea, expected
counted run n=15 (NOT_RUN; no run claimed for v5).

## Scan

Standing credential-pattern grep over every file in this return: no matches, clean
(benign `token` word matches in vendored docs none here; the runner's dup2 capture uses a
temp file only). No TRUNCATED marker. No credentials, no user data, no private source or
tree paths. Held Grain export files not used.

waiting on: a Swift 6.0.3 run of v5 (lab has no toolchain); v4 stays as superseded evidence.
