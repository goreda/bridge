# 1ns-253 v4 (CALLER-video): the `[gorav] present` line, one per event, through GorAVLogSink, printing by default

Card: packets/dia-20261211-0435/1ns-253/TASK.md as re-cut to v4 (round
196, verified at bridge 2a469bfc). v4 supersedes v3 in one line of
behaviour: logSink defaults to the printing GorAVCore default sink instead
of nil, because ops found gor never injects a sink (block
dia-20261211-0215-add A). This return replaces the staged v3 return;
v3 stays out of delivery. M1 row family; the line is the caller card for
the video rows, not a LEDGER row itself.

## Base pins, verified

- files/base-MetalPresenterTelemetry.swift sha256 8614772792fec5d4821eac17f72a9b03d1824c75afd75db1b4ed709437d6d644 (matches files/BASE-SHA256.txt and the snapshot FILES.tsv)
- Wiring base MetalPresenter.swift sha256 a2adba08d6a6be7604cda329e3f9853c7403158e712386a7ccfceb64902b9edc (snapshot main-bytes 0c01c0c7, FILES.tsv)
- files/PRESENTLOG-tests.swift (v4 fragment) sha256 3dffc3bdb171ee1b01299e0606c34dff706542c657cf928cf5e261f47d95a0f3

## The default sink, quoted as the tree declares it

This tree compiles against returns/in2-141/new-files/Sources/GorAVCore/
GorAVLogSink.swift (sha256 02b300edb5eb70b25311bf1a37f00af861c4fc07976cf239766b2809cfcefd2e).
Its declaration, line 12, quoted exactly:

    public let gorAVDefaultLogSink: GorAVLogSink = { line in print(line) }

That is the top-level-constant spelling, so MetalPresenterLogLine
.defaultSink is `gorAVDefaultLogSink`. The static-member spelling the card
mentions was checked and not found in this archive (grep under
returns/in2-168/ returns no defaultSink/GorAVLogSink token). Reach without
a dependency change is verified: `grep -rl 'import GorAVCore'
Sources/GorAVMetalPresenter/ | wc -l` prints 4 in the snapshot, and
MetalPresenter.swift itself is one of the four. Rule-28 desk-side check
reproduced: the snapshots tree has 0 sink tokens under archive/gor/
Sources/gor and no Gorav.swift at all; ops's delivered-tree numbers are
inherited as stated in the card, not re-verified against 50095c2c26.

## Product changes

MetalPresenterTelemetry.swift (returned sha256
d38a879f09f388b46e0dde5e394e14f917f95256497d0b222dd3c54fc7b8746a):
MetalPresenterLogEvent (four cases, Equatable, Sendable) and
MetalPresenterLogLine with prefix `[gorav] present`. line(for:) keeps two
overloads - non-optional event to exact String, optional event to String?
with nil for nil - because the pinned fragment both calls String methods
on non-optional results (V5, V6, V13) and passes nil (V12).
emit(_:to:) sends exactly line(for:) through the sink, silent when nil,
and `public static let defaultSink: GorAVLogSink = gorAVDefaultLogSink`.
No timestamp, no counters, no frame content.

MetalPresenter.swift (returned sha256
071135d1e92e96fac81091bb3afb4932b9a9d7177b97bb69a80804f764120eea; diff
only, NOT_RUN on macOS - the file imports Metal/AppKit):
`@MainActor public var logSink: GorAVLogSink = MetalPresenterLogLine.defaultSink`.
The property's default is the module's defaultSink, which is GorAVCore's
printing default sink, so the channel prints without anyone's help; a
host that wants quiet or a test that wants to capture assigns a different
closure. The four event sites are unchanged from v3 (event-sites.diff):
1. open: both inits (embedIn base :471, screenCheck base :554), after
   beginSession(); session = the issued sessionGeneration, gen =
   trackRevision (0 at creation). The sessionID UUID stays out of the
   line as identifying. With v4's printing default this open line now
   actually reaches stdout at creation, which is after startDirectCapture
   on the shell's own ordering, so it is captured; if a host ever
   constructs the presenter before that dup2, the line is lost rather
   than buffered, the same behaviour as gor's own print sites.
2. load: the .submitted branch of renderAndPresent in BOTH show paths -
   show(_:) base :1049 and show(_:admission:) base :1154 - once per
   session behind didLogFirstPresent, with the landed drawable size.
