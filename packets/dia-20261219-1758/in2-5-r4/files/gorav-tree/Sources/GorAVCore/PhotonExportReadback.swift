// Packages/gorav/Sources/GorAVCore/PhotonExportReadback.swift
// The renderer-owned RGBA64 post-look export readback contract: what the export readback proves about the pixels it
// returns, which source signals qualify, and which are refused (never converted, never clipped, never relabeled).
// Placement (architect 2026-11-26): these shared types live in GorAVCore, the existing low-level shared module,
// because gor is an executable target that gorav can never import. The gor-side export code maps the legs onto its
// own ExportRGBA64ColorTuple through an explicit adapter (no module cycle, no second contract definition).
//
// Colour semantics are READ from the real render path, not asserted:
//   - upload: video-range YUV -> FULL-RANGE gamma RGB via the VT coefficient shader (matrix from the source tag,
//     video-range expansion yGain/yCenter; no transfer-function conversion anywhere), MetalRenderer.vtShaderSource
//     + PlaybackCore.VTYUVToRGBCoefficients.resolve;
//   - photon working graph: rgba32Float in the same gamma RGB space, sharp/grain only ("No extra output transform");
//   - final pass: overlay premultiplied-over in working space, then the output transform (identity on the SDR arm).
// The display surface label (sdrDefault: sRGB transfer, premultiplied alpha) is a DISPLAY claim and is NOT evidence
// for the export route; this contract states the content semantics explicitly instead.
//
// Bake scope (owner record 199ds, 2025-11-25 03:13-03:58): "as seen on screen" = the ACTIVE photon scripts/settings
// (grain, sharpness, light) as of the click. backlight/ambient dimming, zoom/pan, OSD and VR stereo are NEVER baked.
// Subtitle/video-overlay inclusion is NOT resolved by the owner's record, so it is an explicit typed input here and
// the unresolved state refuses when it matters: no permitted default. The display output transform is likewise a
// separate input: without a colour-managed output contract this route does not claim "exact As Seen"; it states the
// actual stage it captures (post-look working content, pre display-OT) and refuses HDR/EDR/unknown output stages.
//
// Engine: none (contract, eligibility, byte math). The Metal rgba16Unorm readback binding is the named native gate:
// format/range/pixel truth needs a Mac run (NOT_RUN until then), and stays an admission boundary, not a freeze.
