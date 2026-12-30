# review-port-back-engine-vs-delivery

A review card. It lands nothing and it changes nothing; its return is a verdict with per-file
evidence. Cut by the desk on 2026-12-30 16:08 +03 from its own clone.

## The one sentence the card exists for

In these three files, is the gap between the engine and the delivery closed; and in the four
patches on top of them, which behaviour is now the same?

## Base, and the two commits a reader will confuse

- review base: `goreda/gorav` `d5722e46adb98137e8de7abaf3d36e73ceb3a43f` - the origin tip at the
  cut, read with `git ls-remote origin refs/heads/main` and then fetched, and every row below was
  read out of the object database at that commit or at the one named beside it.
- the four patches: one commit, `53034522e7faed58d02d179fd854db61024382a5` ("commentary-aware
  default audio track: the provider member, the decision, and the wiring"), touching 11 files.
- port-back exit state: `5c735686b6fbec50e92e80c68c28df5e6c6efc37`. The three rows in the second
  table are quoted at that commit, because that is what the port-back left behind.
- the port-back diff itself was computed against `5661db20`, which is the pre-port base and is
  not the review base.

The slice commit and the base are not the same commit. Measured at the cut with
`git diff --name-status 53034522 d5722e46`: **1 file**, the file pinned in the last row of `files/pins.tsv`
(blob `4a76a67180` -> `f66710434c`, its self-import line removed). **None of the 11 files this card
reviews changed in that step**, so the slice measured at `53034522` is valid at `d5722e46` and no
re-cut is needed. The base is `d5722e46`; the slice is `53034522`; that is deliberate and it is
not a stale slice.

## Two rows, not one

The return answers two separate questions on two separate lines, because they are different kinds
of fact:

- **row 1, the gap.** Is the engine-vs-delivery difference closed in the three files, and if it is
  closed, which behaviour is now the same. A closed gap is the absence of a difference.
- **row 2, the new behaviour.** In the four patches, which behaviour is now the same, and where is
  it exercised. New behaviour is a presence, not the absence of a difference, and a return that
  merges the two rows says neither.

## The three files, at the port-back exit state the port-back exit commit `5c735686` (quoted, not re-measured here)
The path of each file is not written in this card. Each is pinned in `files/pins.tsv`, one row per file, with the commit, the git blob, the size and the line count; a reader resolves a base name through its blob, and a blob resolves in the object database whether or not a path is printed.


| file | blob | bytes | lines |
| --- | --- | --- | --- |
| `FFmpegSoftwareAudioDecoder.swift` | gorav blob `ce7bbe567c` | 80,314 | 1,275 |
| `MediaInventory.swift` | gorav blob `442516d664` | 14,681 | 283 |
| `GorAVEmbeddedSession.swift` | gorav blob `bc355ef12e` | 190,798 | 3,353 |

The named open trace sits, pinned, at `MediaInventory.swift:127` at the port-back exit commit `5c735686`, and at `:133` at the slice commit `53034522` - the fourth patch added lines above it. Both numbers were read at the cut; the
line is the same line, its number moved.

`.rej` and `.orig`: **0 at both the base and the slice** (`git ls-tree -r --name-only <commit> | grep -cE '\.(rej|orig)$'`, 3371 paths each).

## The same three files at the slice commit `53034522` (measured at the cut)

| file | blob | bytes | lines | vs the port-back exit commit `5c735686` |
| --- | --- | --- | --- | --- |
| `FFmpegSoftwareAudioDecoder.swift` | gorav blob `7e19dd3576` | 82,894 | 1,307 | differs |
| `MediaInventory.swift` | gorav blob `6125e300b8` | 15,853 | 301 | differs |
| `GorAVEmbeddedSession.swift` | gorav blob `c75bb1b835` | 190,940 | 3,355 | differs |

All three moved past the port-back's exit state, so the review compares the engine against
`53034522`/`d5722e46`, not against the port-back exit commit `5c735686`. A row copied from the first table into a verdict is
not a measurement of the base.

## The 11 files the four patches touch, at `53034522`

`git diff --name-only 5c735686 53034522` = 11 files, and each blob below was read at `53034522`:

| file | blob | bytes | lines |
| --- | --- | --- | --- |
| `AudioMasterScheduler.swift` | gorav blob `ff80bf5a7d` | 4,667 | 92 |
| `shim.h` | gorav blob `eb1421eea2` | 37,165 | 757 |
| `AdmissionTable.swift` | gorav blob `bca7ad2d45` | 21,262 | 355 |
| `AudioLegPlan.swift` | gorav blob `dd9c0af339` | 11,795 | 210 |
| `GorAVEmbeddedSession.swift` | gorav blob `c75bb1b835` | 190,940 | 3,355 |
| `FFmpegSoftwareAudioDecoder.swift` | gorav blob `7e19dd3576` | 82,894 | 1,307 |
| `MediaInventory.swift` | gorav blob `6125e300b8` | 15,853 | 301 |
| `AudioTrackPlan.swift` | gorav blob `fe31c8fd30` | 9,287 | 192 |
| `TrackSurface.swift` | gorav blob `be7bdd4d50` | 30,915 | 592 |
| `main.swift` | gorav blob `5e2d0aa1f5` | 9,864 | 149 |
| `main.swift` | gorav blob `93ad47f6b5` | 14,091 | 191 |

The commentary wrapper the fourth patch adds to the shim is `gorav_r10_disposition_comment()`, pinned at
`shim.h:707` (`AV_DISPOSITION_COMMENT`), read at `53034522`. The predicate the
chain adds is `MediaInventory.isCommentary(dispositionMask:title:)`, pinned at
`MediaInventory.swift:177`; its consumers at the cut are pinned at
`FFmpegSoftwareAudioDecoder.swift:711`,
`GorAVEmbeddedSession.swift:1541` and `:1577`, and
`AdmissionTable.swift:183-186` and `:225`.

## What the return must contain

1. Row 1, per file: `closed` or `not closed`.
2. Row 1, if closed: the behaviour that is now the same, named, with file and line on both sides
   (engine side and delivery side).
3. Row 1, if not closed: the exact remaining difference with file and line, and which of the
   hunks below it sits in.
4. Which hunks are present at the base and which are absent, hunk by hunk. A hunk that is
   present but inert is not the same as a hunk that is missing, and the return says which.

   The hunk set is the diff `git diff -U3 5c735686 53034522`, measured at the cut over all 11 files:
   **25 hunks**, not 14. The 14 belongs to a different diff - the port-back patch itself, 3 files
   against `5661db20` - and quoting it here would have asked for a count this packet cannot produce.
   Per file, by base name (two of the eleven share the name `main.swift`, and the pins table carries
   both, one row each):

   | file (base name) | hunks |
   | --- | --- |
   | `MediaInventory.swift` | 5 |
   | `FFmpegSoftwareAudioDecoder.swift` | 4 |
   | `AudioLegPlan.swift` | 3 |
   | `AdmissionTable.swift` | 2 |
   | `AudioMasterScheduler.swift` | 2 |
   | `AudioTrackPlan.swift` | 2 |
   | `GorAVEmbeddedSession.swift` | 2 |
   | `TrackSurface.swift` | 2 |
   | `shim.h` | 1 |
   | `main.swift` (audio-delay-tests) | 1 |
   | `main.swift` (audio-selection-tests) | 1 |

   Both `main.swift` files are pinned in `files/pins.tsv` by full path, by ref and by blob - one row each -
   so the hunk count can be completed from the pins table without a path being printed in this card.
5. Row 2: for each of the four patches, the behaviour that is now the same, where it is exercised
   (file and line), and which test or control would fail if it regressed.
6. What was not measured, by name.

Every "zero" in the return states the population it was counted over: which files, which tree,
which commit. A zero over a slice is not a zero over the repository.

## Build evidence, and what it is not

Measured on the rig at the base this card pins, to be quoted with the command that produced it:

- `GorAVCore`: 0 errors.
- `GorAVFFmpegAdapter`: 0 errors.
- `audio-selection-tests`: 54 PASS, `S14` among them.
- `audio-delay-tests`: 48 PASS, 0 FAIL; `A24`'s `index 2` claim is a control that ran.
- the rig's blob comparison: 11 of the 11 blobs matched the tree it compiled (reported by main on
  2026-12-30 15:15 +03; this desk did not run it, and the line is quoted as a report).

