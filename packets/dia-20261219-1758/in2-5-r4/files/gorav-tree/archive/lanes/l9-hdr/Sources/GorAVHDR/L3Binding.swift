// GorAVHDR L5 - L3 seam binding r6 (consumer rebind to L3 v4 API).
// v4 (delivered via Main 2026-10-25 13:09, UNCOMPILED/not-accepted upstream;
// the unsafe-L3 runtime hold STILL stands - this is the consumer-side type
// rebind, not permission to execute L3 providers):
//  - signal enums are TRI-STATE (value(name,raw) / unspecified / unknown(raw)):
//    unspecified and unknown are DISTINCT typed states. This binding refuses
//    both typed - no silent signal-primary/range/chroma assumption as fact.
//  - expectedPTS is REQUIRED at the lease: a frame without PTS has no
//    identity, and this binding refuses one typed (missingPTS).
//  - presentationEpoch is carried into FrameProvenance.
//  - the shared original-frame builder now exposes mastering primaries xy +
//    white point + chroma sample location off the retained original: this
//    binding CONSUMES them (chroma siting dispatches the adapter; mastering
//    xy populates MasteringDisplayMetadata as MEASURED values after
//    validation, replacing the v3.1 signal-primaries-placeholder gap).
//  - typed L3CopyResult (bytes/absent/refused) is mirrored by the snapshot
//    planes being exact byte copies; absence/refusal collapse is impossible
//    at this layer because planes are mandatory per the pixel-format layout.
