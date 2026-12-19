// Packages/gorav/Sources/GorAVCore/PhotonExportReadbackCore.swift
// The renderer-neutral export readback RUN (architect 2026-11-26): the same bind/lease/release/refusal/late-completion
// discipline the GorAVMetalPresenter rgba16Unorm binding executes, expressed over a small renderer PORT so the Metal
// binding is a thin driver and a synthetic fake renderer can exercise the real decision logic on any platform.
// Nothing here renders: the port owns the GPU work (the shared renderOffscreen lifecycle, never a copy); the core
// owns the ORDER of gates, the typed outcomes, the payload/receipt binding and the close-token ledger.
//
// Gate order (fixed, per the architect's decision):
//   acquire (full frame/revision lease, 4 identity legs) -> EDR arm refusal -> HDR provenance refusal ->
//   alpha-evidence gate (base route; Photon-OFF/CPU-upload frames get a TYPED refusal, never an alpha=1 write) ->
//   raster layout check -> shared offscreen render under the renderer's epoch guard with the overlay DIRECTIVE
//   (excludeVideoOnly -> no composite; includeComposited -> the existing path; unresolved + a usable overlay ->
//   contract refusal BEFORE encode) -> outcome mapping -> full-payload hash -> receipt bound to revision/run/epoch
//   -> close-token mint. On a bounded-poll timeout the staging/lease stay HELD by the port until real GPU
//   completion; the core reports teardownPending and mints nothing.
//
// Engine: none (decision order, byte math, token accounting). Pixel truth stays NOT_RUN until the Mac gate.
