// Sources/GorAVPlaybackCore/PlayheadObservers.swift  (step 2, new)
// G6: pure helpers behind the observers. Linux only / Mac NOT_RUN.


/// Container duration from FFmpeg AVFormatContext.duration (AV_TIME_BASE ticks,
/// microseconds). nil when unknown (AV_NOPTS_VALUE passed as nil by the caller),
/// zero, negative, or not representable. Never returns 0 for unknown.
