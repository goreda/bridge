#!/bin/bash
# buildprog.sh P M N [edited] : builds test program P against module M in Swift N into prog/P_M_N (or prog/P_M_N_ed with the edited copy)
P=$1; M=$2; N=$3; ED=$4; W=/tmp/work/in2-95/in2-95; D=$W/prog/${P}_${M}_$N$ED; rm -rf $D; mkdir -p $D $W/logs
case $P in
 srt) F="$W/tests/SRTTests.swift";; ass) F="$W/tests/ASSTests.swift";; track) F="$W/tests/SubtitleTrackTests.swift";;
 ctl) F="$W/tests/SubtitleControllerTests.swift";; plan) F="$W/tests/SubtitlePlanTests.swift";;
 vtt) F="$W/tests/vtt/main.swift";; cue) F="$W/tests/cue-output/main.swift";;
esac
if [ -n "$ED" ]; then F=$W/edited/$P/$(basename $F); fi
FILES="$F"; [ $P = cue ] && { if [ -n "$ED" ]; then FILES="$W/edited/cue/main.swift $W/edited/cue/CueBatchFixtureRows.swift $W/edited/cue/SidecarFixtureRows.swift"; else FILES="$F $W/tests/cue-output/CueBatchFixtureRows.swift $W/tests/cue-output/SidecarFixtureRows.swift"; fi; }
FL=""; case $P in srt|ass|track|plan) FL="-parse-as-library";; esac
INC="-I $W/bld/${M}_$N"; [ $P = cue ] && INC="$INC -I $W/bld/stub$N"; X=""; [ $P = cue ] && X="$W/bld/stub$N/stub.o"
if /tmp/swift603/usr/bin/swiftc -swift-version $N -O $FL $INC $FILES $W/bld/${M}_$N/s.o $X -o $D/prog > $W/logs/build-$P-$M-s$N$ED.txt 2>&1; then echo "BUILD_OK $P $M s$N$ED"; else echo "BUILD_FAIL $P $M s$N$ED: $(grep -m1 error: $W/logs/build-$P-$M-s$N$ED.txt | cut -c1-170)"; fi
