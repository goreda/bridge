#!/bin/bash
# stack90.sh: applies the returned patches in card order to a copy of snapshots/LATEST/gorav/Sources/GorAVSubtitles. Log: logs/apply.log
W=/tmp/work/in2-90/in2-90; R=/tmp/bridge-new/returns; cd $W; rm -rf stack; mkdir stack; cp base/*.swift stack/; : > logs/apply.log
cp $R/in2-65/EmbeddedCuePacket.swift stack/EmbeddedCuePacket.swift
echo "S0 prerequisite (not a patch): EmbeddedCuePacket.swift is not in the snapshot; copied from returns/in2-65 (sha256 $(sha256sum stack/EmbeddedCuePacket.swift | cut -c1-16))" | tee -a logs/apply.log
sed -n 1,33p $R/in2-69/FIXES.diff > logs/in2-69-SRT-hunks.diff
step() { name=$1; diff=$2; echo "=== $name  ($diff)" | tee -a logs/apply.log; ( cd stack; patch -p1 --no-backup-if-mismatch < $diff 2>&1 ) | tee -a $W/logs/apply.log; echo "exit=${PIPESTATUS[0]}" | tee -a $W/logs/apply.log; }
step "1 in2-67 (ASS R1, EmbeddedCuePacket R4)" $R/in2-67/FIXES.diff
step "2 in2-68 (ASS R2, R5, R6)" $R/in2-68/ASSParser.diff
step "3 in2-69 SRT hunks only (R7; base of in2-72; not on the card list)" $W/logs/in2-69-SRT-hunks.diff
step "4 in2-70 (ASS dup Text guard)" $R/in2-70/ASSParser.diff
step "5 in2-72 (SRT running counter)" $R/in2-72/SRTParser.diff
step "6 in2-74 (SRT invalid timing)" $R/in2-74/SRTParser.diff
step "7 in2-80 (SubtitlePlan, SubtitleController)" $R/in2-80/FIXES.diff
step "8 in2-83 (SubtitleSchedule sweep)" $R/in2-83/FIXES.diff
step "9 in2-86 (EmbeddedCuePacket counter)" $R/in2-86/FIXES.diff
