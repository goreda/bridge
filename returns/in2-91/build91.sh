#!/bin/bash
# build91.sh <variant: before|h1|h2|all> <swiftN> -> /tmp/work/in2-91/bld/<v>_<N>
V=$1; N=$2; SW=/tmp/swift603/usr/bin/swiftc; W=/tmp/work/in2-91; A=$W/in2-91
D=$W/bld/${V}_$N; rm -rf $D; mkdir -p $D/src; cp /tmp/work/in2-83/bld/after_6/src/*.swift $D/src/
case $V in before) ;; all) cp $A/after/SubtitleSchedule.swift $D/src/ ;; *) cp $A/hunks/SubtitleSchedule.$V.swift $D/src/SubtitleSchedule.swift ;; esac
$SW -swift-version $N -parse-as-library -module-name GorAVSubtitles -emit-module -emit-module-path $D/GorAVSubtitles.swiftmodule -wmo -O -c $D/src/*.swift -o $D/s.o </dev/null 2>&1 | grep error:
F=""; [ $V = h2 ] || [ $V = all ] && F="-DCOUNT"
mkdir -p $D/p_probes91 && cp $A/probes91.swift $D/p_probes91/main.swift && $SW -swift-version $N -O $F -I $D $D/p_probes91/main.swift $D/s.o -o $D/prog_probes91 </dev/null 2>&1 | grep error:
if [ $V = all ]; then for p in diff91 tests83; do mkdir -p $D/p_$p; cp $A/$p.swift $D/p_$p/main.swift; $SW -swift-version $N -O -I $D $D/p_$p/main.swift $D/s.o -o $D/prog_$p </dev/null 2>&1 | grep error:; done; fi
echo built $V $N
