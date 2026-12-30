# The desk's own measurement of the return's first two open items

Measured by: the bridge desk's writer seat, from its own clone of goreda/gorav. The lab desk does not hold that tree and did not make this measurement.

Written 2026-12-30 after the 17:10 return, from the desk's clone of `goreda/gorav`. The lab measured three files; the
return names the other eight files and all 25 hunks as not measured. Both are measurable from this tree, so they are
measured here rather than left as a gap. This is the desk measuring its own card's claim, which is weaker evidence
than a lab's independent read, and it is written as what it is. The clone named in this paragraph's first sentence is
the bridge desk writer's clone, the same seat the line above names: the lab desk holds no `goreda/gorav` tree and did
not make this measurement.

Commands, run in the desk's clone:

    git diff -U3 5c735686 53034522 -- <path>            the hunk headers below, verbatim
    git rev-parse 53034522:<path> ; git rev-parse d5722e46:<path>      the slice and the review base, blob for blob

## Per file

| file | hunks in 5c735686..53034522 | the slice 53034522 vs the review base d5722e46 |
| --- | --- | --- |
| `MediaInventory.swift` | 5 | same blob |
| `FFmpegSoftwareAudioDecoder.swift` | 4 | same blob |
| `AudioLegPlan.swift` | 3 | same blob |
| `AdmissionTable.swift` | 2 | same blob |
| `AudioMasterScheduler.swift` | 2 | same blob |
| `AudioTrackPlan.swift` | 2 | same blob |
| `GorAVEmbeddedSession.swift` | 2 | same blob |
| `TrackSurface.swift` | 2 | same blob |
| `shim.h` | 1 | same blob |
| `audio-delay-tests/main.swift` | 1 | same blob |
| `audio-selection-tests/main.swift` | 1 | same blob |

Totals: **25 hunks over 11 files**, and **11 of 11 files are the same blob at the slice and at the review base**. The one
file the review base moved past the slice is `Sources/GorAVNativeProbeKit/DemuxAdmissionOrder.swift`, which is not one
of the eleven and is pinned in the last row of `files/pins.tsv`.

## Hunk by hunk: VAR / YOK / OLCULMEDI

The two ends are the port-back's own result `5c735686` and the slice `53034522`. A hunk is VAR when its post-image is
at the review base `d5722e46`. Each row carries the two ranges from the hunk header and nothing else: no context line,
no source text. The line numbers are read at the slice, which is the same blob as the review base, so a hunk that is
VAR sits at the same lines there. No hunk is YOK and none is OLCULMEDI.

| file | hunk | the port-back's own result (old) | state |
| --- | --- | --- | --- |
| `AudioMasterScheduler.swift` | 1 | `-9,6 +9,16` | **VAR** |
| `AudioMasterScheduler.swift` | 2 | `-20,12 +30,23` | **VAR** |
| `shim.h` | 1 | `-702,6 +702,9` | **VAR** |
| `AdmissionTable.swift` | 1 | `-177,8 +177,13` | **VAR** |
| `AdmissionTable.swift` | 2 | `-206,22 +211,36` | **VAR** |
| `AudioLegPlan.swift` | 1 | `-120,10 +120,26` | **VAR** |
| `AudioLegPlan.swift` | 2 | `-131,6 +147,7` | **VAR** |
| `AudioLegPlan.swift` | 3 | `-147,7 +164,12` | **VAR** |
| `GorAVEmbeddedSession.swift` | 1 | `-1537,7 +1537,8` | **VAR** |
| `GorAVEmbeddedSession.swift` | 2 | `-1572,7 +1573,8` | **VAR** |
| `FFmpegSoftwareAudioDecoder.swift` | 1 | `-393,6 +393,14` | **VAR** |
| `FFmpegSoftwareAudioDecoder.swift` | 2 | `-687,9 +695,22` | **VAR** |
| `FFmpegSoftwareAudioDecoder.swift` | 3 | `-700,9 +721,18` | **VAR** |
| `FFmpegSoftwareAudioDecoder.swift` | 4 | `-710,7 +740,9` | **VAR** |
| `MediaInventory.swift` | 1 | `-20,6 +20,11` | **VAR** |
| `MediaInventory.swift` | 2 | `-32,7 +37,7` | **VAR** |
| `MediaInventory.swift` | 3 | `-42,6 +47,7` | **VAR** |
| `MediaInventory.swift` | 4 | `-163,6 +169,16` | **VAR** |
| `MediaInventory.swift` | 5 | `-189,14 +205,16` | **VAR** |
| `AudioTrackPlan.swift` | 1 | `-19,16 +19,23` | **VAR** |
| `AudioTrackPlan.swift` | 2 | `-77,6 +84,16` | **VAR** |
| `TrackSurface.swift` | 1 | `-24,12 +24,18` | **VAR** |
| `TrackSurface.swift` | 2 | `-126,17 +132,22` | **VAR** |
| `main.swift` | 1 | `-24,6 +24,21` | **VAR** |
| `main.swift` | 1 | `-115,5 +115,77` | **VAR** |

What this does not measure: whether each hunk is correct, whether the port-back closed the difference to its first
delivery copy, the build, and the runtime. Those stay NOT_RUN.
