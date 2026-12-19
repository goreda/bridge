// ================================================================
//  GorAVEmbeddedSession.swift - r3 REAL INTERNALS (replaces the r2
//  candidate verbatim-adopted shell). gorav L7/L8 factory gap.
//  Against goreda/gorav @ 63093a8cbd67b4e81feee94bb03025f93b9052e8.
//
//  Session-shaped linkable API: open / pause / seek / volume / stop /
//  events / snapshot, video onto the host's NSView through the E1
//  embed variant of MetalPresenter (canonical seam per Main 00:53:
//  host supplies the player NSView; the presenter embeds its
//  layer-backed view and owns the layer lifecycle). Audio via
//  AudioUnitSink. Seek via the LANDED M4 orchestration
//  (ShellSeekBridge + shellPerformSeek + SeekOrchestration.
//  coordinateSeekAudio + BoundAudioPump) - the same composition the
//  trunk's runMuxedBody seek-probe path runs.
//
//  Trunk bindings below were verified against actual source at the
//  pin (binding table in the accompanying report), EXCEPT two that
//  land with the coordinator's r2/E1 composition and are NOT in the
//  pin: AudioUnitSink.setVolume (C3) and MetalPresenter(embedIn:) (E1).
//  Removed from r2: the fabricated .opened(nil,0,0) emission and the
//  nonexistent PlaybackIdentityAuthority.hasAvailableIdentity probe.
//
//  SINGLE-USE INSTANCE (Main 01:03): one session opens once. After
//  stop/failure/teardown the host DISCARDS the instance and creates a
//  new one (the gor-side factory does exactly this); there is no
//  reopen path on a used session.
//
//  ACTOR CONSISTENCY (review 00:54): every mutable property is
//  touched only on @MainActor. Pump/audio completion hops re-enter
//  via Task { @MainActor in }. No nonisolated async mutation.
//
//  REAL STATE (review 00:54): the coordinator's PlayerControlPlane
//  arbitrates every transition; lifecycleState and generation report
//  the plane, never a constant. PLANE VERSION NOTE: r2 in the e1r2
//  bundle has a seek-origin bug fixed in coordinator r3; the 12-XCTest
//  Linux venue is still PENDING (Main 00:58). This file uses only the
//  plane's public API (apply/allows/state/generation/seekAllowed); the
//  final composition MUST carry coordinator r3's plane, not r2.
//
//  E1 DEPENDENCY: the presenter construction is isolated in
//  makePresenter(); the exact E1 init label binds to the Metal
//  writer's landed variant. This file does not compile until E1
//  lands - honestly labeled, no pretend build.
//
//  MAC-GATED: the AppKit presenter and shell bodies compile only where AppKit
//  exists. The seek-leg performer above the guard is platform independent and
//  types against GorAVPlaybackCore on Linux as well.
//
//  PACKAGE NOTE (coordinator-owned): the r2 target dependency list
//  needs GorAVSeekComposition and GorAVNativeProbeKit added for the
//  BoundAudioPump / SeekOrchestration / RationalTime imports below.


/// C10: performs the seek-leg machine's effects on the session: trace each
/// one, and surface failSeek as the session's failure event. O1-O4 effects
/// are performed by SeekOrchestration.coordinateSeekAudio (the effect
/// performer of record until the hook runs in a Mac build), so they are
/// traced here, never executed twice.
