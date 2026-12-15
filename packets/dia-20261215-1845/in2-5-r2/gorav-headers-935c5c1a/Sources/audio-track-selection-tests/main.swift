// audio-track-selection-tests (2026-12-14): the audio stream a file gets.
//
// One run pins three things about the default-disposition rule:
//   1. the SELECTED stream index is the default-disposition track (2 in the fixture), not
//      the first audio stream;
//   2. the PCM that comes out is that track's (stereo 44.1 kHz aac vs the mono 22.05 kHz
//      vorbis first track), so the bytes are evidence and not a label;
//   3. admission looked at the SELECTED track's codec: the first track's codec is outside
//      the admitted set, so an open that succeeds can only have admitted the selected one.
//
// The fixture is built by archive/gor/tools/gorav-audio-track-fixture.sh; without it this
// prints NOT_RUN and exits 78 rather than pretending.