A build result, a blob comparison and a diff measurement are different things: the 25 hunks above are a diff measurement between two commits, independent of `ok=6`, which re-measures the six files this packet carries, and neither stands in for the other; one standing in for the other
is the defect this desk keeps naming. A build claim from the lab is accepted only with the command
and its output; otherwise the line is `build=NOT_RUN`.

## Payload

No payload is sent. This card is read from the public bridge, at its own directory, and the lab
measures from the tables in this card: the eleven files are pinned there by path, ref, blob, size, lines
and sha256, and the hunk set is named as a diff between two commits rather than carried as bytes. The
earlier plan to hand the lab a tarball over the private channel is withdrawn, and no copy travels.

**The payload does not travel in this packet and does not enter this repository.** No product
source goes into the bridge in any form - not the tarball, not the files unpacked, not a copy under
`files/`. The bytes travel to the lab by i2i; this packet carries the card, the manifest and the
routing only, and it names the payload's identity so the lab can prove the bytes it received are
the bytes this card was cut against.

## Acceptance and build

This packet is `packets/dia-20261230-1608/review-port-back-engine-vs-delivery`, and its acceptance is written for that directory and for no other.


- This is a review card. Its return is a verdict with per-file evidence, not a code change, and it
  lands nothing.
- The build runs on the rig, not in the lab: `swift package resolve` and
  `swift build --product GorAVSubtitles` in `goreda/gorav`.
- `not-a-change`: the card lands nothing; its verdict is the return.
- `not_run` unless it travels with the command and its output: the build.
