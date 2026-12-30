#!/bin/bash
# Read the live packet's own text and answer three questions about it. The packet is named here because a reader needs to
# know which bytes were read, and the answers are printed with the line each rests on.
set -uo pipefail
here="$(cd "$(dirname "$0")" && pwd)"
repo="$(cd "$here/../../.." && pwd)"
pkt="$repo/packets/dia-20261230-1258/implement-the-sub-file-paths-reader-is-called"
[ -f "$pkt/TASK.md" ] || { echo "TASK_RECUT_NO_PACKET $pkt - this run measured nothing and says so"; exit 3; }
block=$(sed -n '3p' "$pkt/TASK.md")
acc_start=$(grep -n '^## Acceptance' "$pkt/TASK.md" | head -1 | cut -d: -f1)
acc=""; [ -n "${acc_start:-}" ] && acc=$(sed -n "${acc_start},\$p" "$pkt/TASK.md")
own_dir=no
printf '%s\n' "$acc" | grep -q 'packets/dia-20261230-1258' && own_dir=yes
early=absent
printf '%s\n' "$block" | grep -q 'corrected at 11:25' && early=present
cut_named=no
printf '%s\n' "$block" | grep -q 'Block dia-20261230-1258' && cut_named=yes
echo "TASK_RECUT block_names_own_cut=$cut_named acceptance_names_own_directory=$own_dir copied_timestamp=$early"
echo "detail: block_line=$block"
[ "$cut_named" = yes ] && [ "$own_dir" = yes ] && [ "$early" = absent ] || {
    echo "TASK_RECUT_RED block_names_own_cut=$cut_named acceptance_names_own_directory=$own_dir copied_timestamp=$early - the live packet still carries a copied defect"
    exit 1; }
echo "TASK_RECUT_OK block_names_own_cut=yes acceptance_names_own_directory=yes copied_timestamp=absent"
