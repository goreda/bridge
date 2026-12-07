# returns/in2-5 - gorav layer check (Linux CI upward-edge check) - COMPLETE

Continuation (packets/dia-20261206-1910/in2-5-cont, gorav main 48ebddc,
headers tree + LAYER-MAP.md under the owner's grant 20:48): the real run is
done. The packet's correction applied: the gorav tree carries NO // Layer:
headers (0 of 445 files; // Uses: lines are prose), so the target->layer
table comes from the architect's LAYER-MAP.md (PLAN.md v6 lines 15-16
verbatim); unmapped targets are WARN; the file-level // Uses: check is
WARN-only; Package.swift target dependencies are the FAIL source.

REAL RUN (EXECUTED, real-run.log): exit 1.
FAIL = 2 upward Package.swift edges on gorav main 48ebddc:
  1. GorAVFFmpegAdapter(L1) -> GorAVPlaybackCore(L2)
  2. GorAVMetalPresenter(L3) -> GorAVMacShell(L4)
Edge list: 253 Package.swift target edges, all printed in real-run.log.
Files per layer (by target map): L0 3, L1 25, L2 108, L3 16, L4 7, L5 1;
285 files sit in targets the map does not list (test/tool targets).
WARN = 116: 103 unmapped targets + 13 unmapped dependency targets, all
named in the log (test/tool targets such as *-tests, BridgeDemux,
GorAVTestPixelEvidence, GorAVAudioClockSwift, GorAVEmbeddedShell-side
helpers; the architect's map covers 16 product targets).
Target->layer table (16 mapped targets) printed verbatim in the log and
matching LAYER-MAP.md exactly (L0 GorAVCore/GorAVCAtomics; L1
GorAVFFmpegAdapter/CFFmpeg/BridgeVTDecode/GorAVNativeProbeKit/GorAVDVRPU/
GorAVDolbyVision; L2 GorAVPlaybackCore/AudioMasterScheduler/GorAVAudioClock/
GorAVSeekComposition/GorAVSubtitles; L3 GorAVMetalPresenter; L4
GorAVMacShell; L5 GorAVEmbeddedShell). No violations fixed; listing only.
The script did not need code bodies for anything but headers; headers-only
tree was sufficient (parser assumptions in the script header).

fixture/: deliberate upward edge (Bad L1 -> Render L3) caught at BOTH the
Package.swift and file level, exit 1 (fixture-run.log, EXECUTED, PASS).
layer_check.py: Python 3 stdlib only; --layer-map MODE added for the
continuation (header mode from the partial return unchanged, fixture
proves it).
NOT_RUN: nothing remaining.
