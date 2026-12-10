# 1ns-189 return: standalone harness for LabCropEngine (lab 1ns)

Tree used: snapshots/gorav-d323efd57a8056eadac9c5e96ed59cda2453168a (d323efd5).
Target: lab-crop-engine-tests (Package.diff, GorAVPlaybackCore only, Linux).
Every check NOT_RUN (no toolchain on this machine). Synthetic 4..16 px frames only.
Grep: no test target references LabCrop*; no caller in Sources (additive seam behind the pinned
TapCropDetector surface). The card's statement holds.

Check -> product file:line (Sources/GorAVPlaybackCore/LabCropEngine.swift):
- P1-P9 params isValid ranges: :33-38; detect nil on invalid params :125.
- F1-F5 frame init refusals: :51-63 (maxDim :50,54, bpp stride :56-57, plane bounds :59).
- L1-L9 luma: :93-114 (limited-range scale/clamp :99-102, rgb24/rgba/bgra weights :104-113).
- D1-D7 detect: :123-160 (blank full-frame false :147-149, align outward :154-155, edge clamp :156,
  minW/minH fallback :157-158, sampleStep :131-141 and bot extension :150, isContent :116-119).
- T1-T8 stabilizer: :166-217 (first stable :203-204, grow at once :205-206, shrink hold :207-209,
  window union :200-202, blank keeps stable :196,:214, geometry reset :188, init nil :176-178).
Judgment call flagged: 8x8 fixtures set minW/minH to 1 where a sub-16 crop is asserted, because
the defaults (16) force the full-frame fallback on small frames (:157-158).
A failing check names either a product defect or a test defect; in2 says which when it runs.
