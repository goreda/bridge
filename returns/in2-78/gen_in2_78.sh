#!/bin/sh
# in2-78: same signal and encoders as in2-75 (gen_in2_75.sh), 6 s mkv only: ac3 eac3 mp3 opus. Usage: gen_in2_78.sh OUTDIR
set -e
O=${1:-sig}; mkdir -p "$O"; D=6
SRC="sine=frequency=440:duration=$D:sample_rate=48000[a];anoisesrc=duration=$D:seed=7:amplitude=0.2:color=pink:sample_rate=48000[b];[a][b]amix=inputs=2:normalize=0,aformat=channel_layouts=stereo[o]"
enc() { n=$1; shift; ffmpeg -v error -y -filter_complex "$SRC" -map "[o]" "$@" "$O/${n}_6s_orig.mkv"; }
enc mp3  -c:a libmp3lame -b:a 128k
enc ac3  -c:a ac3 -b:a 192k
enc eac3 -c:a eac3 -b:a 192k
enc opus -c:a libopus -b:a 96k
