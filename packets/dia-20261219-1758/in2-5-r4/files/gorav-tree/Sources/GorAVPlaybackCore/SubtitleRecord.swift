// SubtitleRecord.swift (M1c): the subtitle line a presenter prints.
// Product seam: one session's cue schedule, emitting ONE record per cue. A 60 fps
// presenter asks on every frame; this prints only when the active cue changes, and
// a gap clears the memo so a re-entered cue prints again. The schedule and the
// parsers own the timing model; nothing here decides which cue is active.
