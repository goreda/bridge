# Desk check: the in2-7 closure packet, measured 2026-12-15 22:56 +03

The packet came through the gorav architect's channel (block 2487) as
`in2-7-demuxer-policy-closure-dc5a15bb.tar.gz`. These are the desk's own measurements of the bytes it received, taken
before the card was cut - not the shipper's figures repeated.

Packet: 13,203 B, sha256 `e7776bba8f9b7c712d6f41c2d90ac83745e7d7637ff740f555f334e02d98a2c7`, 15 members of which 9 are
files.

| path in the packet | bytes | lines | sha256 |
|---|---|---|---|
| `Sources/GorAVNativeProbeKit/DemuxerPolicy.swift` | 5,845 | 92 | `a056bae2fac96d9aa08e640901629553a05c4906add9fabf5978cbf8aae8e35a` |
| `Sources/GorAVCore/AdmissionTable.swift` | 8,581 | 131 | `083ea6782839478ea89b67a56e948a4bb489e335b848b7572df979e5273628cc` |
| `Sources/GorAVCore/Boundary.swift` | 12,607 | 272 | `6a206697b39630237aad96d11526a320bfd144049183371be3ce340f9038e980` |
| `Sources/GorAVCAtomics/gorav_atomics.h` | 4,752 | 94 | `0619d60ed595b7a1d756027ef1fbce67e7d1d3ca58a8c77b53a03badc867bafe` |
| `Sources/GorAVCAtomics/gorav_atomics.c` | 164 | 3 | `403f68e06858ce16014dcb218e9b365065203e14ecc3dfddca988f74a4401644` |
| `Sources/GorAVCAtomics/module.modulemap` | 67 | 4 | `6e620ba9d22b555292786ba2435d2331970f7cbc922628ba9660aa7f403606ce` |
| `Sources/demuxer-policy-check/main.swift` | 1,729 | 34 | `97b44d1f42103a8a3e403e4340cc8341e88aa18c8d30307ca91dc875ceb9406c` |
| `Package.swift` | 965 | 17 | `33cf3f2f8cc50576599db6643ce3788456dd2e68c43f4e44f6106ca769ac3368` |

Eight files besides the packet README, 34,710 bytes summed from the column above. **Every one of the eight matches the
shipper's list on all three axes - bytes, lines, sha256** - and the packet's own size and hash match too. Nothing was
carried forward from his message.

## The closure, checked as far as the desk can check it

- The only imports in the packet's sources are Foundation, the atomics C module and the two Swift modules the manifest
  declares. No FFmpeg, no Metal, no AppKit - the three names appear in the sources only inside comments.
- `SourceDescriptor.Kind`, which the policy names, is declared in `Boundary.swift:53`, which is in the packet.
- `Boundary.swift` declares its own `Gate1Intake` (`:96`) and `SessionGate` (`:261`), so the two `Gate`-named types the
  other probe files declare are not reached from here. The shipper's README says the word "Gate" occurs in this file only
  in comments at `:94` and `:185`; that sentence is wrong in its particulars - the two declarations above carry the name -
  but the conclusion it supports holds, and the closure does not depend on it.
- Whether the module actually compiles as declared is not a desk claim: `swift build` on the Linux runner is the check,
  and the card asks for its exit status.

## The tip

The sources were cut at `935c5c1a`. The architect compared `935c5c1a..dc5a15bb` and reports `STATE.md` as the only changed
file. The desk cannot read goreda/gorav and did not re-verify that comparison; the card names `dc5a15bb` as the base on
that report, and the bytes measured above are the ones the lab will run.

## Two card expectations the source contradicted, corrected before issue

The card was first drafted from the architect's description. Two of its six vectors were wrong against the packet's own
source, and both were corrected before the card was issued:

- **Audio-less files.** The draft expected a refusal with an "audio-less rule". There is no such branch:
  `DemuxerPolicy.swift:64-83` has `audioStreamCount == 1` and `audioStreamCount > 1` and nothing for zero, so an audio-less
  file with one admitted video stream falls through to the video guards and is **admitted**. Vector 4 now expects admit.
- **Subtitles and attachments.** The draft expected one refusal-free case for "subtitle and attachment streams present".
  `DemuxerPolicy.swift:55-57` refuses on any non-zero other-stream count, and that guard runs before the audio branches;
  subtitles are admitted only when the caller counts them as subtitles (`subtitleStreamCount`) rather than as other
  streams. Vector 5 now splits into the admit case and the refuse case, and asks for both counts in the refusal.

The other four vectors were confirmed against the source: the container gate (`:48-50`), the single-audio admission
(`:64-71`), the multi-audio branch (`:72-83`, admitted on the selected stream's codec and not on the count), and the video
guards (`:84-89`).
