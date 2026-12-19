// G4 (arch-195l, dispatch L6): observation surface. PLAN.md line 43:
// lifecycle/observations - time-pos, duration, pause, eof, idle, metadata,
// media-title, video-params, dwidth/dheight, fps fields, frame-drop-count,
// hwdec-current -> R2, G4. This is the mpv-style observe_property surface on
// gorav: typed properties, change-only notification, explicit unsubscribe.
// Pure Swift, Linux-tested; session publication points live in
// GorAVEmbeddedSession (Darwin target, UNCOMPILED).
