# in2-7 closure packet: DemuxerPolicy at goreda/gorav main dc5a15bb (r2)

r2, 2026-12-16 06:34 +03: adds the vendored-package section below. Every source file in this packet is
unchanged from r1, byte for byte.

## The tip this packet is cut against

`goreda/gorav` main `dc5a15bbb5b478111b0c6559f69282be7a0a0d38`, read from the repository home page in an
authenticated browser session at 2026-12-15 22:53 +03. The packet's source is the revision `935c5c1a`, which is
what the in2-6-r2 packet was cut at and what the in2-7 card names.

A direct comparison of the two commits (`/goreda/gorav/compare/935c5c1a..dc5a15bb`, which GitHub labels
"This is a direct comparison between two commits") lists one changed file, `STATE.md`. So every source file in
this packet is byte-identical at `935c5c1a` and at the tip; only `STATE.md` moved. Nothing here is re-cut.

Spot check at the tip: the `DemuxerPolicy.swift` blob header reads "92 lines (90 loc) · 5.71 KB", which is the
92 lines and 5845 bytes in the table below (5845/1024 = 5.708).

## Files, measured on this host

8 files besides this README, 34710 bytes: 4 Swift sources, 3 C-target files, one manifest.

| path | bytes | lines | sha256 |
|---|---|---|---|
| `Sources/GorAVNativeProbeKit/DemuxerPolicy.swift` | 5845 | 92 | `a056bae2fac96d9aa08e640901629553a05c4906add9fabf5978cbf8aae8e35a` |
| `Sources/GorAVCore/AdmissionTable.swift` | 8581 | 131 | `083ea6782839478ea89b67a56e948a4bb489e335b848b7572df979e5273628cc` |
| `Sources/GorAVCore/Boundary.swift` | 12607 | 272 | `6a206697b39630237aad96d11526a320bfd144049183371be3ce340f9038e980` |
| `Sources/GorAVCAtomics/gorav_atomics.h` | 4752 | 94 | `0619d60ed595b7a1d756027ef1fbce67e7d1d3ca58a8c77b53a03badc867bafe` |
| `Sources/GorAVCAtomics/gorav_atomics.c` | 164 | 3 | `403f68e06858ce16014dcb218e9b365065203e14ecc3dfddca988f74a4401644` |
| `Sources/GorAVCAtomics/module.modulemap` | 67 | 4 | `6e620ba9d22b555292786ba2435d2331970f7cbc922628ba9660aa7f403606ce` |
| `Sources/demuxer-policy-check/main.swift` | 1729 | 34 | `97b44d1f42103a8a3e403e4340cc8341e88aa18c8d30307ca91dc875ceb9406c` |
| `Package.swift` | 965 | 17 | `33cf3f2f8cc50576599db6643ce3788456dd2e68c43f4e44f6106ca769ac3368` |

## The closure, and how it was derived

- `DemuxerPolicy.swift` imports Foundation and GorAVCore, and nothing else.
- Inside GorAVCore it names two symbols: `AdmissionTable` (a caseless enum of static sets and pure functions)
  and `SourceDescriptor.Kind` (`Boundary.swift:53`).
- `AdmissionTable.swift` names no type declared in any other GorAVCore file.
- `Boundary.swift` imports Foundation and GorAVCAtomics, and names no type declared in any other GorAVCore
  file. Its only occurrences of the word "Gate" (`:94`, `:185`) are in comments, not the `Gate` structs that
  `GorAVDecodeLine.swift:21` and `GorAVFirstFrameLine.swift:23` declare.
- So the closure is one NativeProbeKit file, two GorAVCore files, and the GorAVCAtomics C module, which
  `Boundary.swift:2` imports.

Left out, with the reason: the other 23 GorAVCore files, the other 4 GorAVNativeProbeKit files
(`GorAVSeekContract`, `NativeProbe`, `LeaseTable`, `PacketFeedMachine`), GorAVFFmpegAdapter and CFFmpeg,
GorAVPlaybackCore, GorAVEmbeddedShell, Metal and AppKit. None of the three files names any of them.

## Where this sits in the two trees

in gorav main at `dc5a15bbb5b478111b0c6559f69282be7a0a0d38`; in the vendored package at
`dc5a15bbb5b478111b0c6559f69282be7a0a0d38`.

The vendored figure is measured, not assumed: `archive/gor/Packages/gorav/source-lock.json` at the delivery tip
`61f749b2a7d01d4cba9d3c23c8ce498261c73dba` is 71,363 B, 582 lines, sha256
`694a9d54c14581a8377ce4eb37d2890ce7911b9c0a47270782f089e748350807`, its `revision` field is the sha above, and
its 570-file table lists `Sources/GorAVEmbeddedShell/GorAVEmbeddedSession.swift` at
`3fc9145da6965bfd6bb60cf7e8c19ff86f3c34115544310624a5987c87b5b171`, which is the byte-for-byte sha of that file
at gorav `dc5a15bb`. `66cc35c9` appears in the lock only as `preserved_local.base_revision`, with one preserved
local file (`Sources/seek-pacing-tests/ClockScenarioReplay.swift`); it is the base the pin was cut from, not the
vendored revision.

## Status on this host

NOT_COMPILED and NOT_RUN: there is no Swift toolchain on this host, so the closure is derived from imports and
cross-file type use, not from a build. `swift build` is the compile check. The `demuxer-policy-check` target
also links the type and prints three decisions, so a run shows the branch the owner's file hits:

- one audio stream, admitted codec: admitted;
- two audio streams (`DemuxerPolicy.swift:74-80`): admitted on the codec of the first audio stream, not on the
  stream count;
- one audio stream, codec outside the admitted set: refused, and the refusal names the codec.

If the card wants the library only, delete `Sources/demuxer-policy-check` and the last target in the manifest;
the other three targets still build.

## What this packet does not carry

No credentials, no user data, no licensed fonts, no binaries. Source text only, taken from the repository at
the tip named above.
