// original-pts-carry-tests: R9 recorded-PTS carry checks (Linux-portable seam).
// The RecordedPTS gate carries the decoder's ORIGINAL pts ticks + time_base.den exactly (num != 1 /
// den <= 0 / missing pts DECLINED, never rescaled); the PreparedVideoFrameSource remap carries the record
// exactly and a nil record is NEVER inherited from a previously recorded frame; NativeFrameProvenance.admits
// rejects session/pts mismatch (a stale frame is not admitted under another origin). The presenter-side
// mint/copy points (MetalPresenter nextIdentity, SurfaceContract.withSurfaceRevision) are macOS-only
// targets: they consume this same carried record and are parse-verified only - native compile NOT_RUN here.
