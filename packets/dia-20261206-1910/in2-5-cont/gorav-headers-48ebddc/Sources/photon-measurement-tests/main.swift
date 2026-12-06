import Foundation
import GorAVPlaybackCore
import GorAVMetalPresenter

// photon-measurement-tests (DR-0017, queue item 198a-5b/photon V3 binding, lane c):
// Linux witness for the photon V3 measurement binding. Covers the CPU-witnessable
// contract: the lane b measurement/model handoff files installed verbatim, the P22
// layout extension (offsets, mask, supported-bin interpolation, typed refusal), the
// canonical stage insertion, and the shader-source fence declarations. Metal
// compile/execution: NOT_RUN (no GPU on this host).

