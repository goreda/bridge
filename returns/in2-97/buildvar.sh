#!/bin/bash
# buildvar.sh V N : V in A NB OB OC NBOB NBOC; builds bld/V_N and probe prog
V=$1; N=$2; W=/tmp/work/in2-97/in2-97; S=$W/s/$V; rm -rf $S; mkdir -p $S; cp $W/base/*.swift $S/; [ $V != A ] && cp $W/after/$V/VTTParser.swift $S/
D=$W/bld/${V}_$N; rm -rf $D; mkdir -p $D
/tmp/swift603/usr/bin/swiftc -swift-version $N -parse-as-library -module-name GorAVSubtitles -emit-module -emit-module-path $D/GorAVSubtitles.swiftmodule -wmo -O -c $S/*.swift -o $D/s.o 2>&1 | grep -m3 error:
/tmp/swift603/usr/bin/swiftc -swift-version $N -O -I $D $W/probe97.swift $D/s.o -o $D/probe 2>&1 | grep -m3 error:
mkdir -p $W/out; $D/probe $W/probes > $W/out/probe-$V-swift$N.txt && echo "ok $V s$N $(wc -l < $W/out/probe-$V-swift$N.txt)"
