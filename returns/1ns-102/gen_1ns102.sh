#!/bin/sh
# gen_1ns102.sh: 3 s 440 Hz stereo master by script (no audio committed), mux 5 codecs into mkv.
FF=/opt/instinct/media/bin/ffmpeg
set -e
# stereo master: identical 440 Hz sine both channels, f32 48 kHz
$FF -v error -f lavfi -i "aevalsrc=sin(2*PI*440*t)|sin(2*PI*440*t):duration=3:sample_rate=48000" -f f32le -acodec pcm_f32le -y /tmp/rt102/master.f32
$FF -v error -f lavfi -i "aevalsrc=sin(2*PI*440*t)|sin(2*PI*440*t):duration=3:sample_rate=48000" -c:a aac          -b:a 128k -y /tmp/rt102/aac.mkv
$FF -v error -f lavfi -i "aevalsrc=sin(2*PI*440*t)|sin(2*PI*440*t):duration=3:sample_rate=48000" -c:a libmp3lame -b:a 128k -y /tmp/rt102/mp3.mkv
$FF -v error -f lavfi -i "aevalsrc=sin(2*PI*440*t)|sin(2*PI*440*t):duration=3:sample_rate=48000" -c:a libopus    -b:a 128k -y /tmp/rt102/opus.mkv
$FF -v error -f lavfi -i "aevalsrc=sin(2*PI*440*t)|sin(2*PI*440*t):duration=3:sample_rate=48000" -c:a ac3        -b:a 192k -y /tmp/rt102/ac3.mkv
$FF -v error -f lavfi -i "aevalsrc=sin(2*PI*440*t)|sin(2*PI*440*t):duration=3:sample_rate=48000" -c:a eac3       -b:a 192k -y /tmp/rt102/eac3.mkv
