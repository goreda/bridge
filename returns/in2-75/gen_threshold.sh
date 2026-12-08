#!/bin/sh
# in2-75 (b): same encoder-written ac3-in-mkv at several lengths, to see where the Cues count (and the landing of seek(0)) changes. Usage: gen_threshold.sh OUTDIR
set -e
O=${1:-/tmp/in2-75-thr}; mkdir -p "$O"
for D in 2 4 4.9 5.1 6 11; do
  SRC="sine=frequency=440:duration=$D:sample_rate=48000[a];anoisesrc=duration=$D:seed=7:amplitude=0.2:color=pink:sample_rate=48000[b];[a][b]amix=inputs=2:normalize=0,aformat=channel_layouts=stereo[o]"
  ffmpeg -v error -y -filter_complex "$SRC" -map "[o]" -c:a ac3 -b:a 192k "$O/ac3_${D}s.mkv"
done
