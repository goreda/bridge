// L2 presenter (block 78d), revision 3 (architect L2 r2 finding 6):
// muxed A/V entry on the Metal presenter path, mirroring
// GorAVMacShellApp.runMuxed with the SAME receipt field names.
// r3: BOTH decoders keep the v1.4 admission pin (the audio pin had been
// dropped - a regression); pin/open/audio-start all sit INSIDE the do so
// an early failure takes the structured cleanup path too; the catch AWAITS
// presenter close (quiescence) as well as decoder/audio teardown, on every
// error INCLUDING cancellation; open/start state is tracked by flags so
// partial starts clean up exactly what started; every receipt residual is
// CHECKED (a non-zero residual fails the F gate, never log-only).
// Decoders still open BEFORE audio.start (a failed open never leaves a
// running audio sink). AUTHORED NEW 2026-10-25, L2 lane.
// r8 port (block 168 L3 landing, against trunk d4c9d43): owner-issued
// session identity (PlaybackIdentityAuthority, S4 - no fixed-epoch
// fabrication; the audio leg SHARES the run's one session), a REAL shared
// CancelCommit authority wired through pump admissions AND the presenter
// upload fence (verdict S5 rev3/rev5), audio-master pacing attach
// (attachPacing + attachAudioMaster), failable AudioUnitSink init, and the
// cancellation-aware pacing wait (Bool onWait). KitAudioTelemetry is gone
// from the trunk; the receipt keeps the same field names.
