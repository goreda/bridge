#!/bin/sh
# in2-75: encoder-written files, straight from the encoder (no remux). Signal = in2-71 signal (sine + seeded pink noise) at 3 s and 6 s.
# mkv: mp3 ac3 eac3 opus aac; m4a: aac alac; ogg: opus. Usage: gen_in2_75.sh OUTDIR
set -e
O=${1:-/tmp/in2-75-sig}; mkdir -p "$O"
for D in 3 6; do
  SRC="sine=frequency=440:duration=$D:sample_rate=48000[a];anoisesrc=duration=$D:seed=7:amplitude=0.2:color=pink:sample_rate=48000[b];[a][b]amix=inputs=2:normalize=0,aformat=channel_layouts=stereo[o]"
  enc() { n=$1; ext=$2; shift 2; ffmpeg -v error -y -filter_complex "$SRC" -map "[o]" "$@" "$O/${n}_${D}s.$ext"; }
  enc mp3  mkv -c:a libmp3lame -b:a 128k
  enc ac3  mkv -c:a ac3 -b:a 192k
  enc eac3 mkv -c:a eac3 -b:a 192k
  enc opus mkv -c:a libopus -b:a 96k
  enc aac  mkv -c:a aac -b:a 128k
  enc aac  m4a -c:a aac -b:a 128k
  enc alac m4a -c:a alac
  enc opus ogg -c:a libopus -b:a 96k
done
ls -l "$O"
