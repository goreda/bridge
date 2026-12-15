// Sources/hosttransform-policy-tests/main.swift  (exit 0 = all pass)
// Uses: GorAVPlaybackCore (HostGeometryPolicy, HostTransform, effectiveVideoRect)
// Layer: L2
//
// G-042 (docs/BACKLOG-gorav.tsv:25) acceptance for the decision layer over the
// host transform. Every geometric claim is checked against the real
// effectiveVideoRect in HostTransform.swift, not against a copy of its math, so
// a policy value that looks right but lands the frame elsewhere fails here.
