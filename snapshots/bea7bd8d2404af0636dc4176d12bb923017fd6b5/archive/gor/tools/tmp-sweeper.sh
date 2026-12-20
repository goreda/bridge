#!/bin/bash
# Sweep the temp root for this project's own leftovers, and nothing else.
#
# Why: the owner found AV_PTS verdict files and fixture logs sitting in /tmp after a run (2026-12-19 02:30).
# His standing rule (01:46-01:48, docs/SYSTEM.md) is one scratch root per account, one subdirectory per run
# inside it, removed when the run ends, and nothing outside it. The root is per user since 2026-12-19 03:08
# (/tmp/gorci-$USER, with /tmp/gorci used only when this account can write in it), because a root created by
# one account made the other account's build abort on Permission denied. A rule in a document did not stop
# the writing, so this sweeper measures and clears what the runs leave, and writes a line per sweep.
#
# What it deletes: regular files and directories directly in the temp root whose names match OUR patterns
# and whose mtime is older than --age seconds (default 900, so a live run is never touched), plus stale
# run directories under /tmp/gorci/ and /tmp/gorci-*/ older than the same age. A scratch root directory is
# never removed, only what a run left inside it. Everything else is left exactly as it is: another
# application's temp file is not ours to delete.
#
# Usage: tmp-sweeper.sh [--root DIR] [--age SECONDS] [--dry-run]
# Output: one SWEEP line, one REMOVED line per item with its size, and one SWEEP_END line with the totals.
set -uo pipefail

root=/tmp
age=900
dry=0
while [ "$#" -gt 0 ]; do
  case "$1" in
    --root) root="${2:?--root needs a directory}"; shift 2 ;;
    --age) age="${2:?--age needs seconds}"; shift 2 ;;
    --dry-run) dry=1; shift ;;
    *) echo "usage: tmp-sweeper.sh [--root DIR] [--age SECONDS] [--dry-run]" >&2; exit 2 ;;
  esac
done
case "$age" in ''|*[!0-9]*) echo "age must be whole seconds" >&2; exit 2 ;; esac
[ -d "$root" ] || { echo "root $root is not a directory" >&2; exit 2; }

now=$(date +%s)
stamp=$(date -u +%Y-%m-%dT%H:%M:%SZ)
scanned=0
matched=0
removed=0
removed_bytes=0
kept_young=0

# Our own names only. A pattern that could match another application's file does not belong here.
matches() {
  case "$1" in
    gor_diag.log|gor_direct.log|gor_*.txt|gor-*|gorci-*) return 0 ;;
    export-case-*|exportcase-*|export_mpv_*|export-mpv-*) return 0 ;;
    level1-*.txt|level1_*.txt|pc-devices|pc-devices.txt|pc-devices.swift) return 0 ;;
    av_pts_*|AV_PTS*|av-pts-*) return 0 ;;
    *) return 1 ;;
  esac
}

# BSD stat on the runner, GNU stat anywhere else: both are asked, and a value that is not a number is
# treated as unknown rather than fed to arithmetic (GNU's `stat -f` prints a file-system report, and reading
# a word out of it as a number is how this broke the first time).
mtime_of() {
  local m
  m=$(stat -f '%m' "$1" 2>/dev/null) || m=$(stat -c '%Y' "$1" 2>/dev/null) || m=""
  case "$m" in ''|*[!0-9]*) echo 0 ;; *) echo "$m" ;; esac
}

size_of() {
  local s
  if [ -d "$1" ]; then
    du -sk "$1" 2>/dev/null | awk '{print $1 * 1024}'
    return 0
  fi
  s=$(stat -f '%z' "$1" 2>/dev/null) || s=$(stat -c '%s' "$1" 2>/dev/null) || s=""
  case "$s" in ''|*[!0-9]*) echo 0 ;; *) echo "$s" ;; esac
}

sweep_one() {
  local path="$1" mtime bytes
  mtime=$(mtime_of "$path")
  [ "$mtime" = 0 ] && mtime=$now
  if [ $(( now - mtime )) -lt "$age" ]; then
    kept_young=$((kept_young + 1))
    return 0
  fi
  matched=$((matched + 1))
  bytes=$(size_of "$path")
  if [ "$dry" = 1 ]; then
    echo "REMOVED (dry-run) path=$path bytes=$bytes"
    return 0
  fi
  if rm -rf -- "$path"; then
    removed=$((removed + 1))
    removed_bytes=$((removed_bytes + bytes))
    echo "REMOVED path=$path bytes=$bytes"
  else
    echo "KEPT could-not-remove path=$path bytes=$bytes"
  fi
}

echo "SWEEP at=$stamp root=$root age=${age}s dry_run=$dry user=$(id -un)"
for path in "$root"/* "$root"/.[!.]*; do
  [ -e "$path" ] || [ -L "$path" ] || continue
  scanned=$((scanned + 1))
  name=$(basename "$path")
  # The scratch root itself is never removed here: its run directories are swept below, by age.
  case "$path" in "$root"/gorci|"$root"/gorci-*) continue ;; esac
  matches "$name" && sweep_one "$path"
done
# Stale run directories inside each scratch root, by the same age rule.
for path in "$root"/gorci/run-* "$root"/gorci/gor-* "$root"/gorci-*/run-* "$root"/gorci-*/gor-*; do
  [ -e "$path" ] || continue
  scanned=$((scanned + 1))
  sweep_one "$path"
done
echo "SWEEP_END at=$stamp scanned=$scanned matched=$matched removed=$removed bytes=$removed_bytes kept_young=$kept_young"
