#!/bin/bash
# prog.sh MODULE : builds and runs every program against bld/MODULE_6 (Swift 6, edited copies from in2-95/in2-103 for Swift 6), outputs in out/MODULE/
M=$1; W=/tmp/work/in2-107/w; S=/tmp/swift603/usr/bin/swiftc; O=$W/out/$M; mkdir -p $O $W/pb/$M
INC="-I $W/bld/${M}_6"; OBJ="$W/bld/${M}_6/s.o"
b() { # name flags files...
  n=$1; fl=$2; shift 2; if grep -qs "^exit" $O/run-$n.txt || grep -qs BUILD_FAIL $O/status-$n.txt; then return; fi
  if $S -swift-version 6 -O $fl $INC "$@" $OBJ $EXTRA -o $W/pb/$M/$n > $O/build-$n.txt 2>&1; then echo BUILD_OK > $O/status-$n.txt; (cd $W && timeout 100 $W/pb/$M/$n > $O/run-$n.txt 2>&1; echo "exit $?" >> $O/run-$n.txt); else echo BUILD_FAIL > $O/status-$n.txt; fi
}
E=$W/edited; T=$W/tests
b srt -parse-as-library $E/srt/SRTTests.swift
b ass -parse-as-library $E/ass/ASSTests.swift
b track -parse-as-library $E/track/SubtitleTrackTests.swift
b ctl "" $E/ctl/SubtitleControllerTests.swift
b plan -parse-as-library $E/plan/SubtitlePlanTests.swift
b vtt "" $E/vtt/main.swift
EXTRA="$W/bld/stub6/stub.o"; INC="$INC -I $W/bld/stub6"
b cue "" $E/cue/main.swift $E/cue/CueBatchFixtureRows.swift $E/cue/SidecarFixtureRows.swift
EXTRA=""; INC="-I $W/bld/${M}_6"
b t89 "" $W/tests89.swift
b t83 "" $W/tests83.swift
b ids "" $W/ids.swift
b p110 "" $W/p110.swift
b p118 "" $W/p118.swift
