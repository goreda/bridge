#!/bin/bash
# gorav warning budget + ffmpeg archive readback.
#
# One receipt step, no arguments beyond the two paths the receipt already knows:
#   gorav-warning-budget.sh <provider-root-or-ffmpeg-dir> <build-log>
# The first argument may be the provider root (archive/gor/.build/gorav-provider), in
# which case the newest <key>/ffmpeg-7.1 under it is used, or the ffmpeg directory itself.
#
# It prints labelled lines the receipt carries verbatim:
#   AR_MEMBERS libavcodec.a total=<n> dup=<k> parser.o=<c>
#   AR_MEMBERS libswscale.a total=<n> dup=<k> hscale.o=<c>
#   WARNINGS count=<n> source=<build-log>
#   WARNINGS baseline=<n|absent> status=<ok|exceeds|unset>
#
# The archive lines answer one question that no build log can: whether the duplicate
# debug-map objects come from the same object appearing twice inside ONE archive
# (dup > 0), or from the same libraries being linked twice (dup = 0 and the link line
# repeats them). parser.o and hscale.o are counted by name because those are the two
# members the owner's log named.
#
# The warning count is the receipt's own number: every line of the build log that
# contains "warning:", counted once, no dedup, no exclusion list. The baseline is a
# committed number; until it exists the status is "unset" and the exit stays 0, so the
# first receipt after a batch can produce the number that then becomes the baseline.
# Exit 1 only when the count exceeds a set baseline.
#
# Record of a false delivery, kept here because this file is what the card owns: on 2026-12-15 at 15:52 +03 this
# budget was reported delivered and independently verified with cold_start and build_units lines. At 21:15 the
# same evening neither name existed anywhere in the tree or in git history, and the WARN line carried no card
# field at all. The verification must name the artefact it read; a claim without the file it was checked in is
# not a verification.
set -u

