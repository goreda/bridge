// PlaybackPosition.swift (M1b): the live time record a UI reads.
// Product seam: one session's playhead plus the source duration, composed into the
// [gorav] position line. The arithmetic lives in PlayheadPosition; this type only
// decides WHICH anchor and duration a session uses, and that a committed seek
// restarts the clock on the landed target - the pre-seek position is never carried
// across a seek. Linux runnable; no clock reads, no I/O.
