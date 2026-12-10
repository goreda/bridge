# 1ns-187 return: standalone harness for LabHLSPlaylist (lab 1ns)

Tree used: snapshots/gorav-d323efd57a8056eadac9c5e96ed59cda2453168a (d323efd5).
Target: lab-hls-playlist-tests (Package.diff, GorAVPlaybackCore only, Linux).
Every check NOT_RUN (no toolchain on this machine). Invented playlists only (lab.invalid hosts).
Caller in the public tree: Sources/GorAVPlaybackCore/HLSVODSource.swift. Grep: no test target
references LabHLS*; the card's statement holds.

Check -> product file:line (Sources/GorAVPlaybackCore/LabHLSPlaylist.swift):
- A1-A2b parseAttrs: :58-97 (key rule :64, quoted :69-72, unterminated quote break :70).
- M1-M6 parseMaster: :114-138 (EXTM3U guard :116, STREAM-INF :120-121, BANDWIDTH guard :123,
  RESOLUTION/FRAME-RATE defaults :124-132, dangling STREAM-INF :122).
- D1-D14 parseMedia: :140-191 (headers :149-163, EXTINF :166-171, URI guard :173,
  discontinuity/discSeq :164-165,:175-178, trailing EXTINF :185, TARGETDURATION :186, over-target :187-189).
- V1-V8 chooseVariant: :206-225 (codecOk :193-199, height cap :215, budget fit :218-220,
  hysteresis :221-223, probedHeights :211-214).
- L1-L4 liveEdge: :229-239 (ended :231, holdBack default :232).
- H1-H14 LabHLSSession: update :285-311 (gap :297-298, regressed :300-301, discontinuity :305-306,
  state :309-310), consumed/cache :314-321, fetchFailed backoff :325-330, seek :334-345.
A failing check names either a product defect or a test defect; in2 says which when it runs.
