// GorAVSeekComposition (M4 rev2): the PLATFORM-NEUTRAL seek composition
// control + bound audio pump, extracted from the AppKit-gated shell so the
// ACTUAL functions run under Linux integration tests with the real audio
// provider and real fixtures. The Mac shell injects its sink/clock/tasks;
// the module owns the ordering and refusal semantics.
