// playback-position-tests (M1b): the live time record a UI reads.
// Pure vectors over PlaybackPosition, then one real decode: open the pinned m1
// fixture, take its container duration from the media inventory, seek through the
// real decoder, and prove the record restarts on the LANDED target rather than
// carrying the pre-seek position.
