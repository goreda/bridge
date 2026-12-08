#!/bin/sh
# in2-77: builds module GorAVSubtitles per stage and the three programs, Swift 6 and 5. Stage dirs: s0 = originals (ASS 4c16b99f, SRT 49ab4d12, in2-65 EmbeddedCuePacket); s1 = in2-67 ASS + in2-69 SRT + in2-67 EmbeddedCuePacket; s2 = in2-68 ASS + in2-72 SRT; s3 = in2-70 ASS + in2-74 SRT (the stack).
SW=/tmp/swift603/usr/bin/swiftc
cd /tmp/work/in2-77
for s in 0 1 2 3; do for N in 6 5; do
  d=b/s${s}_$N; mkdir -p $d
  $SW -swift-version $N -parse-as-library -module-name GorAVSubtitles -emit-module -emit-module-path $d/GorAVSubtitles.swiftmodule -wmo -O -c stages/s$s/*.swift -o $d/s.o 2>&1 | grep error
  for p in gen_fuzz:in2-77/gen_fuzz.swift probes:in2-77/probes_in2-66.swift diff1536:in2-77/differential_in2-67.swift; do
    n=${p%%:*}; f=${p#*:}
    $SW -swift-version $N -O -I $d $f $d/s.o -o $d/$n 2>&1 | grep error
  done
done; done
ls b/*/ | head -40
