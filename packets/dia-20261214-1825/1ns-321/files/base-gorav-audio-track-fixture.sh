#!/bin/bash
# Builds the two-track fixture the audio-selection test needs.
#
#   gorav-audio-track-fixture.sh <k3-video> <out-dir> [ffmpeg]
#
# The fixture is one video stream plus two audio streams where the SECOND one carries the
# container's default disposition:
#   stream 1  vorbis  mono   22050 Hz 440 Hz  disposition:default=0   (codec NOT in the admitted set)
#   stream 2  aac     stereo 44100 Hz 880 Hz  disposition:default=1   (the selected track)
# So a session that plays stream 2 proves the selection rule on three fronts at once: the
# selected index, the PCM shape, and which track's codec admission looked at. The video is
# stream-copied from the caller's k3 fixture, so the frame bytes are untouched.
set -u
VID="${1:-}"
OUT="${2:-}"
FF="${3:-ffmpeg}"
fail() { echo "AUDIO_TRACK_FIXTURE FAIL reason=$*"; exit 1; }
[ -n "$VID" ] && [ -f "$VID" ] || fail "no source video"
[ -n "$OUT" ] || fail "no output dir"
command -v "$FF" >/dev/null 2>&1 || fail "no ffmpeg ($FF)"
probe="$(dirname "$FF")/ffprobe"
dur=""
[ -x "$probe" ] && dur=$("$probe" -v error -select_streams v:0 -show_entries stream=duration -of csv=p=0 "$VID")
[ -n "${dur:-}" ] || dur=2.0
mkdir -p "$OUT" || fail "cannot create $OUT"
out="$OUT/two-tracks-default-second.mkv"
"$FF" -hide_banner -loglevel error -y -i "$VID" \
    -f lavfi -i "sine=frequency=440:duration=$dur:sample_rate=22050" \
    -f lavfi -i "sine=frequency=880:duration=$dur:sample_rate=44100" \
    -map 0:v -map 1:a -map 2:a -c:v copy \
    -c:a:0 libvorbis -ac:a:0 1 -c:a:1 aac -ac:a:1 2 \
    -disposition:a:0 0 -disposition:a:1 default -shortest "$out" >/dev/null 2>&1 \
    || fail "could not mux the two audio tracks"
if [ -x "$probe" ]; then
    echo "AUDIO_TRACK_FIXTURE file=$out"
    "$probe" -v error -show_entries stream=index,codec_type,codec_name,channels:stream_disposition=default -of csv=p=0 "$out" \
        | sed 's/^/AUDIO_TRACK_FIXTURE stream=/'
else
    echo "AUDIO_TRACK_FIXTURE file=$out streams=unverified(no ffprobe)"
fi
echo "AUDIO_TRACK_FIXTURE verdict=PASS"

