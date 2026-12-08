#!/bin/sh
# in2-73: container variable. Stream-copy (no re-encode) the SAME packets into another container.
#  in2-71 set (6 s, sine + noise, /tmp/in2-71-sig from make_signals.sh): native -> mkv
#  1ns-102 set (3 s, sine, /tmp/rt102 from gen_1ns102.sh, mkv): mkv -> native (mp3, ac3, eac3, ogg-opus, m4a-aac)
set -e
FF=ffmpeg
O=/tmp/in2-73-sig; mkdir -p $O
for f in aac_m4a aac_mka mp3 opus_ogg opus_mka ac3 eac3; do
  src=$(ls /tmp/in2-71-sig/$f.* | head -1)
  $FF -v error -y -i "$src" -c:a copy "$O/s71_$f.mkv"
done
$FF -v error -y -i /tmp/rt102/mp3.mkv  -c:a copy "$O/s102_mp3.mp3"
$FF -v error -y -i /tmp/rt102/ac3.mkv  -c:a copy "$O/s102_ac3.ac3"
$FF -v error -y -i /tmp/rt102/eac3.mkv -c:a copy "$O/s102_eac3.eac3"
$FF -v error -y -i /tmp/rt102/opus.mkv -c:a copy "$O/s102_opus.ogg"
$FF -v error -y -i /tmp/rt102/aac.mkv  -c:a copy "$O/s102_aac.m4a"
for c in aac mp3 opus ac3 eac3; do cp /tmp/rt102/$c.mkv "$O/s102_$c.mkv"; done
# in2-71 native files, as generated
for f in /tmp/in2-71-sig/*; do b=$(basename "$f"); case $b in *nopns*) ;; *) cp "$f" "$O/s71_$b";; esac; done
ls -l $O
# control: remux an encoder-written mkv into mkv again (does initial_padding survive a stream copy?)
$FF -v error -y -i /tmp/rt102/mp3.mkv -c:a copy "$O/s102r_mp3.mkv"
