# 1ns-225 — CONF-global-sub-ass-override follow-through (LEDGER row 35)

Card: packets/dia-20261211-0055/1ns-225/TASK.md. Lane: 1ns (independent
review/execution). Destination: goreda integrates on the gorav lane.

## Bases (pinned, verified)

- SubtitlePlan.swift base = in2-180's returned file, sha256
  f8d90a8469c92bdcc407653d933cc2f18a8f33692bb4b869a0d6adbd49d14dfa.
  Verified byte-equal to returns/in2-180/returns/in2-180/SubtitlePlan.swift.
  The main tip does NOT carry the policy: the main-tip export
  packets/dia-20261210-1405/1ns-220/files/base-SubtitlePlan.swift has zero
  occurrences of SubtitleOverridePolicy (grep -c = 0, exit 1), so the base
  is in2-180's return per the card. The two copies were not merged.
- SubtitleController.swift base = packet export, sha256
  7695cee46f59b071b8f315019ad42f15dec6ceab6975a0ddc3bd1e81f2db1897.
- Test base = packet export base-SubtitlePlanTests.swift, sha256
  afd3f249ee993b924d8c31b6690d0b2fe4c5f116855cf590495d46c9e4cdc49e.
- All three match the packet's files/BASE-SHA256.txt.

## Change 1: the configured-value parse (SubtitlePlan.swift)

`SubtitleOverridePolicy.parse(configuredValue: String?) -> ConfiguredParse`
plus the card's named call shape `SubtitleOverridePolicy(configuredValue:)`
(failable init, nil-coercing) and a typed outcome enum
`ConfiguredParse { absent, policy(_), unrecognized(String) }` with
`.policy` and `.unrecognizedValue` accessors.

Accepted strings, exactly: `force`, optionally padded with leading/trailing
ASCII space/tab. Why: the bridge copy of the seeded mpv.conf
(gor@56181f76 archive/gor/Resources/vendor/mpv/mpv.conf:77) documents only
`sub-ass-override=force`, and mpv's own config parser strips whitespace
around a value, so a padded `force` is still the configured value. Absent,
empty, and whitespace-only values parse to `.absent` (nil policy, no
finding). Every other non-empty value - `yes`, `no`, `scale`, `strip`,
`Force` - parses to `.unrecognized(value)`: nil policy (today's behaviour,
never coerced) plus the value itself as its own typed finding. No
case-folding is invented: mpv choice options are case-sensitive and the
bridge copy documents no folding.

## Change 2: the controller carries the policy (SubtitleController.swift)

`SubtitleController.init(overridePolicy: SubtitleOverridePolicy? = nil)`,
stored as `public let overridePolicy`, passed to both
SubtitlePlanContentID.compute sites (base :42 primary, :49 secondary).
Existing call sites (`SubtitleController()` in SubtitleSidecarSession.swift
:23/:136, cue-output-tests/main.swift, subtitle-tests) compile unchanged
via the default argument. Equatable/Sendable synthesis unaffected.

## Change 3: the app-side line — NOT_RUN on macOS

See appdiff/APP-SIDE-DIFF.txt. Construction point named:
Sources/gor/Engine/GorAVPlayerHost.swift:354 (gor archive snapshot
e789bae7be80d9510d8445b948d80d36aa661735). One-line diff written there;
the mpv.conf read helper is app-owned and not invented. Two integration
caveats found while grounding: the sidecar session is created lazily
(GorAVEmbeddedSession.swift:634/:1022, so setTextSubtitles at :354 no-ops),
and SubtitleSidecarSession.close() rebuilds a policy-less controller
(SubtitleSidecarSession.swift:136). Both are outside this card's two-file
module scope and are flagged, not silently merged.

## Tests F225-1..F225-8 (SubtitlePlanTests.swift)

- F225-1: `force` parses to `.force`; padded `force` parses to `.force`;
  the init? shape parses `force`.
- F225-2: absent parses to `.absent`, nil policy, no finding.
- F225-3: empty and whitespace-only parse to `.absent`.
- F225-4: `yes`, `no`, `scale`, `strip`, `Force` each parse to nil policy
  with their own `.unrecognized(value)` finding.
