#!/bin/bash
# usage: run87.sh <swiftN> <impl> ; each run: ulimit -v 800000 (KB), timeout 60 s. A killed or failed run prints a line with the exit code.
N=$1; IMPL=$2
for sh in zerolen inverted invfail nested nan alt k140fail k200fail k1000fail kn2fail late140fail zerosame allovl disjoint; do
 for n in 10000 40000 100000; do
  out=$( ( ulimit -v 800000; timeout 60 ./t87_s$N $sh $n $IMPL ) 2>&1 | tail -1 ); rc=$?
  case "$out" in "$sh|"*) echo "$out";; *) echo "$sh|$IMPL|$n|NO RESULT (killed, timeout or allocation failure): $(echo $out | cut -c1-90)";; esac
 done
done
