// GorAVHDR L5 r5 - SDR readback scorer (rgba8). r5 (architect finding 6 +
// L4 v2 draft head ae4dd02b): binding is REQUIRED; gorav and reference each
// carry their OWN envelope (own armID/kernelVersion/corpusRevision/
// fixtureSha256; frame corpusFrameIndex/observedPtsTicks/timebase/
// frameSha256); the scorer cross-checks frame identity between them (same
// corpus frame/revision/fixture; arms differ by design). Margins arrive in
// an envelope with their own sha256 + status - never bare numbers, never
// fitted. Field names follow L4's v2 DRAFT (not frozen; the parsed types
// here are the actual cross-binding code, versioned "l4v2-draft").
