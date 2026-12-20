#!/usr/bin/env bash
# Export As Seen headless driver run (199ep, test-only). Creates a 2048x1280, 73-frame, 60 fps testsrc2 clip tagged limited BT.709 (H.264 in a .mov), runs the app binary with
# GOR_EXPORT_HEADLESS_DRIVER=<clip> (ExportHeadlessDriver: the real chain, one result line), then prints the driver line, the ffprobe json of the output and the adjacent-frame difference.
# Usage: export_headless_driver.sh <app executable> <work dir> [mpv binary] [x264|x265]
# Exit: 0 published and the output probes with 73 frames; 3 refused or failed (the driver's line is printed); 4 timeout; 2 setup; 5 the output does not probe or has the wrong frame count.
set -u
APP="${1:?app executable}"; WORK="${2:?work dir}"; MPV="${3:-}"; CODEC="${4:-x265}"
HERE="$(cd "$(dirname "$0")" && pwd)"
mkdir -p "$WORK" || exit 2
CLIP="$WORK/driver-clip.mov"
rm -f "$CLIP" "$WORK"/driver-clip-gor-*.mov "$WORK"/driver-clip-gor-*.mov.partial
ffmpeg -v error -y -f lavfi -i "testsrc2=size=2048x1280:rate=60" -frames:v 73 -vf "format=yuv420p" \
  -c:v libx264 -crf 14 -preset veryfast -x264-params "colorprim=bt709:transfer=bt709:colormatrix=bt709:range=tv" \
  -colorspace bt709 -color_primaries bt709 -color_trc bt709 -color_range tv "$CLIP" || { echo "RESULT setup ffmpeg could not make the clip"; exit 2; }
echo "clip: $(ffprobe -v error -select_streams v:0 -count_frames -show_entries stream=width,height,nb_read_frames,r_frame_rate,pix_fmt,color_space,color_transfer,color_primaries,color_range -of csv=p=0 "$CLIP")"
if command -v system_profiler >/dev/null 2>&1; then
  echo "gpu: $(system_profiler SPDisplaysDataType 2>/dev/null | grep -E 'Chipset Model|Type:|VRAM|Metal|Vendor|Resolution|Displays:' | sed 's/^ *//' | tr '\n' ';')"
  echo "host: $(sw_vers 2>/dev/null | tr '\n' ' ') $(uname -m)"
fi
echo "mpv: $("${MPV:-mpv}" --version 2>/dev/null | head -1)"
OUT="$WORK/driver-stdout.txt"
env GOR_EXPORT_HEADLESS_DRIVER="$CLIP" GOR_DRIVER_CODEC="$CODEC" ${MPV:+GOR_DRIVER_MPV="$MPV"} "$APP" >"$OUT" 2>"$WORK/driver-stderr.txt"
RC=$?
RESULT="$(grep '^RESULT ' "$OUT" | tail -1)"
echo "driver rc=$RC"
echo "${RESULT:-RESULT none (the app printed no result line; see $WORK/driver-stderr.txt)}"
# every export row the run wrote (stderr is one json row per line), cut at 600 bytes, the last 80: the plan-read, encoder, render and render-source rows are in here
echo "--- export rows (last 80, cut at 600 B) ---"; grep 'export-lifecycle' "$WORK/driver-stderr.txt" 2>/dev/null | tail -80 | cut -c1-600
echo "--- other stderr (last 10) ---"; grep -v 'export-lifecycle' "$WORK/driver-stderr.txt" 2>/dev/null | tail -10 | cut -c1-300
[ "$RC" = 0 ] || exit "$RC"
FILE="$(printf '%s\n' "$RESULT" | sed -n 's/^RESULT published path=\(.*\) bytes=[0-9]*$/\1/p')"
[ -n "$FILE" ] && [ -f "$FILE" ] || { echo "RESULT published line without a file: $FILE"; exit 5; }
python3 "$HERE/export_headless_driver_report.py" "$FILE" 73 2048 1280
