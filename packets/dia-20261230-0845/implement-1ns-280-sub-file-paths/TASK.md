# implement-1ns-280 - B11 `CONF-global-sub-file-paths`: bind the list that already sits in the config into the code

Block dia-20261230-0845, cut by the croupier on 2026-12-30 at 08:45 +03; card `1ns-280`, re-cut of `1ns-237`.
Module: GorAVSubtitles. Size M1. integrator: goreda
target file: Sources/GorAVSubtitles/SubtitleAutoLoad.swift
target tree: gorav, station: GorAVSubtitles
new file: none - this card changes an existing file. toolchain: named by the lab in its own return; a run that does not name it is not a green run. runnable: yes - 234 declared paths resolved 234, missing 0, in b11-base-053d69cd.tar.gz (1,756,847 B, 599 files)
Source: `archive/gor/Packages/gorav/Sources/GorAVSubtitles/SubtitleAutoLoad.swift` in the gor delivery
tree, at delivery tip `053d69cda9` as the croupier measured it at 08:39 on 2026-12-30.

**The one sentence this card exists for.** The work is not "add a list of subtitle directories". The list
already exists in the product's configuration and the code never reads it: the work is to bind the list that
sits in the config into the discovery path, in the order the config gives it.

## Base, as measured by the croupier (not re-derived by the desk)

- Export: `archive/gor/Packages/gorav/Sources/GorAVSubtitles` at delivery tip `053d69cda9`, **18 files**.
  `SubtitleSidecarPlan.swift` is present, **10,933 B** - the desk's precondition (a sidecar-plan file in the
  export) is met at this base.
- Pin: `SubtitleAutoLoad.swift` **8,300 B, 171 lines**, sha256
  `916511c7a6386df47030b9840481986bd523365294ac0c37bdc20c99d410c924`, git blob
  `bff1b970b94f0ea66ea2448e8f656ef0a7ce5fde`.

## Why this is a re-cut, and what the earlier card left behind

`1ns-237` was cut for this same row on 2026-12-11 at 01:47:11 +03 (packet
`32f7f68c898b16615174b0d0b4481f36f79b9c37`) against gorav main `0c01c0c7`, where the same file was
**4,162 B / 78 lines**, sha256 `5a99db1d1d1ca5aeb75641f184c1389874b4b0d2ac558744ca63b1849de303e8`. It
returned the same day at 03:59 (G1243) with a product of `02fbb3bd...`, and **both runs are NOT_RUN**: the
lab holds no Swift toolchain and the ops batch route was pending G1188. So nothing was ever measured, and
that product is a change against a 78-line file that is now 171 lines.

**Where 1ns-237's bytes sit - the question the desk carries with the card.** They do not sit in this
repository. `returns/1ns-237/1ns-237/` holds two files, `README.md` and `SHA256SUMS`, and the five files
`SHA256SUMS` names are absent from the tree:

| file | sha256 |
| --- | --- |
| `B11-tests.swift` | `9398d5af4450d5a5965c783569954ea9304529bc84fc120d6322d22aeec66a1e` |
| `README.md` | `9b6b0684faa8eea0305d030399a7d463e599cc3c963f81470a44ba331bce07a4` |
| `SubtitleAutoLoad.swift` | `02fbb3bdb0e6010dbf72670649cfa6b21caaad14a9e1d05157a4b4e0e2074b22` |
| `base-SubtitleAutoLoad.swift` | `5a99db1d1d1ca5aeb75641f184c1389874b4b0d2ac558744ca63b1849de303e8` |
| `gor-callsite-237.diff.txt` | `39f722f8a2d804c6687524b99e08c9a7b8f32fe67fc3991b9fcf320ac87d4097` |

The bytes themselves are the return page's asset payload: `returns-1ns-237.tgz`, 6,792 B, sha256
`40cc734204630ad875d5869b72bd7b4f465b2f9a9aa22979d17eb727b738b920`, and that archive is not in the
repository either. A reader of this card can verify the return's identity from the manifest and cannot
reproduce its bytes from the tree.

**This card's own base bytes are also not in this packet**, for the same reason the packet is public and
product source is not: they reach the lab on the private channel, and `files/measured-at.txt` carries the
digest and the counts so the lab can check what it was handed against what this card names.

## What is at the base

- `SubtitleAutoLoad.discover(forVideoPath:)` is the single entry point, line 96.
- It lists only the video's own directory: line 98 `deletingLastPathComponent`, line 103 `contentsOfDirectory`.
- There is **no** parameter that takes a configured directory list.
- Every caller passes one argument: `SubtitleSidecarSession.swift:144`, and `autoload-tests/main.swift`
  lines 30, 38, 46, 52 and the rest.

## What is not at the base, and is the whole point

- `sub-file-paths` **is configured**: `archive/gor/Resources/vendor/mpv/mpv.conf:76`, 12 entries, in this order:
  `sub;Sub;subs;Subs;subtitles;Subtitles;srt;Srt;SRT;ass;Ass;ASS`.
- No file in `Sources/` names any of them: the croupier's `git grep` over `Sources` is empty.

## What to build

1. Discovery reads the configured list from the configuration the product already ships (`sub-file-paths`
   in `archive/gor/Resources/vendor/mpv/mpv.conf`), in the order it appears there. No second default list written in
   code: a list in the source and a list in the config is the same fact kept twice, and it will disagree.
2. Each entry is a subdirectory name resolved relative to the video's own directory. The video's own
   directory keeps its current place ahead of the configured entries, so nothing that resolves today stops
   resolving.
3. An absent or unreadable configuration file yields the current behaviour, not an error: discovery returns
   what it returns today.
4. The existing single-argument entry points keep working unchanged for every caller named above.
5. A check that proves the **order**, not only membership: a video whose subtitle exists in two configured
   entries resolves to the earlier one.

## Acceptance, and how the lab states it

result line: `ALL_CHECKS_PASS n=<the count the lab derived from its own base>` - the lab derives the expected count
from its own base before it runs anything, and the desk puts no number in this card. A run that depends on the
conditions it ran under, and does not say so, is not a green run: name the toolchain, the target and the
base commit with every result.

## Boundaries, named

- No compile, no build and no `swift` invocation from the desk: the owner stopped that authority on
  2026-12-24 ("SADECE TEMİZLİĞİNİ YAPACAKSIN"). Everything above about the base is read, not run.
- The gor call site for this row is macOS-only and is not measured here.
- This card is not part of the frozen 08:00 queue of nine items; it is a backlog row carried by the desk.