ARG="${1:-}"
LOG="${2:-}"
FF="$ARG"
if [ -n "$ARG" ] && [ ! -f "$ARG/lib/libavcodec.a" ]; then
    cand=$(ls -1d "$ARG"/*/ffmpeg-* 2>/dev/null | sort | tail -1)
    [ -n "$cand" ] && FF="$cand"
fi
# The accepted classes: every warning class this tree has today, written down once. A class is the
# warning message with its symbols replaced by 'X' and its numbers by 'N', so a moved line or a renamed
# local does not create a new class. counted_classes is what is left after the accepted list, so a NEW
# class is counted and a known one is not; the list only grows by an edit here, on purpose.
ACCEPTED=$(cat <<'ACCEPTED_CLASSES'
'X' was deprecated in macOS N: OpenGL API deprecated. (Define GL_SILENCE_DEPRECATION to silence these warnings)
'X' was deprecated in macOS N: Use load(.canProvideSampleCursors) instead
'X' was deprecated in macOS N: Use load(.duration) instead
'X' was deprecated in macOS N: Use load(.formatDescriptions) instead
'X' was deprecated in macOS N: Use load(.minFrameDuration) instead
'X' was deprecated in macOS N: Use load(.naturalSize) instead
'X' was deprecated in macOS N: Use load(.nominalFrameRate) instead
'X' was deprecated in macOS N: Use load(.preferredTransform) instead
'X' was deprecated in macOS N: Use load(.timeRange) instead
'X' was deprecated in macOS N: Use loadTracks(withMediaType:) instead
call to method 'X' in closure requires explicit use of 'X' to make capture semantics explicit; this is an error in the Swift N language mode
conditional cast from 'X' to 'X' always succeeds
conditional downcast from 'X' to 'X' is equivalent to an implicit conversion to an optional 'X'
immutable value 'X' was never used; consider replacing with 'X' or removing it
implicit capture of 'X' requires that 'X' (aka 'X') conforms to 'X'; this is an error in the Swift N language mode
no 'X' operations occur within 'X' expression
no calls to throwing functions occur within 'X' expression
reference to property 'X' in closure requires explicit use of 'X' to make capture semantics explicit; this is an error in the Swift N language mode
variable 'X' was never mutated; consider changing to 'X' constant
ACCEPTED_CLASSES
)
BASE_FILE="$(dirname "$0")/gorav-warning-baseline.txt"

fail() { echo "WARNINGS-BUDGET ERROR $*"; exit 2; }

echo "AR_PREFIX ${FF:-<none>}"
for lib in libavcodec.a libswscale.a; do
    a="$FF/lib/$lib"
    if [ -z "$FF" ] || [ ! -f "$a" ]; then
        echo "AR_MEMBERS $lib total=absent dup=absent member=absent"
        continue
    fi
    total=$(ar t "$a" 2>/dev/null | wc -l | tr -d ' ')
    dup=$(ar t "$a" 2>/dev/null | sort | uniq -d | wc -l | tr -d ' ')
    case "$lib" in
        libavcodec.a) member=parser.o ;;
        *)            member=hscale.o ;;
    esac
    count=$(ar t "$a" 2>/dev/null | grep -c "^${member}\$")
    echo "AR_MEMBERS $lib total=$total dup=$dup ${member}=$count"
done

if [ -z "$LOG" ] || [ ! -f "$LOG" ]; then
    fail "no build log given"
fi
if [ ! -s "$LOG" ]; then
    fail "build log is empty: $LOG"
fi
n=$(grep -c 'warning:' "$LOG")
# The raw count and the distinct count answer different questions and the receipt printed only
# one of them: 2,729 rows can be 51 sites. Both are printed from here on, and the baseline line
# says which one it compared, so a reader never has to guess which number the budget is about.
distinct=$(grep -E '^[^ :]+:[0-9]+:[0-9]+: warning: ' "$LOG" \
             | sed -E 's/^[^ :]+:[0-9]+:[0-9]+: warning: //' | sort -u | wc -l | tr -d ' ')
[ -z "$distinct" ] && distinct=0
# The card that owns this budget, so the line names its owner instead of floating free. Set it in
# tools/gorav-warning-card.txt or in GOR_WARN_CARD; an unset card prints as NOT_RUN, never silently.
WARN_CARD="${GOR_WARN_CARD:-}"
if [ -z "$WARN_CARD" ] && [ -f "$(dirname "$0")/gorav-warning-card.txt" ]; then
    WARN_CARD=$(tr -d '[:space:]' < "$(dirname "$0")/gorav-warning-card.txt")
fi
[ -z "$WARN_CARD" ] && WARN_CARD=unset
# cold_start is decided by the compile step, which is the only place that knows whether it wiped
# .build. It writes a marker; this reads it. No marker is NOT_RUN naming the step, not a guess.
COLD_FILE="${GITHUB_WORKSPACE:-/nonexistent}/ci-logs/cold-start.txt"
# build_units is the plan size the compiler itself printed, highest [n/N] in the log.
units=$(grep -oE '^\[[0-9]+/[0-9]+\]' "$LOG" | sed -E 's#^\[[0-9]+/([0-9]+)\]$#\1#' | sort -n | tail -1)
# A count is evidence only when it says what it counted. The 2026-12-14 receipts counted a
# ten-line summary log and printed "WARNINGS count=0" for a build whose own log carried 2729
# warning lines; that zero could not be told apart from a log that never compiled. The count
# now carries the file it read, its size and line count, and how many files it names.
bytes=$(wc -c < "$LOG" | tr -d ' ')
lines=$(wc -l < "$LOG" | tr -d ' ')
files=$(grep -oE '^[^ :]+:[0-9]+:[0-9]+: warning: ' "$LOG" | sed 's/:[0-9]*:[0-9]*: warning: $//' | sort -u | wc -l | tr -d ' ')
echo "WARNINGS counted file=$LOG bytes=$bytes lines=$lines warning_rows=$n distinct=$distinct files=$files card=$WARN_CARD"
if [ "$WARN_CARD" = "unset" ]; then
    echo "WARNINGS-CARD NOT_RUN reason=no-card-id-recorded write-it-to=tools/gorav-warning-card.txt"
fi
if [ -f "$COLD_FILE" ]; then
    echo "COLD_START $(cat "$COLD_FILE") source=$COLD_FILE"
else
    echo "COLD_START cold_start=NOT_RUN reason=no-marker-file step=compile expected=$COLD_FILE"
fi
if [ -n "${units:-}" ]; then
    echo "BUILD_UNITS units=$units source=$LOG"
else
    echo "BUILD_UNITS units=NOT_RUN reason=no-plan-line-in-log"
fi
baseline="absent"
if [ -f "$BASE_FILE" ]; then
    baseline=$(tr -dc '0-9' < "$BASE_FILE")
    [ -z "$baseline" ] && baseline="absent"
fi
if [ "$baseline" = "absent" ]; then
    echo "WARNINGS count=$n distinct=$distinct compared=raw card=$WARN_CARD source=$LOG"
    echo "WARNINGS baseline=absent status=unset compared=raw card=$WARN_CARD"
    exit 0
fi
classes=$(grep -E '^[^ :]+:[0-9]+:[0-9]+: warning: ' "$LOG" | sed -E 's/^.*warning: //' \
    | sed -E "s/'[^']*'/'X'/g" | sed -E 's/[0-9]+(\.[0-9]+)*/N/g' \
    | sed -E 's/[[:space:]]+/ /g; s/^ //; s/ $//' | sort -u)
class_count=$(printf '%s\n' "$classes" | grep -c . || true)
# Acceptance is path-scoped (acting architect, 2026-12-18): a row in gorav-warning-accept.tsv accepts a class
# only under a path glob, and only up to its ceiling. A class-wide list would hide a real warning of the same
# class in our own sources, which is exactly the failure this replaces. The verdict counts distinct
# (path, class) rows, not classes: "unaccepted=0/19 (path-scoped)" says how many rows are outside every scope.
ACCEPT_FILE="$(dirname "$0")/gorav-warning-accept.tsv"
scoped=$(python3 - "$LOG" "$ACCEPT_FILE" <<'PY_SCOPE'
import fnmatch, sys
log, accept = sys.argv[1], sys.argv[2]
rows = []
for line in open(accept, encoding="utf-8"):
    if not line.strip() or line.startswith("#"):
        continue
    parts = line.rstrip("\n").split("\t")
    if len(parts) < 3:
        continue
    rows.append((parts[0], parts[1], int(parts[2])))
import re
norm = re.compile(r"'[^']*'|[0-9]+(\.[0-9]+)*")
pairs = set()
for line in open(log, encoding="utf-8", errors="replace"):
    m = re.match(r"^([^ :]+):[0-9]+:[0-9]+: warning: (.*)$", line.rstrip("\n"))
    if not m:
        continue
    path, msg = m.group(1), m.group(2)
    cls = norm.sub(lambda x: "'X'" if x.group(0).startswith("'") else "N", msg)
    cls = re.sub(r"\s+", " ", cls).strip()
    pairs.add((path, cls))
total = len(pairs)
used = {i: 0 for i in range(len(rows))}
unaccepted = []
for path, cls in sorted(pairs):
    hit = None
    for i, (glob, cglob, ceiling) in enumerate(rows):
        if fnmatch.fnmatchcase(path, glob) and fnmatch.fnmatchcase(cls, cglob) and used[i] < ceiling:
            hit = i
            break
    if hit is None:
        unaccepted.append(path + ": " + cls)
    else:
        used[hit] += 1
print("accepted=%d counted_classes=%d unaccepted=%d/%d path_scoped=1" % (total - len(unaccepted), len(unaccepted), len(unaccepted), total))
for u in unaccepted[:40]:
    # The workflow maps these lines into its BREACH report; the path comes first so a reader never has to
    # guess which file a class lives in (the class-only form cost a round on 2026-12-18).
    print("WARNINGS_UNACCEPTED " + u)
PY_SCOPE
)
# Anchored: a greedy .*accepted= matched inside "unaccepted=" and read 1 for 2 (measured 2026-12-18).
accepted_count=$(printf '%s\n' "$scoped" | head -1 | sed -E 's/^accepted=([0-9]+) .*/\1/')
counted_classes=$(printf '%s\n' "$scoped" | head -1 | sed -E 's/^accepted=[0-9]+ counted_classes=([0-9]+) .*/\1/')
unaccepted_line=$(printf '%s\n' "$scoped" | head -1 | sed -E 's/.*(unaccepted=[0-9]+\/[0-9]+ path_scoped=1).*/\1/')
printf '%s\n' "$scoped" | grep '^WARNINGS_UNACCEPTED ' || true
echo "WARNINGS count=$n distinct=$distinct classes=$class_count accepted=$accepted_count counted_classes=$counted_classes $unaccepted_line compared=counted card=$WARN_CARD source=$LOG"
# Two units, two labels: baseline_raw is the raw warning-line budget and baseline_classes is the accepted
# class count. One number in a "baseline=" field would mix them, so neither is called plain baseline.
# One unit only: the classes that are not on the accepted list. The raw line count used to be compared
# against baseline_raw here, and the two are not the same unit - receipt 50037015960 measured 2224 raw rows
# against a baseline_raw of 68 written from a narrower log, so every cold full build breached a budget it had
# not touched. The raw count stays in the line above as information; it does not decide anything.
# Warnings with no file:line:col cannot be path-scoped at all: the class extraction above is anchored to the
# compiler's "path:line:col: warning:" shape, so a linker or driver line ("ld: warning: ...") is counted in the
# raw total and then dropped by every list. Measured 2026-12-19: a log with one such line read
# count=2 distinct=1 classes=1 and named nothing. They are collected here, printed under their own label and
# counted into counted_classes, so a warning that carries no path is still reachable and still fails the step.
pathless=$(grep 'warning: ' "$LOG" | grep -vE '^[^ :]+:[0-9]+:[0-9]+: warning: ' \
    | sed -E 's/^.*warning: //' | sed -E "s/'[^']*'/'X'/g" | sed -E 's/[0-9]+(\.[0-9]+)*/N/g' \
    | sed -E 's/[[:space:]]+/ /g; s/^ //; s/ $//' | sort -u)
pathless_count=$(printf '%s\n' "$pathless" | grep -c . || true)
if [ "$pathless_count" -gt 0 ]; then
    printf '%s\n' "$pathless" | sed 's/^/WARNINGS_UNSCOPED /'
    counted_classes=$((counted_classes + pathless_count))
fi
if [ "$counted_classes" -gt 0 ]; then
    echo "WARNINGS baseline_classes=$accepted_count baseline_raw=$baseline status=exceeds compared=counted counted_classes=$counted_classes accepted=$accepted_count pathless=$pathless_count card=$WARN_CARD"
    # The class-wide list that used to print here is gone on purpose: it re-derived acceptance from the class-only
    # ACCEPTED list, so a class the path-scoped verdict accepted was printed as unaccepted, and the printed line
    # carried no path to check it against. Measured 2026-12-19: one vendor row inside its scope plus one of our
    # rows outside every scope printed two unaccepted lines, one real and one phantom. The path-scoped lines
    # above are the only WARNINGS_UNACCEPTED this step prints; the pathless warnings are named WARNINGS_UNSCOPED.
    exit 1
fi
echo "WARNINGS baseline_classes=$accepted_count baseline_raw=$baseline status=ok compared=counted counted_classes=$counted_classes accepted=$accepted_count card=$WARN_CARD"
exit 0
