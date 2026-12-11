# 1ns-240 (PROP-audio): the current audio track as a selection record

Card: packets/dia-20261211-0150/1ns-240/TASK.md, rank 2 of the round-179
M1 list. Base pinned to the main-bytes snapshot
snapshots/main-bytes/gorav-0c01c0c7/ (gorav main
0c01c0c7036db3feaa9ea3bb3c93eb15f7806e71).

## Base pin, verified

files/base-AudioTrackPlan.swift sha256
f8b7d8d18e3e81ffcb36245a2472f4f82bb8d765e98dc21c330339b1740bd380 —
byte-equal to the packet export and to the snapshot's FILES.tsv entry
(5035 bytes, 111 lines, git blob sha1
c2514bbcd9a73221c913c03b9e37453e2e265ce2). Matches files/BASE-SHA256.txt.

## Product change (AudioTrackPlan.swift)

Two additions, nothing else touched:

1. `public struct AudioTrackSelection: Equatable, Sendable` with
   `track: AudioTrackInfo` and `selector: AudioTrackSelector`.
2. `public static func AudioTrackPlan.current(from:selected:) ->
   Result<AudioTrackSelection, AudioTrackRefusal>`, implemented as
   `select(selected, from: tracks).map { AudioTrackSelection(track: $0,
   selector: selected) }` — selection is NOT reimplemented: every refusal
   (noAudioTracks, duplicateIndex, requestedIndexAbsent,
   requestedLanguageAbsent) comes from select itself, so the read and
   write paths cannot disagree, and a duplicated index is refused before
   any pick, as select already does.

Returned product sha256: 6f46e18fe9e26c9c399b73dccbf61ca51e97f976d3170cc7f66bf2d49ace61a3

## Tests (AUDIO-tests.swift)

The packet's fragment (7 top-level check(...) statements, no loop) wrapped
in the required RUNNER-TEMPLATE.swift shape: enum runner + @main struct,
counting check helper, ALL_CHECKS_PASS n=<count> on success, FAILURES=n
and exit 1 on failure, a zero-check run prints ALL_CHECKS_PASS n=0 and
exits 1. The 7 assertions and their comments are the fragment's lines byte
for byte at their original indentation (verified programmatically); only
the fragment header paragraph is replaced. The import is
GorAVPlaybackCore, the card's module (the template's GorAVSubtitles line
is the 237 card's module).

Returned test sha256: 32cd4cf7c1b53bc6b48f6452ca4733222ee962454f2a612cbb83beea482bc9f2
Expected count: n=7 (S1 auto reports track+selector; S2 empty inventory
refuses noAudioTracks; S3 index pick; S4 absent index refused by name;
S5 language case-insensitive; S6 absent language refused by name;
S7 duplicate index refused before the pick).

## Runs — NOT_RUN in this lab

No Swift toolchain here (`swift: command not found`; same gap as the desk,
DESK-RULES 9). Nothing below is claimed as run. Prerequisite: Linux Swift
6.0.3. Invocation per packets/dia-20261211-0040/RUN-COMMAND.md with the
module swapped to this card's module, shape A (@main, -parse-as-library):

    mkdir -p .build
    swiftc -emit-module -emit-library -module-name GorAVPlaybackCore \
           -o .build/libGorAVPlaybackCore.so Sources/GorAVPlaybackCore/**/*.swift
    swiftc -parse-as-library -I .build -L .build -lGorAVPlaybackCore \
           AUDIO-tests.swift -o .build/240-tests
    LD_LIBRARY_PATH=.build ./.build/240-tests

Module glob: Sources/GorAVPlaybackCore, 99 files, pinned per the snapshot's
FILES.tsv; the full path+sha256 list ships in this return as
module-glob.txt. The one file that differs between the runs:

- Card run: AudioTrackPlan.swift = 6f46e18fe9e26c9c399b73dccbf61ca51e97f976d3170cc7f66bf2d49ace61a3
  (this return's product). Expected: `ALL_CHECKS_PASS n=7`, exit 0.
- Base run: AudioTrackPlan.swift = f8b7d8d18e3e81ffcb36245a2472f4f82bb8d765e98dc21c330339b1740bd380
  (the packet base). Expected red, stated exactly: no
  `current(from:selected:)` and no `AudioTrackSelection` in the base, so
  the red names them (the test's first reference is the S1 line calling
  AudioTrackPlan.current).

## gor call-site diff — NOT_RUN on macOS

appdiff/GOR-CALL-SITE-DIFF.txt. The session stores the selector privately
(GorAVEmbeddedSession.swift:262, written :839/:916) and has no public
read; the app never issues an `audio`/aid property READ today (menus read
mpv's track-list selected flag, MenuActions.swift:1541-1551; the only aid
touch is a write, SpineUI.swift:1872-1878). The diff adds the read
endpoint beside the write path in GorAVEmbeddedSession.swift, over
AudioTrackPlan.current. Caveats in the file.

## LEDGER line

PROP-audio: product sha256 6f46e18fe9e26c9c399b73dccbf61ca51e97f976d3170cc7f66bf2d49ace61a3,
counted run n=7 (expected; run itself NOT_RUN here, owed per RUN-COMMAND.md).

## Scan

The standing credential-pattern grep over every returned file (product,
test, README, app diff, module-glob list, base export): exit 1, no
matches, clean. No credentials, no user data, no licensed fonts, no
private source, no private tree paths. No M2 work was done under this M1
card. The held Grain export files were not used; nothing under
GorAVMetalPresenter was read for this card beyond the snapshot listing.

waiting on: a Linux Swift 6.0.3 runner for the two invocations above
(lab has no toolchain; same gap as the desk's run-service gap, G1188).
