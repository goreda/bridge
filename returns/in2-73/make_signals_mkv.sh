#!/bin/sh
# in2-73: the in2-71 signal (6 s sine + seeded pink noise) encoded DIRECTLY into matroska (not remuxed), so only the container differs from make_signals.sh.
set -e
O=${1:-/tmp/in2-73-sig}; mkdir -p "$O"
SRC="sine=frequency=440:duration=6:sample_rate=48000[a];anoisesrc=duration=6:seed=7:amplitude=0.2:color=pink:sample_rate=48000[b];[a][b]amix=inputs=2:normalize=0,aformat=channel_layouts=stereo[o]"
enc() { n=$1; c=$2; shift 2; ffmpeg -v error -y -filter_complex "$SRC" -map "[o]" -c:a $c "$@" "$O/s71d_$n.mkv"; }
enc aac  aac        -b:a 128k
enc mp3  libmp3lame -b:a 128k
enc opus libopus    -b:a 96k
enc ac3  ac3        -b:a 192k
enc eac3 eac3       -b:a 192k
