#!/bin/bash
# buildmod.sh M N : builds module GorAVSubtitles from src/M into bld/M_N
M=$1; N=$2; D=/tmp/work/in2-95/in2-95/bld/${M}_$N; rm -rf $D; mkdir -p $D; /tmp/swift603/usr/bin/swiftc -swift-version $N -parse-as-library -module-name GorAVSubtitles -emit-module -emit-module-path $D/GorAVSubtitles.swiftmodule -wmo -O -c /tmp/work/in2-95/in2-95/src/$M/*.swift -o $D/s.o 2>&1 | grep -m3 error: ; ls $D/s.o >/dev/null && echo "built $M s$N"