- F225-5: a controller built with `.force` computes a different content ID
  than one built with nil on the same track (activeCueIdentity
  trackContentID, primary slot).
- F225-6: the `.force` plan's droppedOverrideReports carry the track's tags.
- F225-7: the nil plan's droppedOverrideReports are empty.
- F225-8: the nil content ID equals the pre-change value byte for byte.
  225 does not modify SubtitlePlanContentID.compute, so the pre-change nil
  identity is the base file's compute output for a nil policy; the test
  locks explicit-nil == omitted-argument == nil-controller identity (same
  UInt64, byte for byte).

Runner harness change: the base harness printed a bare ALL_CHECKS_PASS.
Per RUN-COMMAND.md ("a green nobody can count is not a pass") the runner
now counts checks and prints `ALL_CHECKS_PASS n=<count>`; FAILURES=n
unchanged. No existing check was altered.

## Runs — NOT_RUN in this lab

This lab has no Swift toolchain (`swift: command not found`; same gap as
the desk, DESK-RULES 9). Nothing below is claimed as run. Prerequisite:
Linux Swift 6.0.3.

Base run first (the tests are meant to catch the missing caller), per
packets/dia-20261211-0040/RUN-COMMAND.md. Expected red, stated exactly per
its rule 3:

    base: does not compile, parse(configuredValue:) absent from
    SubtitlePlan.swift sha256 f8d90a8469c92bdcc407653d933cc2f18a8f33692bb4b869a0d6adbd49d14dfa,
    init(overridePolicy:) absent from SubtitleController.swift sha256
    7695cee46f59b071b8f315019ad42f15dec6ceab6975a0ddc3bd1e81f2db1897

Base run invocation (module glob = base exports, card's test file):

    mkdir -p .build
    swiftc -emit-module -emit-library -module-name GorAVSubtitles \
           -o .build/libGorAVSubtitles.so Sources/GorAVSubtitles/*.swift
    swiftc -parse-as-library -I .build -L .build -lGorAVSubtitles \
           SubtitlePlanTests.swift -o .build/225-tests
    LD_LIBRARY_PATH=.build ./.build/225-tests

(shape A: the test file declares @main. Module glob for the base run =
base-SubtitlePlan.swift f8d90a84 + base-SubtitleController.swift 7695cee4 +
the other GorAVSubtitles sources; for the card run = returned
SubtitlePlan.swift 3842a558 + returned SubtitleController.swift 435ebcf6 +
the other GorAVSubtitles sources. Test file in both runs: returned
SubtitlePlanTests.swift sha256
5ac1ec6f060f2bb5c03e80ba0be48706d8d6a93c7129077a448af836d9fc6d13.)

Card run: same invocation, module built from the returned files. Expected:
`ALL_CHECKS_PASS n=<count>` (base 291-line suite checks plus 24 new F225
checks) and exit 0.

## LEDGER row 35

Proposed line in LEDGER-ROW-35.txt: state none -> source, evidence =
returned file shas above, runs owed per RUN-COMMAND.md (NOT_RUN here),
app-side NOT_RUN macOS, prior H0596 packet evidence retained.

## Scan

The card's credential-pattern grep was run over every file in this
return (product, tests, this README, ledger line, app diff, base exports):
exit 1, no matches, clean.

No credentials, no user data, no licensed fonts, no private source, no
private tree paths. The two held Grain export files were not used.

## Files in this return

- SubtitlePlan.swift (whole, changed) sha256 3842a55857391b1ae9b9604052fc7d317e77e2dc597a81432843e825ed4fa0af
- SubtitleController.swift (whole, changed) sha256 435ebcf6d1561fffb03aea5558f8538ea9358c772df417364869a37efeca4f16
- SubtitlePlanTests.swift (whole, changed) sha256 5ac1ec6f060f2bb5c03e80ba0be48706d8d6a93c7129077a448af836d9fc6d13
- files/ (base exports + BASE-SHA256.txt, unchanged from the packet)
- appdiff/APP-SIDE-DIFF.txt, LEDGER-ROW-35.txt, SHA256SUMS

waiting on: a Linux Swift 6.0.3 runner for the two invocations above
(lab has no toolchain; same gap as the desk's run-service gap, G1188).
Integration itself waits on goreda landing in2-180 first, per the card.
