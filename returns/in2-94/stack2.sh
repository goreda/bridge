#!/bin/bash
# stack2.sh: in2-89, in2-91, in2-92 hunks applied in that order on the in2-90 stack (returns/in2-90 stack/ files). Log logs/apply.log
W=/tmp/work/in2-94/in2-94; R=/tmp/bridge-new/returns; cd $W; rm -rf base2 stack2; mkdir base2 stack2; cp $R/in2-90/stack/*.swift base2/
cp base2/*.swift stack2/; : > logs/apply.log
step() { echo "=== $1 ($2)" | tee -a logs/apply.log; ( cd stack2; patch -p1 --no-backup-if-mismatch < $2 2>&1 ) | tee -a $W/logs/apply.log; echo "exit=${PIPESTATUS[0]}" | tee -a $W/logs/apply.log; }
step "1 in2-89 VTT 3 hunks" $R/in2-89/FIXES.diff
step "2 in2-91 sweep edge cases (Int.max guard, issueCount)" $R/in2-91/FIXES.diff
step "3 in2-92 lines:0" $R/in2-92/FIXES-92.diff
