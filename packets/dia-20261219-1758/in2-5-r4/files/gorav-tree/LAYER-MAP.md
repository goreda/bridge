# gorav PLAN.md v6 addendum, lines 15-16 verbatim (layer rule and target map), base 48ebddc


Layers (dependencies point down only): L0 core (pure value types) | L1 media (demux, decode, convert) | L2 playback (clock, scheduler, seek, tracks, subtitles) | L3 render (Metal presenter) | L4 output (AudioUnit sink, a CAMetalLayer in a view the HOST provides; gorav never creates windows, P28) | L5 session (the only face gor sees; gor imports L5 + L0 only).
Target map, no renames until a slice touches them: L0 GorAVCore, GorAVCAtomics | L1 GorAVFFmpegAdapter, CFFmpeg, BridgeVTDecode, GorAVNativeProbeKit, GorAVDVRPU, GorAVDolbyVision | L2 GorAVPlaybackCore, AudioMasterScheduler, GorAVAudioClock, GorAVSeekComposition, GorAVSubtitles | L3 GorAVMetalPresenter | L4 GorAVMacShell | L5 the embedded session target (GorAVEmbeddedShell today, named in the inbox). Lab*.swift in GorAVPlaybackCore are not product: they go to a GorAVLab target gor never links.


Target map addendum, layer-upward-edges edge 2: L5 GorAVMetalHarness.
Target map addendum, layer-upward-edges edge 1: L1 GorAVLab.
GorAVLab holds Lab* code that gor never links; LabSwrConverter moved here from GorAVPlaybackCore.
Target map addendum, layer-check warnings: L1 BridgeDemux (sources under Tests/labs/p-a1-r2/Sources/BridgeDemux; demux only), L0 StereoLookNativeContract (value types, no dependencies), L3 GorAVTestPixelEvidence (test support for render checks, no dependencies).