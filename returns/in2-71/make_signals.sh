#!/bin/sh
# Generates the test signals (no audio files are shipped): 6 s stereo 48 kHz, 440 Hz sine + seeded pink noise, then encoded per codec.
# Usage: make_signals.sh OUTDIR
set -e
O=${1:-/tmp/in2-71-sig}; mkdir -p "$O"
SRC="sine=frequency=440:duration=6:sample_rate=48000[a];anoisesrc=duration=6:seed=7:amplitude=0.2:color=pink:sample_rate=48000[b];[a][b]amix=inputs=2:normalize=0,aformat=channel_layouts=stereo[o]"
enc() { # name codec ext extra...
  n=$1; c=$2; e=$3; shift 3
  ffmpeg -v error -y -filter_complex "$SRC" -map "[o]" -c:a $c "$@" "$O/$n.$e"
}
enc aac_m4a    aac        m4a  -b:a 128k
enc aac_mka    aac        mka  -b:a 128k
enc aac_m4a_nopns aac m4a -b:a 128k -aac_pns 0
enc mp3        libmp3lame mp3  -b:a 128k
enc opus_ogg   libopus    ogg  -b:a 96k
enc opus_mka   libopus    mka  -b:a 96k
enc ac3        ac3        ac3  -b:a 192k
enc eac3       eac3       eac3 -b:a 192k
ls -l "$O"
