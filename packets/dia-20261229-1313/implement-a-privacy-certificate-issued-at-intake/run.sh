#!/bin/bash
# The desk's own measurement of the tree as it stands. This card asks for work that is not here yet, so every arm
# measures an ABSENCE and passes when the absence is real. An arm that fails means the tree already carries part of
# the card, and the card's claim about the base is then out of date - not that the work is done.
set -uo pipefail
cd "$(dirname "$0")" || exit 1
root=$(git rev-parse --show-toplevel 2>/dev/null) || { echo "RUN_NO_TREE not inside a git worktree"; exit 2; }
fails=0; checks=0
chk() { checks=$((checks+1)); if [ "$1" -eq 0 ]; then echo "CHECK $2 PASS $3"; else echo "CHECK $2 FAIL $3"; fails=$((fails+1)); fi; }

# arm 1: the certificate file is not in the tree
[ -f "$root/docs/bridge/PRIVACY-CERTIFICATES.tsv" ]; present=$?
chk $(( present == 1 ? 0 : 1 )) certificate-file-absent "path=docs/bridge/PRIVACY-CERTIFICATES.tsv present=$([ $present -eq 0 ] && echo yes || echo no)"

# arm 2: no file under tools/ carries a certificate mode (the manifest hash name, or a certificate row writer)
hits=$(grep -rlE 'manifest_sha256|PRIVACY-CERTIFICATES' "$root/tools" 2>/dev/null | wc -l | tr -d ' ')
chk $(( hits == 0 ? 0 : 1 )) no-certificate-mode-in-tools "files_matching=$hits"

# arm 3: intake asks the structure question and only that
asks=$(grep -c -- '--incoming' "$root/tools/mirror-return.sh" 2>/dev/null || true)
cert=$(grep -cE 'certificate|--certify|PRIVACY-CERTIFICATES' "$root/tools/mirror-return.sh" 2>/dev/null || true)
chk $(( asks >= 1 && cert == 0 ? 0 : 1 )) intake-asks-structure-only "incoming_calls=$asks certificate_calls=$cert"

# arm 4: the landing assertion's proof file does not exist yet
[ -f "$root/tools/test-check-bridge-privacy-certificate.py" ]; proof=$?
chk $(( proof == 1 ? 0 : 1 )) landing-proof-absent "path=tools/test-check-bridge-privacy-certificate.py present=$([ $proof -eq 0 ] && echo yes || echo no)"

echo "RUN_SUMMARY checks=$checks fails=$fails"
[ "$fails" -eq 0 ] || exit 1
