#!/bin/bash
# Which files does each gate in the push stack read? The gate list comes from the push script, and the reads come from
# strace - a gate's own claim about what it measures is not evidence of what it opened.
set -uo pipefail
here="$(cd "$(dirname "$0")" && pwd)"
repo="$(cd "$here/../../.." && pwd)"
prepush="$repo/tools/bridge-prepush.sh"
command -v strace >/dev/null || { echo "GATE_FILES_NO_STRACE - no strace here, so this run measured nothing and says so"; exit 3; }
[ -f "$prepush" ] || { echo "GATE_FILES_NO_PREPUSH $prepush - this run measured nothing and says so"; exit 3; }
work=$(mktemp -d)
mapfile -t scripts < <(grep -oE 'python3 tools/[A-Za-z0-9._-]+\.py' "$prepush" | sed 's|python3 tools/||' | sort -u)
gates=0; timed_out=0; start=$(date +%s)
for s in "${scripts[@]}"; do
    [ -f "$repo/tools/$s" ] || continue
    gates=$((gates+1))
    ( cd "$repo" && timeout 30 strace -f -e trace=%file -o "$work/$s.log" python3 "tools/$s" >/dev/null 2>&1 ); rc=$?
    [ "$rc" = 124 ] && timed_out=$((timed_out+1))
    awk -v repo="$repo" -v gate="$s" '
        {
          for (i = 2; i <= NF; i++) {
            p = $i; gsub(/"/, "", p); sub(/,$/, "", p);
            if (index(p, repo "/") == 1) {
              rel = substr(p, length(repo) + 2);
              if (rel !~ /^\.git\// && rel != "") print rel "\t" gate;
            }
          }
        }' "$work/$s.log" >> "$work/reads.tsv" 2>/dev/null
done
paths=$(cut -f1 "$work/reads.tsv" 2>/dev/null | sort -u | wc -l)
shared=0; shared_names=""
while read -r p n; do
    [ "$n" -ge 3 ] || continue
    shared=$((shared+1))
    names=$(awk -F'\t' -v p="$p" '$1==p{print $2}' "$work/reads.tsv" | sort -u | paste -sd, -)
    echo "GATE_SHARED_FILE path=$p gates=$n names=$names"
    shared_names="$shared_names $p:$n"
done < <(cut -f1 "$work/reads.tsv" 2>/dev/null | sort | uniq -c | awk '{print $2, $1}')
seconds=$(( $(date +%s) - start ))
echo "GATE_STACK_FILES gates=$gates distinct_scripts=${#scripts[@]} paths_read=$paths shared_paths=$shared timed_out=$timed_out push_seconds=$seconds"
rm -rf "$work"
[ "$timed_out" -eq 0 ] || { echo "GATE_STACK_FILES_RED timed_out=$timed_out - a gate that timed out measured nothing"; exit 1; }
echo "GATE_STACK_FILES_OK gates=$gates paths_read=$paths shared_paths=$shared push_seconds=$seconds"
