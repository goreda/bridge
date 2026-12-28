#!/bin/sh
# Build the two-audio-track fixture audio-track-selection-tests needs, so the suite stops answering
# NOT_RUN on a machine that has never generated it.
#
# Track 1 is mono 440 Hz and NOT default; track 2 is stereo 880 Hz and IS default. The suite asserts
# the selected stream is the default-disposition one (index 2) and that the PCM is stereo, so a
# fixture whose disposition is on the first track turns the suite red instead of passing by accident.
#
# Usage: tools/gorav-audio-track-fixture.sh [out.mkv]
set -e
OUT=${1:-fixtures/audio/two-tracks-default-second.mkv}
FFMPEG=${FFMPEG:-ffmpeg}
mkdir -p "$(dirname "$OUT")"
"$FFMPEG" -hide_banner -loglevel error \
  -f lavfi -i "sine=frequency=440:sample_rate=48000:duration=2" \
  -f lavfi -i "sine=frequency=880:sample_rate=48000:duration=2" \
  -f lavfi -i "testsrc=size=320x240:rate=25:duration=2" \
  -map 2:v -map 0:a -map 1:a -c:v libx264 -preset ultrafast -c:a aac \
  -disposition:a:0 0 -disposition:a:1 default \
  -metadata:s:a:0 title=track-one -metadata:s:a:1 title=track-two \
  -y "$OUT"
echo "audio-track fixture: $OUT"
