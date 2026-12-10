# 1ns-186 return: standalone harness for LabPTSDuration (lab 1ns)

Tree used: snapshots/gorav-d323efd57a8056eadac9c5e96ed59cda2453168a (d323efd5).
Target: lab-ptsduration-tests (Package.diff, GorAVPlaybackCore only, Linux).
Every check NOT_RUN (no toolchain on this machine). A run card for in2 follows per the card.
Grep: no test target references LabRational/LabPTS; no caller in Sources (additive seam). Card's statement holds.

Check -> product file:line (Sources/GorAVPlaybackCore/LabPTSDuration.swift):
- R1-R12 LabRational: init/reduction/sign :19-29, parse :31-54 (decimal branch :42-53),
  description/seconds :56-57, +/-/</== :60-69, gcd :16.
- P1-P11 rational/tick/pyFloat: sentinels and NSNumber paths :86-99, tick :101-104, pyFloat :107-110.
- B1-B13 BMFF: boxes :155-169 (size-0 :162-163, extended :159-161, invalid size :165),
  u32/u64/i16 readers :113-140, times :176-192 (v0 :182-183, v1 :184-186, version/zero-timescale
  refusals :187-190), bmff :217-259 (missing moov :218, elst walk :227-258, unitRateOffset :251),
  trackid offset :223.
- S1-S10 summarize: :262-402 (stream guards :268-276, audio end from nb_samples :297-317,
  decodedEnd/span :338-341, alignment :346-350).
Invented inputs only (BMFF bytes built in the host, probe dicts literal). No kit files read.
A failing check names either a product defect or a test defect; in2 says which when it runs.
