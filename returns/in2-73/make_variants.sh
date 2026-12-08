#!/bin/sh
# in2-73: signal and length swap, direct-to-mkv, mp3 and ac3 only. sine6 = the 1ns-102 sine for 6 s; noise3 = the in2-71 sine+noise for 3 s.
set -e
O=${1:-/tmp/in2-73-var}; mkdir -p "$O"
S="aevalsrc=sin(2*PI*440*t)|sin(2*PI*440*t):duration=6:sample_rate=48000"
N="sine=frequency=440:duration=3:sample_rate=48000[a];anoisesrc=duration=3:seed=7:amplitude=0.2:color=pink:sample_rate=48000[b];[a][b]amix=inputs=2:normalize=0,aformat=channel_layouts=stereo[o]"
ffmpeg -v error -y -f lavfi -i "$S" -c:a libmp3lame -b:a 128k "$O/sine6_mp3.mkv"
ffmpeg -v error -y -f lavfi -i "$S" -c:a ac3 -b:a 192k "$O/sine6_ac3.mkv"
ffmpeg -v error -y -filter_complex "$N" -map "[o]" -c:a libmp3lame -b:a 128k "$O/noise3_mp3.mkv"
ffmpeg -v error -y -filter_complex "$N" -map "[o]" -c:a ac3 -b:a 192k "$O/noise3_ac3.mkv"
