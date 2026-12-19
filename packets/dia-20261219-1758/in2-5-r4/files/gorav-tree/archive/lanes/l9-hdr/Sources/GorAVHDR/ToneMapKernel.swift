// GorAVHDR tone-mapping kernel r5 (user architect block 78; r4 review parts 1-2).
// Deterministic pure Swift, bit-identical to oracle lanes/l9-hdr/oracle/tonemap_oracle.py.
// r5 changes (architect findings 1/2/8 + part-2 4/5/8):
// - EXPLICIT DOMAINS: source PQ domain (peak/black) and target PQ domain are
//   declared, validated, finite; source peak is REQUIRED metadata for PQ
//   (no silent 1000-nit default anywhere).
// - TWO LABELLED EETF STYLES: .bt2390Report (ITU-R BT.2390 report Hermite,
//   KS = 1.5*maxLum-0.5, source-normalized domain - L5 construction, NOT
//   mpv-identical) and .libplaceboMirror (transcribed from pinned upstream
//   libplacebo v7.349.0 src/tone_mapping.c bt2390(): knee_offset 1.0 default,
//   KS = 2*maxLum-1, source-PQ domain, black adaptation with bp/gain). The
//   mirror is the cross-check against the pinned reference renderer's curve;
//   disagreement between the styles is VISIBLE in the golden vectors.
// - Primaries are CONSUMED: signal/output gamut matrices come from the plan's
//   explicit RGBPrimaries (validated xy, determinant-guarded), never hardcoded.
// - Coding reference: SDR code 1.0 = sdrTargetPeakNits (was a hardcoded 100
//   while the plan's target could move - inconsistent, fixed).
// - Validation: +inf rejected everywhere (isFinite, not x==x), all plan nits
//   finite/ordered, typed rejections; above-source-peak and below-black
//   clipping is WITNESSED per pixel (flags), extended-signal policy explicit.
// - Gamut: clip (per-component) and desaturate (toward luma for negatives AND
//   toward the gamut boundary for >1 upper excursions). Neither is a
//   validated perceptual mapper; labelled as strategies, evidence = readback.
