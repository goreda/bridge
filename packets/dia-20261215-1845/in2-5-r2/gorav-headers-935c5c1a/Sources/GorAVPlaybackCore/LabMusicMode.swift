// Lab music-mode classification (G0747 / 195b-B10, lab: 1nstinct), additive
// consumer seam. Ported line-faithful from the classification core of
// kits/b10-musicmode/src/music_mode.c (mm_session_evaluate); the C carrier
// with its own 45-check suite stays vendored in kits/b10-musicmode as the
// executable witness.
//
// SCOPE (narrowed per the 052 gate verdict): identity/classification ONLY.
// Artwork byte extraction (artwork_extract.c: ID3v2 APIC / FLAC PICTURE /
// MP4 covr) is NOT ported - no pinned artwork byte API exists at this pin and
// no pinned read(trackIndex) exists, so bytes cannot be grounded. The
// background state is therefore reported WITHOUT artwork distinction
// (black, no-art variant) and artwork availability is always false here.
//
// PIN MAPPING: the lab's raw n_video==0 rule becomes the pinned product rule
// "audio present AND zero NON-attached-picture video tracks" - callers derive
// nonAttachedVideoTracks from MediaInventory filtering Track.isAttachedPicture
// (an attached picture is album art, not a playable video track).

