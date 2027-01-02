#!/usr/bin/env bash
# The card's own acceptance, runnable without kni: both arms named, the three requirements present,
# and the red the gate must catch named with the commit it was measured at.
set -u
D=$(cd "$(dirname "$0")" && pwd)
arms=$(awk '/^## Arms/{f=1;next} /^## /{f=0} f&&/^[0-9]\. /{c++} END{print c+0}' "$D/TASK.md")
reqs=$(awk '/^## What the gate must be/{f=1;next} /^## /{f=0} f&&/^[0-9]\. /{c++} END{print c+0}' "$D/TASK.md")
red=$(grep -c '714cb5157' "$D/files/measured-at.txt")
names=$(grep -c 'prepush: tests=' "$D/TASK.md")
if [ "$arms" = "2" ] && [ "$reqs" = "3" ] && [ "$red" -ge 1 ] && [ "$names" -ge 1 ]; then
  echo "PUSH_GATE_CARD arms=2 requirements=3 red_named=1 names_line=1 files=$(ls "$D/files" | wc -l | tr -d ' ')"
  exit 0
fi
echo "PUSH_GATE_CARD_FAILED arms=$arms requirements=$reqs red_named=$red names_line=$names"
exit 1
