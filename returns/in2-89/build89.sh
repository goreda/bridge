#!/bin/bash
# build89.sh <variant: before|h1|h2|h3|all> <swiftN>  -> /tmp/work/in2-89/bld/<variant>_<N>/ with prog_{tests89,gen85,gen88,probes81,cid89}
V=$1; N=$2; SW=/tmp/swift603/usr/bin/swiftc; W=/tmp/work/in2-89; A=$W/in2-89
D=$W/bld/${V}_$N; rm -rf $D; mkdir -p $D/src; cp /tmp/work/in2-77/stages/s3/*.swift $D/src/
case $V in before) ;; all) cp $A/after/VTTParser.swift $D/src/ ;; *) cp $A/hunks/VTTParser.$V.swift $D/src/VTTParser.swift ;; esac
$SW -swift-version $N -parse-as-library -module-name GorAVSubtitles -emit-module -emit-module-path $D/GorAVSubtitles.swiftmodule -wmo -O -c $D/src/*.swift -o $D/s.o </dev/null 2>&1 | grep error:
for p in tests89 gen85 gen88 probes81 cid89; do mkdir -p $D/p_$p; cp $A/$p.swift $D/p_$p/main.swift; $SW -swift-version $N -O -I $D $D/p_$p/main.swift $D/s.o -o $D/prog_$p </dev/null 2>&1 | grep error: ; done
echo built $V $N
