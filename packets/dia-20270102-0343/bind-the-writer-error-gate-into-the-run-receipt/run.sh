#!/usr/bin/env bash
# The card's own acceptance, runnable without the engine: it checks the card text carries both arms,
# names the producer and its landing, and claims no payload file the packet does not carry.
set -u
D=$(cd "$(dirname "$0")" && pwd)
arms=$(awk '/^## Arms/{f=1;next} /^## /{f=0} f&&/^[0-9]\. /{c++} END{print c+0}' "$D/TASK.md")
acc=$(grep -c '^The run.s receipt carries the gate line' "$D/TASK.md")
prod=$(grep -c 'written_vs_otf' "$D/TASK.md")
files=$(ls "$D/files" | wc -l | tr -d ' ')
claimed=$(grep -c '^files/' "$D/TASK.md")
if [ "$arms" = "2" ] && [ "$acc" = "1" ] && [ "$prod" -ge 2 ] && [ "$claimed" = "0" ]; then
  echo "WRITER_ERROR_BINDING arms=2 acceptance=1 producer_named=1 files=$files"
  exit 0
fi
echo "WRITER_ERROR_BINDING_FAILED arms=$arms acceptance=$acc producer_named=$prod files=$files claimed=$claimed"
exit 1