3. refuse: the typed refusals (noCommitAuthority, staleTicket in
   show(_:admission:); uploadRejected at both upload rejections in
   show(_:)).
4. error: the .noDrawable presentation failure in both show paths.
Statement: no frame path emits a line, and no print was added (grep: no
`print(`). The heartbeat at MetalPresenter.swift:1447 stays uncalled.

## Tests (PRESENTLOG-tests.swift, returned sha256
f58aabc58ce0f03ed3d1f7db6089dce1e76c5f7ed9eabd8f6bebe1ed2118d094)

The 15-assertion v4 fragment in the required RUNNER-TEMPLATE shape (enum
runner + @main Main, counting check, zero-check prints ALL_CHECKS_PASS n=0
and exits 1). Assertions byte for byte at original indentation (verified
programmatically), including the dup2 captureStdout helper, the
14400-tick fixture and the V14/V15 channel halves. Fragment imports kept
verbatim; product import GorAVMetalPresenter added. Expected:
ALL_CHECKS_PASS n=15, exit 0. V14/V15 are capture checks that have NOT
been executed here; nothing in this return is run.

## Runs - NOT_RUN in this lab

No Swift toolchain here; nothing below is claimed as run. Prerequisite
Linux Swift 6.0.3, invocation per RUN-COMMAND.md shape A:

    mkdir -p .build
    swiftc -emit-module -emit-library -module-name GorAVCore \
           -o .build/libGorAVCore.so GorAVLogSink.swift GorAVLogLines.swift
    swiftc -emit-module -emit-library -module-name GorAVPlaybackCore \
           -o .build/libGorAVPlaybackCore.so CaptureStats.swift
    swiftc -emit-module -emit-library -module-name GorAVMetalPresenter -I .build \
           -o .build/libGorAVMetalPresenter.so MetalPresenterTelemetry.swift
    swiftc -parse-as-library -I .build -L .build -lGorAVCore -lGorAVPlaybackCore \
           -lGorAVMetalPresenter PRESENTLOG-tests.swift -o .build/253v4-tests
    LD_LIBRARY_PATH=.build ./.build/253v4-tests

Module globs file by file with sha256: module-glob.txt (GorAVCore 2 files;
GorAVPlaybackCore = CaptureStats.swift alone, sha256
5c3137980915d12e301e46b6897ea21a965e015187a282582354e53e65364ecc;
GorAVMetalPresenter = the telemetry file alone; reasons as in v3 - the
rest of both modules is macOS-coupled).
- Card run: telemetry d38a879f (this return). Expected ALL_CHECKS_PASS
  n=15, exit 0.
- Base run: telemetry 86147727 (packet export). Expected red, stated
  exactly: base does not compile; MetalPresenterLogEvent,
  MetalPresenterLogLine and defaultSink are all absent from
  base-MetalPresenterTelemetry.swift sha256
  8614772792fec5d4821eac17f72a9b03d1824c75afd75db1b4ed709437d6d644.
Acceptance note carried from the card: the bundle-side check also requires
the owner's gor_direct.log to show no TRUNCATED marker; nothing about that
is claimed here.

## LEDGER line

CALLER-video v4: product sha256 MetalPresenterTelemetry.swift
d38a879f09f388b46e0dde5e394e14f917f95256497d0b222dd3c54fc7b8746a +
MetalPresenter.swift 071135d1e92e96fac81091bb3afb4932b9a9d7177b97bb69a80804f764120eea,
counted run n=15 (expected; run itself NOT_RUN here, owed per
RUN-COMMAND.md). The two present sites: show(_:) :1049 and
show(_:admission:) :1154, both .submitted branches. The gor stdout
question is not this card's: no sink change, no writer added, no REVISE.

## Scan

The standing credential-pattern grep over every returned file: exit 0.
Matches are the word "token" in doc comments of the vendored
returns/in2-141 GorAVLogLines.swift and in this README's own prose; no
credentials, no secrets, no keys anywhere.
Lines carry only the approved fields: session/generation numbers,
drawable size, refusal and error case names. No window title, no session
UUID, no frame content. Grain hold untouched; no M2 work.

waiting on: a Linux Swift 6.0.3 runner for the two invocations above
(lab has no toolchain; G1188). Delivery staged via agent_message
attachment; desk delivery not assumed.
