# The 14 PACKAGED rows: why each one is not in the product (measured 2026-12-12 00:20)

Three reasons only, and each row gets one. Measured against the two trees the desk holds: `snapshots/main-bytes/gorav-1351be55-modules/Sources` (143 files, the pin the current cards are cut on) and `packets/dia-20261211-0040/gorav-5d90e4a7-playback-render/Sources` (120 files, the wider playback/render export). Comparison is sha256 of the card's own `base-<File>.swift` against the same file in the tree.

**(A) stale base** - the product file changed after the card was cut, so its patch no longer applies to the tree.

| row | card | product file | card base | tree | verdict |
| --- | --- | --- | --- | --- | --- |
| CONF-global-sub-spacing | 1ns-232 | `GorAVSubtitles/SubtitleTypography.swift` | `45f276f7` | `937c3bce` | **A** |
| CONF-global-sub-margin-x/y | 1ns-233 | `GorAVSubtitles/SubtitleTypography.swift` | `7b727015` | `937c3bce` | **A** |
| PROP-sub-pos/scale/start/end | 1ns-234, 235, 236 | `GorAVSubtitles/SubtitleCue.swift` | `493e4434` (all three) | `e17bdc50` | **A** |
| PROP-sub | 1ns-209 | `GorAVSubtitles/SubtitleController.swift` | `7695cee4` | `4b9a7486` | **A** |
| PROP-audio | 1ns-240 | `GorAVPlaybackCore/AudioTrackPlan.swift` | `f8b7d8d1` | `e4ceeb19` at 1351be55, `f8b7d8d1` in the 5d90e4a7 export | **A**, and the two trees disagree on the file - integration needs the pin decided first |

**(B) no call site** - the change is a file or a reading that nothing in the product tree consumes.

| row | card | what it adds | measurement |
| --- | --- | --- | --- |
| PROP-secondary-sid | 1ns-264 | `SecondarySidReading.swift` (new) + an `ObservationSurface` case | the packet carries no `SecondarySidReading.swift` at all, and the surface case has no reader in either tree |
| LAUNCH-sub-scale | 1ns-259 | `SubtitleTypography` patch whose base `937c3bce` **equals** the tree | not B: base is current. It belongs to (C) |

**(C) base current, patch simply never applied** - the cheapest work in the whole M1 table.

| row | card | product file | card base | tree | verdict |
| --- | --- | --- | --- | --- | --- |
| CONF-global-sub-file-paths | 1ns-237 | `GorAVSubtitles/SubtitleAutoLoad.swift` | `5a99db1d` | `5a99db1d` | **C** |
| CONF-global-sub-auto | 1ns-238 | `GorAVSubtitles/SubtitleAutoLoad.swift` | `5a99db1d` | `5a99db1d` | **C** |
| LAUNCH-sub-scale | 1ns-259 | `GorAVSubtitles/SubtitleTypography.swift` | `937c3bce` | `937c3bce` | **C** |

**Batch 2 = 237, 238, 259**, three product-file patches on current bases. They are the only rows in the fourteen that can go in as a patch without re-cutting, and 237/238 touch the same file, so they are one patch pair and 259 a second.

## PROP-secondary-sid: four cards, still `none`, and why

- **1ns-250** was cut on gorav `0c01c0c7` and its base file `SubtitleSidecarPlan.swift` (`8f387a6b`) is still byte-identical in the 1351be55 tree - the file has not moved. Its patch is a reading over a selection policy that its own header says does no file I/O and no discovery, so the patch lands beside a type with no caller in the module.
- **1ns-250-v2** and **1ns-250-v2-runner** are revisions of that same patch and its runner. Three cards, one unchanged file, no consumer.
- **1ns-264** then re-cut the same row from the other end - the sid as an `ObservationSurface` property in `GorAVPlaybackCore` - and its new `SecondarySidReading.swift` is not even in its packet.

So the row is `none` not because four attempts failed but because **none of the four named a consumer**: the first three read a policy that nothing calls, and the fourth adds a surface case with no reader. That is the same shape as 275-280, one family over.

## What the desk does with this

- Batch 2 is cut from 237, 238, 259 as patches to the three product files above, with `patch: <file>:<line>` in every LEDGER line, and goes to ops for a compile check before it is cut.
- The (A) rows are not re-cut tonight: each needs a fresh base read and a re-derived patch, which is cut work, not a handoff.
- `GorAVSubtitles` is **absent from the 5d90e4a7 export** and present in the 1351be55 snapshot, and it is not one of the three modules in the standing compile recipe. Every subtitle row above therefore has no compile path today; that is a precondition to fix before batch 2's subtitle patches can be checked.
