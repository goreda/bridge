# The desk's own measurement of the return's first two open items

Written 2026-12-30 after the 17:10 return, from the desk's clone of `goreda/gorav`. The lab measured three files; the
return names the other eight files and all 25 hunks as not measured. Both are measurable from this tree, so they are
measured here rather than left as a gap. This is the desk measuring its own card's claim, which is weaker evidence
than a lab's independent read, and it is written as what it is.

Commands, both run in the desk's clone:

    git diff -U3 5c735686 53034522 -- <path> | grep -c '^@@'          per file, hunk count
    git rev-parse 53034522:<path> ; git rev-parse d5722e46:<path>      the slice and the review base, blob for blob

| file | hunks in 5c735686..53034522 | the slice 53034522 vs the review base d5722e46 |
| --- | --- | --- |
| `AudioMasterScheduler.swift       ` | 2 | same |
| `shim.h                                        ` | 1 | same |
| `AdmissionTable.swift                        ` | 2 | same |
| `AudioLegPlan.swift                          ` | 3 | same |
| `GorAVEmbeddedSession.swift         ` | 2 | same |
| `FFmpegSoftwareAudioDecoder.swift   ` | 4 | same |
| `MediaInventory.swift               ` | 5 | same |
| `AudioTrackPlan.swift                ` | 2 | same |
| `TrackSurface.swift                  ` | 2 | same |
| `main.swift                          ` | 1 | same |
| `main.swift                      ` | 1 | same |

Totals: **25 hunks over 11 files**, and **11 of 11 files are the same blob at the slice and at the review base**. The one
file the review base moved past the slice is `Sources/GorAVNativeProbeKit/DemuxAdmissionOrder.swift`, which is not one
of the eleven and is pinned in the last row of `files/pins.tsv`.

What this does not measure: whether each hunk is correct, whether the port-back closed the difference to its first
delivery copy, the build, and the runtime. Those stay NOT_RUN.
