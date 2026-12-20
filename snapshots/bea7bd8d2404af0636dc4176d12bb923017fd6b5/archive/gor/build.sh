#!/bin/bash
set -e
# One temp root per run (owner 2026-12-16 22:12): every gate, probe and helper keeps its files under
# $GOR_TMP_ROOT instead of loose in TMPDIR, so the temp directory carries one gor* entry per run rather
# than a dozen orphans from different steps. Each gate gets its own subdirectory (delivery-gate,
# manifest-gate, vendor-lock-gate, ...). The root survives the --update snapshot re-exec because that
# exec keeps the same PID and carries GOR_TMP_ROOT in the environment, and the exit trap empties it on
# both the success and the failure path: what is left is summary.txt for this run, nothing else. Files
# this run did not create are never touched - the root is made by mktemp, and only its own contents go.
# The scratch root is per user (owner 2026-12-19 03:08): a shared /tmp/gorci created by one account is not
# writable by another, and the build then aborted on `mkdtemp failed on /tmp/gorci/gor-XXXXXX: Permission
# denied` before doing anything at all. So the root is chosen from a candidate list, and a candidate this
# account cannot write in is skipped instead of fatal:
#   1. $GOR_SCRATCH_ROOT when set
#   2. /tmp/gorci-$USER - this account's own root
#   3. /tmp/gorci - the original shared root, used only when this account can write in it
#   4. ${TMPDIR:-/tmp}/gorci-<uid> - for an account that cannot write in /tmp at all
# $GOR_SCRATCH_ROOTS (colon separated) replaces the list; it exists so the selection can be exercised
# against a root this account cannot write in without touching the real one.
# >>> scratch-root selection
gor_scratch_candidate_list() {
    if [ -n "${GOR_SCRATCH_ROOTS:-}" ]; then
        printf '%s\n' "$GOR_SCRATCH_ROOTS" | tr ':' '\n'
        return 0
    fi
    [ -n "${GOR_SCRATCH_ROOT:-}" ] && printf '%s\n' "$GOR_SCRATCH_ROOT"
    printf '%s\n' "/tmp/gorci-$(id -un)"
    printf '%s\n' "/tmp/gorci"
    printf '%s\n' "${TMPDIR:-/tmp}/gorci-$(id -u)"
    return 0
}
gor_pick_scratch_root() {
    _gor_root=""
    while IFS= read -r _gor_cand; do
        [ -n "$_gor_cand" ] || continue
        [ -d "$_gor_cand" ] || mkdir -p "$_gor_cand" 2>/dev/null || continue
        if [ -w "$_gor_cand" ] && [ -x "$_gor_cand" ]; then
            _gor_root="$_gor_cand"
            break
        fi
    done <<GOR_SCRATCH_EOF
$(gor_scratch_candidate_list)
GOR_SCRATCH_EOF
    [ -n "$_gor_root" ] || return 1
    printf '%s\n' "$_gor_root"
    return 0
}
if [ -z "${GOR_TMP_ROOT:-}" ]; then
    _gor_scratch="$(gor_pick_scratch_root)" || _gor_scratch=""
    if [ -z "$_gor_scratch" ]; then
        echo "cannot create a scratch root this account can write in; tried: $(gor_scratch_candidate_list | tr '\n' ' ')" >&2
        exit 1
    fi
    GOR_TMP_ROOT="$(mktemp -d "$_gor_scratch/gor-XXXXXX")" || { echo "cannot create the run temp root inside $_gor_scratch" >&2; exit 1; }
    unset _gor_scratch
fi
# <<< scratch-root selection
export GOR_TMP_ROOT
mkdir -p "$GOR_TMP_ROOT/manifest-gate" "$GOR_TMP_ROOT/delivery-gate" "$GOR_TMP_ROOT/vendor-lock-gate"
gor_tmp_finish() {
    _gor_tmp_rc=$?
    if [ -n "${GOR_TMP_ROOT:-}" ] && [ -d "$GOR_TMP_ROOT" ]; then
        { printf 'build.sh exit=%s at %s\n' "$_gor_tmp_rc" "$(date -u +%Y-%m-%dT%H:%M:%SZ)"
          printf 'root=%s\n' "$GOR_TMP_ROOT"; } > "$GOR_TMP_ROOT/summary.txt" 2>/dev/null || true
        find "$GOR_TMP_ROOT" -mindepth 1 -maxdepth 1 ! -name summary.txt -exec rm -rf {} + 2>/dev/null || true
    fi
    return $_gor_tmp_rc
}
trap gor_tmp_finish EXIT
# Normal update uses source delta, one product build and the existing rollback path.
# Baseline/full qualification and frame spike are separate explicit work.
_gor_structure_root="$(cd "$(dirname "$0")" && pwd -P)"
if [ -f "$_gor_structure_root/tools/check-structure.sh" ]; then
 _gor_cs_out="$(sh "$_gor_structure_root/tools/check-structure.sh" --warn-only "$_gor_structure_root" 2>&1 || true)"
 printf '%s\n' "$_gor_cs_out" | tail -n 1
 _gor_cs_n=$(printf '%s\n' "$_gor_cs_out" | grep -c 'VIOLATION' || true)
 [ "${_gor_cs_n:-0}" = 0 ] || echo "check-structure: ${_gor_cs_n} violation line(s), warn-only (never blocks the update); full list: $_gor_structure_root/.gor-check-structure-last.txt"
 printf '%s\n' "$_gor_cs_out" > "$_gor_structure_root/.gor-check-structure-last.txt" 2>/dev/null || true
 unset _gor_cs_out _gor_cs_n
fi
# Update-path findings: an update step that fails without blocking leaves one row here instead of only an echo
# nobody reads, and tools/architecture.py --report prints every row as a finding. The registry of the sites that
# may write a row is architecture/update-findings.tsv; its eleven rows carry the reason each site is mapped
# rather than counted. Nothing below removes a `||`, exits 1 or rolls back: there is always a working gor.
# Removed at the start of every run, so a row always describes this run and not an older one, and a clean run
# leaves no file at all: nothing appears at the repo root unless a step actually failed.
_gor_update_findings="$_gor_structure_root/.gor-update-findings.tsv"
rm -f "$_gor_update_findings" 2>/dev/null || true
_gor_update_finding() {
 [ -n "${1:-}" ] || return 0
 printf '%s\t%s\t%s\n' "$1" "${2:-failed}" "$(date -u +%Y-%m-%dT%H:%M:%SZ)" >> "$_gor_update_findings" 2>/dev/null || true
}
# Local runner lifecycle is separate from build logging, locks, update and bridge.
# Registration uses only the Mac's local credential; no secret enters build logging.
case "${1:-}" in
    --install-runner|--remove-runner)
        set +x
        runner_root="$(cd "$(dirname "$0")" && pwd -P)"
        runner_action=install
        [ "$1" = --remove-runner ] && runner_action=remove
        exec /usr/bin/python3 "$runner_root/Tests/Runner/runner.py" "$runner_action"
        ;;
esac
# Every Git invocation, including embedded Python children, is noninteractive and bounded.
_gor_git_bin=${GOR_REAL_GIT:-$(command -v git)}
_gor_git_guard=$(mktemp -d "$GOR_TMP_ROOT/git-guard.XXXXXXXX")
export GOR_REAL_GIT="$_gor_git_bin" GIT_PAGER=cat GIT_TERMINAL_PROMPT=0
cat > "$_gor_git_guard/git" <<'GOR_GIT_GUARD'
#!/usr/bin/python3
import os,subprocess,sys
try:raise SystemExit(subprocess.run([os.environ['GOR_REAL_GIT'],'-c','core.pager=cat']+sys.argv[1:],env=dict(os.environ,GIT_PAGER='cat',GIT_TERMINAL_PROMPT='0'),timeout=45).returncode)
except subprocess.TimeoutExpired:print('git timeout; local state preserved',file=sys.stderr);raise SystemExit(124)
GOR_GIT_GUARD
chmod 700 "$_gor_git_guard/git"
export PATH="$_gor_git_guard:$PATH"

# block 175: manual repo-sync push entry point. Runs BEFORE the build lock,
# the build, and launch; performs no build/lock/launch side effects.
if [ "${1:-}" = "--push" ]; then
    sync_helper="$HOME/Downloads/gor-repo-sync/sync.sh"
    if [ ! -x "$sync_helper" ]; then
        echo "repo sync helper not installed: $sync_helper (run the stage-2 install first)" >&2
        exit 1
    fi
    echo 'source push from this Mac is disabled (block185); captures are sent by --update.'
    exit 0
fi

# Source-side delivery gate (no build/lock/install; the update's integrity check is untouched): a push whose listed file lacks its emitted row fails.
if [ "${1:-}" = "--check-delivery" ]; then
    # The gate's Swift steps need a compiler on PATH. The toolchain is not part of this tree; the
    # known Linux install sits under /tmp, which a host reset wipes, so this is a guarded hint:
    # an absent directory changes nothing, and the gate's NOT_RUN line names the cause either way.
    if [ -d /tmp/swift-6.0.3-RELEASE-ubuntu22.04/usr/bin ]; then
        PATH="/tmp/swift-6.0.3-RELEASE-ubuntu22.04/usr/bin:$PATH"; export PATH
    fi
    exec python3 "$(dirname "$0")/Tests/Architecture/delivery_gate.py" "$(cd "$(dirname "$0")" && pwd)"
fi

# Bootstrap a newer updater directly from the fetched sidecar without overwriting project files.
# The explicit destination must already be a gor project; ordinary snapshot/lock/install rules follow.
if [ "${1:-}" = "--update-project-tip" ]; then
    [ "$#" = 3 ] && [ -f "$2/Package.swift" ] && [ -f "$2/build.sh" ] && [ -d "$2/Sources/gor" ] || { echo 'invalid existing gor project or missing pinned tip'; exit 1; }
    export GOR_TIP_ONLY=1 GOR_EXPECTED_TIP="$3"
    set -- --update-project "$2"
fi
if [ "${1:-}" = "--update-project" ]; then
    [ "$#" = 2 ] && [ -f "$2/Package.swift" ] && [ -f "$2/build.sh" ] && [ -d "$2/Sources/gor" ] || { echo 'invalid existing gor project'; exit 1; }
    GOR_PROJECT_ROOT="$(cd "$2" && pwd -P)"
    export GOR_PROJECT_ROOT
    set -- --update
fi

# block 176c: staged snapshot re-exec. --update (and any rollback) can replace
# this file mid-run; never execute bytes that may be swapped underfoot. The
# real project root and the original path survive in env; the snapshot is a
# private 0700 temp file, removed on real process exit. --push above never
# mutates this file, so it stays unsnapshotted.
if [ -z "${GOR_SNAPSHOT:-}" ] || [ "$0" != "${GOR_SNAPSHOT_PATH:-}" ]; then
    _gor_snap_root="$(cd "$(dirname "$0")" && pwd -P)"
    _gor_snap="$(mktemp "$GOR_TMP_ROOT/build-snap.XXXXXXXX")" || { echo 'cannot create snapshot temp' >&2; exit 1; }
    if ! cp "$_gor_snap_root/$(basename "$0")" "$_gor_snap"; then
        rm -f "$_gor_snap"; echo 'cannot snapshot build.sh' >&2; exit 1
    fi
    chmod 700 "$_gor_snap"
    GOR_TMP_ROOT="$GOR_TMP_ROOT" GOR_SNAPSHOT=1 GOR_SNAPSHOT_PATH="$_gor_snap" GOR_SNAPSHOT_ORIG="$_gor_snap_root/$(basename "$0")" \
        GOR_PROJECT_ROOT="${GOR_PROJECT_ROOT:-$_gor_snap_root}" exec bash "$_gor_snap" "$@"
    echo 'snapshot exec failed' >&2; exit 1
fi
trap 'rm -f "${GOR_SNAPSHOT_PATH:-}" "${GOR_SNAPSHOT_OLD:-}" 2>/dev/null' EXIT

# block 174 item 1: keep the old clear, but only on a real terminal.
if [ -t 1 ]; then clear && printf '\033[3J'; fi

# gor-fix: hash of this build.sh, measured once at start (status checked before any parsing), validated, recorded in the app later.
GOR_BUILD_SH_SHA256_AT_START=$(shasum -a 256 "${GOR_SNAPSHOT_ORIG:-$0}") || { echo 'cannot hash build.sh' >&2; exit 1; }
GOR_BUILD_SH_SHA256_AT_START=${GOR_BUILD_SH_SHA256_AT_START%% *}
case "$GOR_BUILD_SH_SHA256_AT_START" in
    *[!0-9a-f]*) echo 'build.sh hash malformed' >&2; exit 1 ;;
esac
[ "${#GOR_BUILD_SH_SHA256_AT_START}" = 64 ] || { echo 'build.sh hash not 64 hex' >&2; exit 1; }

GOR_BUILD_SH_SERIAL=2   # block 174 item 12: serial 1 -> 2

# GOR_BUILD_SCOPE_BEGIN
# Lock the physical project before touching shared logs, staging or processes.
if [ -n "${GOR_PROJECT_ROOT:-}" ]; then
    # 176c snapshot re-exec: "$0" is the temp copy; the real root comes from env.
    project_root="$GOR_PROJECT_ROOT"
else
    project_root="$(cd "$(dirname "$0")" && pwd -P)"
fi
build_lock="$project_root/.gor-build.lock"
gor_lock_host() { hostname 2>/dev/null || printf 'unknown'; }
gor_lock_take() {   # what the lock carries: the pid that owns it, the host it runs on, when it was taken
    printf '%s\n' "$$" > "$build_lock/pid" || return 1
    gor_lock_host > "$build_lock/host" 2>/dev/null || printf 'unknown\n' > "$build_lock/host"
    date +%s > "$build_lock/since" 2>/dev/null || true
}
# A lock whose owner is gone is not a lock. The EXIT trap cannot run when the shell is SIGKILLed (a
# runner that times the job out kills it), so the directory survives its owner; the next run must not
# be refused by it. Only a lock whose owner is provably alive still refuses.
gor_lock_owner_state() {   # prints alive, or stale:<reason>
    local pid host here since elapsed secs
    pid=$(cat "$build_lock/pid" 2>/dev/null) || pid=""
    host=$(cat "$build_lock/host" 2>/dev/null) || host=""
    here=$(gor_lock_host)
    case "$pid" in ''|*[!0-9]*) printf 'stale:no-pid'; return 0 ;; esac
    if [ -n "$host" ] && [ "$host" != "$here" ]; then printf 'stale:other-host(%s)' "$host"; return 0; fi
    if ! kill -0 "$pid" 2>/dev/null; then printf 'stale:pid-gone(%s)' "$pid"; return 0; fi
    # A live pid can still be a reused number. A process that had already been running for longer than the
    # lock has existed cannot be the process that took it, so the number was reused and the lock is stale.
    # When the two cannot be told apart, the answer stays "alive" and the refusal stands.
    since=$(cat "$build_lock/since" 2>/dev/null) || since=""
    case "$since" in ''|*[!0-9]*) printf 'alive'; return 0 ;; esac
    elapsed=$(ps -p "$pid" -o etime= 2>/dev/null | tr -d ' ')
    secs=$(printf '%s' "$elapsed" | awk -F'[-:]' '{ if (NF==4) print $1*86400+$2*3600+$3*60+$4; else if (NF==3) print $1*3600+$2*60+$3; else if (NF==2) print $1*60+$2; else print 0 }')
    case "$secs" in ''|*[!0-9]*) printf 'alive'; return 0 ;; esac
    if [ "$(( $(date +%s) - since - secs ))" -gt 5 ]; then printf 'stale:pid-reused(%s)' "$pid"; return 0; fi
    printf 'alive'
}
if [ -n "${GOR_BUILD_LOCK_HELD:-}" ]; then
    # Inherited across the --update re-exec: same PID, the lock is already ours.
    if [ "$(cat "$build_lock/pid" 2>/dev/null)" != "$$" ]; then
        echo "inherited build lock pid mismatch — stopping, nothing changed" >&2
        exit 1
    fi
elif ! mkdir "$build_lock" 2>/dev/null; then
    lock_state=$(gor_lock_owner_state)
    case "$lock_state" in
        alive)
            echo "Another build or an interrupted-build lock exists: $build_lock (pid $(cat "$build_lock/pid" 2>/dev/null) on $(cat "$build_lock/host" 2>/dev/null), still running)" >&2
            echo 'Nothing changed. Do not remove a lock while its build is running.' >&2
            exit 1 ;;
        *)
            echo "lock: cleared stale (${lock_state#stale:}); continuing" >&2
            rm -rf "$build_lock" 2>/dev/null || true
            if ! mkdir "$build_lock" 2>/dev/null; then
                echo "build lock: could not take the stale lock at $build_lock; stopping, nothing changed" >&2
                exit 1
            fi
            gor_lock_take ;;
    esac
else
    gor_lock_take
fi
gor_release_build_lock() {
    # Remove only the lock acquired by this invocation, not another build's.
    if [ "$(cat "$build_lock/pid" 2>/dev/null)" = "$$" ]; then
        rm -f "$build_lock/pid"
        rmdir "$build_lock" 2>/dev/null || true
    fi
}
# 176c: snapshot temp files go only at REAL process exit (never mid-run: the
# shell reads the snapshot lazily). Called from both EXIT traps.
gor_cleanup_snapshot() { rm -f "${GOR_SNAPSHOT_PATH:-}" "${GOR_SNAPSHOT_OLD:-}" 2>/dev/null || true; }
trap 'gor_release_build_lock; gor_cleanup_snapshot' EXIT
trap 'exit 130' INT
trap 'exit 143' TERM
cd "$project_root"
# GOR_BUILD_SCOPE_END

start_time=$(date +%s)

playback_marker="$GOR_TMP_ROOT/build-playback-start.marker"
rm -f "$playback_marker"

# ── config ────────────────────────────────────────────────────────────────────
open_app=true          # launch after build
compile_only=false     # --compile-only: compile app + every test target, run the suite, open the app once, one result line
# Read the mode here as well, above the shared log plumbing, so the mode itself writes nothing outside
# the workspace; the option parser below sets the same flag.
if [ "${1:-}" = "--compile-only" ]; then compile_only=true; fi
exit_log_zip=true      # install post-exit log watcher and next-launch recovery
log_timestamp=true     # true/false: timestamp on every captured log line
log_cpu_info=true      # true/false: cached system CPU percent and CPU sensor temperature
log_mode="direct"      # log mode after launch (see LOG MODES below)
show_warnings=false    # show swift compiler warnings (can be noisy)
separate_build_log=false # true: retain all printed build/sign/install output plus unfiltered Swift in /tmp/gor_build.log
create_dmg=false       # package as .dmg
clean_build=false      # delete .build/ before compiling
signing_enabled=true   # stable MacDev identity preferred for local TCC grants; there is no ad-hoc app fallback
build_whisper=false    # also build whisper-live before the swift build (see WHISPER-LIVE below)

# ── whisper-live ──────────────────────────────────────────────────────────────
# whisper_src_dir (set below, after project_root): the whisper.cpp checkout
# with examples/whisper-live/main.cpp. cmake --build is incremental (~1s no-op).

# ── LOG MODES ─────────────────────────────────────────────────────────────────
#   off      no log output. direct   exec in terminal, raw stdout+stderr (may
#            hit TCC -3801 without a screen-recording grant; falls back to
#            filter). filter   [GOR]-prefixed NSLog only. stream   gor NSLog.
#   broad    gor + mpv + Python os_log. full   no predicate; last resort.

# ── source backups (block 174): mirror + per-build backup, nothing is deleted ─
# Tracked: Sources/, Package.swift, build.sh, Resources/. Not tracked:
# .build, whisper-cpp-src, gor.xcworkspace, .gor-*, gor.app*.
mirror_dir="$project_root/.gor-mirror"
backups_dir="$project_root/.gor-backups"
big_file_bytes=209715200   # 200 MB
big_file_prompt_printed=false

gor_tree_files() {  # relative paths of the tracked tree under $1, sorted
    ( cd "$1" && find Sources Package.swift build.sh gor-capture-channel.py Tests Resources Packages scripts tools architecture docs ffmpeg-provider.lock .swift-format plan models -type f 2>/dev/null | sort )
}

# Confirm backup of a changed/deleted file over 200 MB (174a: applies to the
# 3 whisper models). No tty: stop and change nothing.
gor_big_file_confirm() {
    local rel="$1" ans
    if [ "$big_file_prompt_printed" != true ]; then
        echo "      note: deleting a model from source does not free disk while the mirror or a backup still holds it."
        big_file_prompt_printed=true
    fi
    if [ ! -t 0 ]; then
        echo "source backup: $rel is over 200 MB and needs a y/n answer, but there is no terminal; stopping, nothing changed." >&2
        exit 1
    fi
    printf '      back up large file %s (>200 MB)? [y/n] ' "$rel"
    read -r ans
    case "$ans" in y|Y|yes) return 0 ;; *) echo "source backup: declined $rel; stopping, nothing changed." >&2; exit 1 ;; esac
}

# Diff the tracked tree against the mirror; fills sb_changed/sb_added/
# sb_deleted. One python3 pass: the bash loop's per-file stat forks are the
# suspected cost behind the 42s/46s mirror-diff intervals measured on the
# 261103-003150 and -003455 builds (10,112 tracked files; the zero-change
# build proves the scan alone can take 46s because the backup write
# early-returns; the run-1 split between scan and copy is not measured).
# Identical 174d semantics: size + ns mtime equal means unchanged, no read;
# different falls back to a full byte compare, so a touch-only change stays
# unchanged. Accepted risk (owner, 174d): same size + same ns mtime +
# different bytes needs a deliberate touch -r.
# find -type f parity: regular files only, symlinks never followed or listed.
# Types come from lstat: isfile/isdir hide stat failures as "absent", which
# could misclassify an unreadable subtree as deletions/additions. Only a
# MISSING tracked root (ENOENT on Sources/Package.swift/build.sh/Resources)
# is skipped silently, matching find 2>/dev/null; every other readdir/stat/
# read error - including a file vanishing mid-scan - stops the build before
# anything is written. The exchange file is NUL-delimited, so filenames with
# tabs or newlines are carried verbatim; an unknown record kind stops loudly.
gor_mirror_diff() {
    sb_changed=(); sb_added=(); sb_deleted=()
    local sb_lists kind rel
    [ -x /usr/bin/python3 ] || { echo "mirror diff: /usr/bin/python3 is missing or not executable; stopping, nothing changed" >&2; exit 1; }
    sb_lists=$(mktemp "$GOR_TMP_ROOT/mirror-diff.XXXXXX") || { echo "mirror diff: mktemp failed; stopping, nothing changed" >&2; exit 1; }
    /usr/bin/python3 - "$project_root" "$mirror_dir" "$sb_lists" <<'PY_DIFF' || { echo "mirror diff failed; stopping, nothing changed" >&2; rm -f "$sb_lists"; exit 1; }
import os, stat as statmod, sys
root, mirror, out = sys.argv[1], sys.argv[2], sys.argv[3]
TRACKED = ["Sources", "Package.swift", "build.sh", "Resources", "Packages", "gor-capture-channel.py", "Tests", "scripts", "tools", "architecture", "docs", "ffmpeg-provider.lock", ".swift-format", "plan", "models"]

def fail(err):
    raise err

def tree_files(base):
    rels = []
    for item in TRACKED:
        p = os.path.join(base, item)
        try:
            st = os.lstat(p)
        except FileNotFoundError:
            continue  # optional tracked root absent - same as find 2>/dev/null
        if statmod.S_ISLNK(st.st_mode):
            continue
        if statmod.S_ISREG(st.st_mode):
            rels.append(item)
        elif statmod.S_ISDIR(st.st_mode):
            for dirpath, dirnames, filenames in os.walk(p, followlinks=False, onerror=fail):
                for name in filenames:
                    full = os.path.join(dirpath, name)
                    st = os.lstat(full)  # any failure (incl. mid-scan removal) stops the build
                    if statmod.S_ISREG(st.st_mode):
                        rels.append(os.path.relpath(full, base))
                    elif statmod.S_ISDIR(st.st_mode):
                        # os.walk puts an entry here when its internal type
                        # check failed; never silently skip what may be a tree.
                        raise OSError("walk misclassified a directory: " + full)
    return sorted(rels)

def stat_key(path):
    st = os.lstat(path)
    return (st.st_size, st.st_mtime_ns)

def same_bytes(a, b):
    with open(a, "rb") as fa, open(b, "rb") as fb:
        while True:
            ca, cb = fa.read(1 << 20), fb.read(1 << 20)
            if ca != cb:
                return False
            if not ca:
                return True

def main():
    src, mir = tree_files(root), tree_files(mirror)
    mir_set, src_set = set(mir), set(src)
    changed, added, deleted = [], [], []
    for rel in src:
        if rel not in mir_set:
            added.append(rel)
        elif stat_key(os.path.join(mirror, rel)) != stat_key(os.path.join(root, rel)):
            if not same_bytes(os.path.join(mirror, rel), os.path.join(root, rel)):
                changed.append(rel)
    for rel in mir:
        if rel not in src_set:
            deleted.append(rel)
    with open(out, "wb") as f:
        for kind, lst in (("changed", changed), ("added", added), ("deleted", deleted)):
            for rel in lst:
                f.write(kind.encode() + b"\0" + rel.encode() + b"\0")

try:
    main()
except Exception as err:
    sys.stderr.write("mirror diff error: %s: %s\n" % (type(err).__name__, err))
    sys.exit(1)
PY_DIFF
    while IFS= read -r -d '' kind && IFS= read -r -d '' rel; do
        case "$kind" in
            changed) sb_changed+=("$rel");;
            added)   sb_added+=("$rel");;
            deleted) sb_deleted+=("$rel");;
            *) echo "mirror diff: corrupt record from scanner; stopping, nothing changed" >&2; rm -f "$sb_lists"; exit 1 ;;
        esac
    done < "$sb_lists"
    rm -f "$sb_lists"
}

# Write .gor-backups/<ts>/ with the mirror's old copy of each changed/deleted
# file (cp -c clones, same relative path) plus changes.txt. Runs BEFORE the
# swift build. Sets sb_backup_dir; empty when there is nothing to back up.
sb_backup_dir=""
gor_backup_write() {
    local ts rel src
    ts=$(date +%y%m%d-%H%M%S)
    sb_backup_dir=""
    if [ ${#sb_changed[@]} -eq 0 ] && [ ${#sb_added[@]} -eq 0 ] && [ ${#sb_deleted[@]} -eq 0 ]; then return 0; fi
    for rel in "${sb_changed[@]}" "${sb_deleted[@]}"; do
        if [ -f "$mirror_dir/$rel" ] && [ "$(stat -f %z "$mirror_dir/$rel")" -gt "$big_file_bytes" ]; then
            gor_big_file_confirm "$rel"
        fi
    done
    sb_backup_dir="$backups_dir/$ts"
    # 174c: one timestamp name; a same-second collision stops loudly.
    [ -e "$sb_backup_dir" ] && { echo "exists: $sb_backup_dir — stopping, nothing moved" >&2; exit 1; }
    mkdir -p "$sb_backup_dir"
    for rel in "${sb_changed[@]}" "${sb_deleted[@]}"; do
        src="$mirror_dir/$rel"; mkdir -p "$sb_backup_dir/$(dirname "$rel")"
        cp -c "$src" "$sb_backup_dir/$rel" || { echo "source backup: cp -c failed for $rel" >&2; exit 1; }
    done
    : > "$sb_backup_dir/changes.txt"
    for rel in "${sb_changed[@]}";  do printf 'changed\t%s\n'  "$rel" >> "$sb_backup_dir/changes.txt"; done
    for rel in "${sb_added[@]}";    do printf 'added\t%s\n'    "$rel" >> "$sb_backup_dir/changes.txt"; done
    for rel in "${sb_deleted[@]}";  do printf 'deleted\t%s\n'  "$rel" >> "$sb_backup_dir/changes.txt"; done
    gor_backup_verify "$sb_backup_dir" || { echo "source backup: verification FAILED for $sb_backup_dir; stopping before the build and the install, nothing changed" >&2; exit 1; }
    printf 'complete\t%s\n' "$(( ${#sb_changed[@]} + ${#sb_deleted[@]} ))" > "$sb_backup_dir/COMPLETE" || { echo "source backup: could not write the COMPLETE marker; stopping, nothing changed" >&2; exit 1; }
    echo "      source backup: $sb_backup_dir (${#sb_changed[@]} changed, ${#sb_added[@]} added, ${#sb_deleted[@]} deleted; verified)"
}

# Fail-closed backup gate (owner 2026-12-07 14:36): every changed/deleted file is in the backup, byte-identical to the mirror's old copy,
# and changes.txt lists exactly this run's files. Any doubt returns 1.
gor_backup_verify() {
    local d="$1" kind rel n=0
    [ -d "$d" ] && [ -f "$d/changes.txt" ] || return 1
    while IFS=$'\t' read -r kind rel; do
        case "$kind" in
            changed|deleted) n=$((n+1)); [ -f "$d/$rel" ] && cmp -s "$d/$rel" "$mirror_dir/$rel" || return 1 ;;
            added) : ;;
            *) return 1 ;;
        esac
    done < "$d/changes.txt"
    [ "$n" -eq "$(( ${#sb_changed[@]} + ${#sb_deleted[@]} ))" ]
}

# Runs before the running app is touched. Stops the update (exit 1) unless this run's backups are in place and verified.
gor_backup_gate() {
    local why=""
    if [ -n "$sb_backup_dir" ]; then
        [ -f "$sb_backup_dir/COMPLETE" ] && gor_backup_verify "$sb_backup_dir" || why="source backup missing, incomplete or changed since it was written: $sb_backup_dir"
    fi
    if [ -z "$why" ] && [ -e "$installed_app" ]; then
        if [ -L "$installed_app" ] || [ ! -x "$installed_app/Contents/MacOS/$app_name" ] || ! gor_app_identity "$installed_app" >/dev/null 2>&1; then
            why="installed app is not a plain app folder with an executable; cannot be set aside safely"
        elif [ "$(stat -f %d "$installed_app" 2>/dev/null)" != "$(stat -f %d "$stage_dir" 2>/dev/null)" ]; then
            why="installed app and .gor-stage are on different volumes; the previous app could not be kept by an instant move"
        fi
    fi
    if [ -n "$why" ]; then
        echo "backup gate: FAILED ($why). The install was not started; the running app and the installed files are untouched." >&2
        exit 1
    fi
    echo "      backup gate: passed (source backup ${sb_backup_dir:-not needed, no source change}; previous app is kept by move as .gor-stage/gor.app.last)"
}

# First run only: clone the whole tracked tree into the mirror (one-time,
# APFS cp -c; 174a: time it and report the number).
gor_mirror_init() {
    local t0 t1 n
    echo "      first source mirror: cloning the tracked tree with cp -c..."
    t0=$(date +%s)
    ( cd "$project_root" && gor_tree_files "$project_root" | while IFS= read -r rel; do
        mkdir -p "$mirror_dir/$(dirname "$rel")"
        cp -c -p "$rel" "$mirror_dir/$rel" || { echo "source mirror: cp -c failed for $rel" >&2; exit 1; }
      done ) || exit 1
    t1=$(date +%s)
    n=$(gor_tree_files "$mirror_dir" | wc -l | tr -d ' ')
    echo "      source mirror: $n files cloned in $((t1-t0))s (APFS clones; no real copy cost until a file changes)"
}

# After a successful swap only: clone changed/added files in, take deleted out.
# The mirror's old copies are already in the backup, so nothing is lost.
# The old changed bytes are already retained by gor_backup_write. Mirror
# leaves preserve source modes, including 0444. Force only this exact temp
# rename so BSD mv never asks an invisible tty question through the log pipe.
# No source file or backup is changed; cp failure still refuses the rename.
gor_mirror_update() {
    local rel
    for rel in "${sb_changed[@]}" "${sb_added[@]}"; do
        mkdir -p "$mirror_dir/$(dirname "$rel")"
        cp -c -p "$project_root/$rel" "$mirror_dir/$rel.tmp" && mv -f "$mirror_dir/$rel.tmp" "$mirror_dir/$rel" || { echo "mirror update: cp -c failed for $rel" >&2; exit 1; }
    done
    for rel in "${sb_deleted[@]}"; do
        rm -f "$mirror_dir/$rel"
    done
}

gor_mirror_note_failure() {
    if [ -n "$sb_backup_dir" ] && [ -f "$sb_backup_dir/changes.txt" ]; then
        echo "build failed" >> "$sb_backup_dir/changes.txt"
    fi
}

gor_backups_size_report() {
    if [ -d "$backups_dir" ]; then
        echo "      .gor-backups total: $(du -sh "$backups_dir" 2>/dev/null | awk '{print $1}') (backups are never deleted by build.sh; pruning waits for the owner's word)"
    fi
}

# Retention (owner 2026-12-10: the disk is full and cleanup is deferred). Every install writes a
# backup plus its journal, so without a cap the folder grows for ever. The newest GOR_BACKUP_KEEP
# installs keep their backup and journal together - a journal without its bytes can restore nothing,
# so the journal goes with the bytes it describes - and every pruned run leaves one receipt line in
# pruned.txt, so the record survives even though the bytes do not. --rollback names a pruned
# timestamp instead of looking like a missing folder.
# Owner card 2026-12-15: three backup classes share this one number - pre-update, pre-rollback (the
# undo of the plain path) and pre-rollback-verified (the undo of --rollback verified). The verified
# class was missing from the scan until now, so every verified rollback left a folder behind for
# ever on a Mac with no room to spare. Each pruned folder is named with the bytes it freed.
gor_backup_retention() {
    local keep="${GOR_BACKUP_KEEP:-3}" dir name count=0 kib files
    [ -d "$backups_dir" ] || return 0
    for dir in $(ls -1d "$backups_dir"/*-pre-update "$backups_dir"/*-pre-rollback "$backups_dir"/*-pre-rollback-verified 2>/dev/null | sort -r); do
        count=$((count + 1))
        [ "$count" -gt "$keep" ] || continue
        name=$(basename "$dir")
        files=$(find "$dir" -type f 2>/dev/null | wc -l | tr -d ' ')
        kib=$(du -sk "$dir" 2>/dev/null | awk '{print $1}')
        printf '%s\tfiles=%s\tkib=%s\n' "$name" "${files:-0}" "${kib:-0}" >> "$backups_dir/pruned.txt"
        if rm -rf "$dir"; then
            echo "      retention: pruned $name (${kib:-0} KiB freed; the newest $keep backups across pre-update, pre-rollback and pre-rollback-verified are kept)"
        else
            echo "      retention: could not prune $dir" >&2
        fi
    done
    return 0
}

# ── --rollback [yymmdd-hhmmss] (block 174): restore a backup, undoably ───────
gor_rollback() {
    local ts="${1:-}" target line kind rel rb_dir
    if [ -z "$ts" ]; then
        # Only timestamped source backups count (yymmdd-hhmmss...). A folder such as stale-sources-* sorts after the digits, has no changes.txt
        # and used to be picked as "the newest backup" (2026-12-07 14:30: ROLLBACK FAILED, no backup folder found). Newest first, first one with changes.txt.
        target=""
        local cand
        for cand in $(ls -1d "$backups_dir"/[0-9][0-9][0-9][0-9][0-9][0-9]-[0-9][0-9][0-9][0-9][0-9][0-9]*/ 2>/dev/null | sort -r); do
            [ -f "${cand}changes.txt" ] || continue
            target="$cand"; break
        done
    else
        target="$backups_dir/$ts/"
    fi
    if [ -z "$target" ] || [ ! -f "${target}changes.txt" ]; then
        if [ -n "$ts" ] && [ -f "$backups_dir/pruned.txt" ] &&
           awk -F'\t' -v t="$ts" '$1==t{found=1} END{exit !found}' "$backups_dir/pruned.txt"; then
            echo "rollback: backup $ts was pruned by retention (the newest ${GOR_BACKUP_KEEP:-3} installs are kept); it cannot be restored" >&2
            exit 1
        fi
        echo "rollback: no backup folder found${ts:+ for $ts} in $backups_dir" >&2; exit 1
    fi
    target="${target%/}"
    echo "rollback: restoring from $target"
    # First back up the CURRENT versions of the files about to be restored -
    # rollback is itself undoable.
    rb_dir="$backups_dir/$(date +%y%m%d-%H%M%S)-pre-rollback"
    # 174c: one timestamp name; a same-second collision stops loudly.
    [ -e "$rb_dir" ] && { echo "exists: $rb_dir — stopping, nothing moved" >&2; exit 1; }
    mkdir -p "$rb_dir"
    : > "$rb_dir/changes.txt"
    while IFS=$'\t' read -r kind rel; do
        case "$kind" in
            changed|deleted)
                if [ -f "$project_root/$rel" ]; then
                    mkdir -p "$rb_dir/$(dirname "$rel")"
                    cp -c "$project_root/$rel" "$rb_dir/$rel" || { echo "rollback: cp -c failed for current $rel" >&2; exit 1; }
                    printf 'changed\t%s\n' "$rel" >> "$rb_dir/changes.txt"
                fi ;;
        esac
    done < "$target/changes.txt"
    # Restore old bytes; move "added" files into the pre-rollback folder
    # instead of removing them.
    while IFS=$'\t' read -r kind rel; do
        case "$kind" in
            changed|deleted)
                mkdir -p "$project_root/$(dirname "$rel")"
                cp -c "$target/$rel" "$project_root/$rel.tmp" && mv "$project_root/$rel.tmp" "$project_root/$rel" || { echo "rollback: restore failed for $rel" >&2; exit 1; }
                echo "      restored $rel" ;;
            added)
                if [ -f "$project_root/$rel" ]; then
                    mkdir -p "$rb_dir/$(dirname "$rel")"
                    mv "$project_root/$rel" "$rb_dir/$rel"
                    printf 'added\t%s\n' "$rel" >> "$rb_dir/changes.txt"
                    echo "      moved aside (was added) $rel"
                fi ;;
        esac
    done < "$target/changes.txt"
    # A cut journal must not strand bytes: restore any file this backup holds that no row names.
    ( cd "$target" && find . -type f ! -name changes.txt ) | sed 's|^\./||' | while IFS= read -r rel; do
        [ -f "$target/$rel" ] || continue
        awk -F'\t' -v r="$rel" '$2==r{found=1} END{exit !found}' "$target/changes.txt" && continue
        mkdir -p "$project_root/$(dirname "$rel")"
        cp -c "$target/$rel" "$project_root/$rel.tmp" && mv "$project_root/$rel.tmp" "$project_root/$rel" || { echo "rollback: restore failed for unlisted $rel" >&2; exit 1; }
        echo "      restored (no journal row) $rel"
    done
    echo "      pre-rollback state saved at $rb_dir"
    echo "rollback: source restored; running a normal build now."
    # fall through to the normal build path
}

# ── block 176 item 3: gor-verified tag flags (local sidecar tag; pushed only
#    by the owner's word — never by these commands) ─────────────────────────
gor_verified_tag() { printf '%s' "${GOR_VERIFIED_TAG:-gor-verified}"; }
gor_sidecar() { [ -z "${GOR_SOURCE_QUARANTINE:-}" ] || { printf '%s' "$GOR_SOURCE_QUARANTINE"; return; }; printf '%s' "${GOR_DST:-$HOME/Downloads/gor-repo-sync}"; }
gor_sidecar_branch() { printf '%s' "${GOR_BRANCH:-mac-source-sync-20261103}"; }

gor_mark_verified() {
    local sync_dir tag
    sync_dir="$(gor_sidecar)"; tag="$(gor_verified_tag)"
    [ -d "$sync_dir/.git" ] || { echo "--verified: no sidecar clone at $sync_dir" >&2; exit 1; }
    git -C "$sync_dir" rev-parse --verify HEAD >/dev/null 2>&1 || { echo "--verified: sidecar has no HEAD commit" >&2; exit 1; }
    git -C "$sync_dir" tag -f "$tag" HEAD || { echo "--verified: tag failed" >&2; exit 1; }
    echo "verified: $tag -> $(git -C "$sync_dir" rev-parse --short HEAD) (local tag only)"
}

gor_print_unverified() {
    local sync_dir tag
    sync_dir="$(gor_sidecar)"; tag="$(gor_verified_tag)"
    if ! git -C "$sync_dir" rev-parse --verify "$tag" >/dev/null 2>&1; then
        echo "unverified: no $tag tag set" >&2
        exit 1
    fi
    local n
    n=$(git -C "$sync_dir" log --oneline "$tag..HEAD" -- archive/gor | wc -l | tr -d ' ')
    if [ "$n" = "0" ]; then
        echo "unverified: nothing since $tag ($(git -C "$sync_dir" rev-parse --short "$tag"))"
    else
        git -C "$sync_dir" log --oneline "$tag..HEAD" -- archive/gor
    fi
}

# Shared backup-first tree installer (176c): makes the project's tracked tree
# match $1 exactly - additions, changes, deletions - with the pre-state saved
# under .gor-backups/<ts>-pre-<label> using the shipped changes.txt kinds.
# Safe to run from a snapshot: build.sh itself may be among the replaced files.
# Called both by the installer and the new continuation. An old installer can install this
# build.sh without knowing fixtures, so --update-build repairs that first-upgrade gap before tests.
gor_install_selftest_fixtures() {
    local src="$1" rb_dir="$2"
    # Test fixtures ship outside capture roots, like the test entry point. Add/change only,
    # backed up with the same rollback contract; absent overlay fixtures never imply deletion.
    local fixture rel
    for fixture in vr180-look-pre-fill.lua vr180-look-pre-param.lua; do
        rel="selftest-fixtures/$fixture"
        [ -f "$src/$rel" ] || { echo "      install: missing required fixture $rel" >&2; exit 1; }
        if [ ! -f "$project_root/$rel" ] || ! cmp -s "$src/$rel" "$project_root/$rel"; then
            mkdir -p "$rb_dir" || exit 1
            if [ -f "$project_root/$rel" ]; then
                mkdir -p "$rb_dir/selftest-fixtures" || exit 1
                cp -p "$project_root/$rel" "$rb_dir/$rel" || exit 1
                printf 'changed\t%s\n' "$rel" >> "$rb_dir/changes.txt"
            else
                printf 'added\t%s\n' "$rel" >> "$rb_dir/changes.txt"
            fi
            mkdir -p "$project_root/selftest-fixtures" || exit 1
            cp -p "$src/$rel" "$project_root/$rel.tmp" && mv "$project_root/$rel.tmp" "$project_root/$rel" || exit 1
        fi
    done
    for fixture in vr180-look-pre-fill.lua vr180-look-pre-param.lua; do
        cmp -s "$src/selftest-fixtures/$fixture" "$project_root/selftest-fixtures/$fixture" || {
            echo "fixture readback failed: $fixture" >&2; exit 1;
        }
    done
}

# Install state (owner order 2026-12-11 02:47, via main): one machine-readable line per run, so
# nobody has to ask him which build is running or what the installer did with a retire.tsv path.
# Append-only in $project_root/.gor-install-state.tsv: "run" opens a block with the rule and the
# delivery commit, "retire" gives one path's verdict (removed|carried|absent|skipped) with the
# reason, "retire-summary" closes it with counts. Nothing here deletes anything.
gor_install_state_begin() {
    GOR_STATE_RUN="$1-$(date -u +%Y%m%dT%H%M%SZ)"
    GOR_STATE_FILE="${GOR_STATE_FILE:-$project_root/.gor-install-state.tsv}"
    printf 'run\t%s\trule=%s\tdelivery=%s\n' "$GOR_STATE_RUN" "$1" "${2:-unknown}" >> "$GOR_STATE_FILE"
}
gor_install_state_path() {
    printf 'retire\t%s\t%s\t%s\t%s\n' "$GOR_STATE_RUN" "$2" "$1" "$3" >> "$GOR_STATE_FILE"
}
gor_install_state_end() {
    local tmp
    tmp=$(mktemp "$GOR_TMP_ROOT/state-count.XXXXXX") || return 0
    cp "$GOR_STATE_FILE" "$tmp" 2>/dev/null || :
    awk -F'\t' -v r="$GOR_STATE_RUN" '$1=="retire" && $2==r {c[$4]++} END {printf "retire-summary\t%s\tremoved=%d\tcarried=%d\tabsent=%d\tskipped=%d\tpaths=%d\n", r, c["removed"], c["carried"], c["absent"], c["skipped"], c["removed"]+c["carried"]+c["absent"]+c["skipped"]}' "$tmp" >> "$GOR_STATE_FILE"
    rm -f "$tmp"
}
# Owner order 2026-12-11: one console line per retire walk per run, moved or not, in the same shape
# as the state file. Without it "ran and found nothing" and "never ran" look identical in a log that
# arrives without the state file beside it.
gor_retire_summary_line() {
    local prefix="$1" removed="$2" carried="$3" absent="$4" skipped="$5" note="${6:-}"
    printf '      retire %s: removed=%d carried=%d absent=%d skipped=%d paths=%d%s\n' \
        "$prefix" "$removed" "$carried" "$absent" "$skipped" \
        "$(( removed + carried + absent + skipped ))" "${note:+ ($note)}"
}

# A delivery row names a path inside the tree the record describes, so it is always relative. A row
# that is absolute or walks up with '..' is not a path this tree can check: in "$src/$rel" an absolute
# row is concatenated onto the root, so it can never exist there and a bad record reads as a missing
# file. The owner's 2026-12-12 e2e measured that shape on a record written by another machine. One
# predicate, used by the record walk below and by Tests/Architecture/record_row_relative_test.py,
# which reads this function out of this file.
gor_record_row_relative() {
    case "$1" in
        ''|/*|*..*) return 1 ;;
    esac
    return 0
}

gor_install_tree() {
    local src="$1" label="$2" rel rb_dir pf enum_dir enum_rc=0 op retire_ok=false
    local it_r_removed=0 it_r_carried=0 it_r_absent=0 it_r_skipped=0 it_r_row=
    local it_changed=() it_added=() it_deleted=() it_gone=() it_retire_state=() ops=()
    local prev_manifest installed_list= prev_absent_note="" prev_absent_count=0 rows_file= bad_rows=
    [ -d "$src" ] || { echo "      source tree missing at $src; nothing changed." >&2; exit 1; }
    [ -d "$src/Sources" ] || { echo "      source tree at $src has no Sources/; nothing changed." >&2; exit 1; }
    [ -d "$project_root/Sources" ] || { echo "      project root has no Sources/; nothing changed." >&2; exit 1; }
    # C2 (owner 2026-12-11): a run that stopped between files left the in-progress marker and no stamp.
    # Restore that run from its own backup before this one enumerates the tree, so the mixed bytes never
    # become this run's baseline and never look like a delivery. A tree with no marker skips this whole
    # block, so a clean run is unchanged. A backup that cannot be proved stops the install, named.
    if [ -f "$project_root/.gor-install-in-progress" ] && [ ! -L "$project_root/.gor-install-in-progress" ]; then
        if ! gor_install_rollback_unswapped --interrupted; then
            echo "      interrupted install: $install_rollback_detail" >&2
            echo "      nothing installed: an earlier run did not finish and its tree could not be restored; see the line above" >&2
            exit 1
        fi
        echo "      interrupted install: $install_rollback_detail"
        echo "      installing now: the restored tree is this run's baseline, and this run writes a fresh marker before its first file write"
    fi
    # whisper-cpp-src is in this list because the delivery record carries it (architecture/delivery.tsv,
    # two rows since card 45): a record that names a file the installer does not copy leaves the installed
    # tree with an older copy of it, which is exactly what the owner's 2026-12-12 scan measured - the two
    # files hashed e7fa9c1b on disk against the reviewed 3cf976ce, which is the repository's bytes.
    # Enumerate both trees with error-checked finds BEFORE any mutation, so a
    # decline, a missing tty, or an enumeration failure leaves the project
    # byte-identical. Only operands that exist are enumerated (build.sh or
    # Resources may be absent in a legitimate tree shape); any real find error
    # fails closed instead of silently producing a partial list.
    enum_dir=$(mktemp -d "$GOR_TMP_ROOT/install-enum.XXXXXX") || { echo "      cannot enumerate trees; nothing changed." >&2; exit 1; }
    for op in Sources Package.swift build.sh gor-capture-channel.py Tests Resources Packages scripts tools architecture docs ffmpeg-provider.lock .swift-format plan models whisper-cpp-src; do [ -e "$project_root/$op" ] && ops+=("$op"); done
    if [ ${#ops[@]} -eq 0 ]; then echo "      project tree is empty; nothing changed." >&2; rm -rf "$enum_dir"; exit 1; fi
    ( cd "$project_root" && find "${ops[@]}" -type f ) > "$enum_dir/proj.txt" 2>"$enum_dir/proj.err" || enum_rc=1
    ops=()
    for op in Sources Package.swift build.sh gor-capture-channel.py Tests Resources Packages scripts tools architecture docs ffmpeg-provider.lock .swift-format plan models whisper-cpp-src; do [ -e "$src/$op" ] && ops+=("$op"); done
    ( cd "$src" && find "${ops[@]}" -type f ) > "$enum_dir/src.txt" 2>"$enum_dir/src.err" || enum_rc=1
    if [ "$enum_rc" != 0 ] || [ -s "$enum_dir/proj.err" ] || [ -s "$enum_dir/src.err" ]; then
        echo "      source enumeration failed; nothing changed." >&2
        rm -rf "$enum_dir"; exit 1
    fi
    while IFS= read -r rel; do
        if [ -f "$project_root/$rel" ]; then
            if ! cmp -s "$src/$rel" "$project_root/$rel" ||
               [ "$(stat -f%Lp "$src/$rel" 2>/dev/null || stat -c %a "$src/$rel")" != "$(stat -f%Lp "$project_root/$rel" 2>/dev/null || stat -c %a "$project_root/$rel")" ]; then it_changed+=("$rel"); fi
        else
            it_added+=("$rel")
        fi
    done < "$enum_dir/src.txt"
    # 176c-fix: the delivered tree is a code-only OVERLAY, never an
    # authoritative full tree: vendor models under Resources/ are too large to
    # be captured to the branch, so they can never appear in src - and any
    # project file absent from src must NOT be classified as deleted. The
    # deletion class is disabled entirely; a future delivery that needs a file
    # removed must carry an explicit removal list (none does today).
    # Owner's explicit Nov1 consolidation: retire ONLY these two known logger
    # sources when the complete combined replacement is present. Overlay
    # omissions still NEVER imply deletion. Unknown local edits fail closed.
    if [ -f "$src/Sources/gor/Diag.swift" ]; then
        if grep -q '^enum ThreadCpuDiag {' "$src/Sources/gor/Diag.swift" &&
           grep -q '^enum MainThreadDiag {' "$src/Sources/gor/Diag.swift"; then
            local old_diag expected_diag actual_diag
            for old_diag in ThreadCpuDiag MainThreadDiag; do
                rel="Sources/gor/$old_diag.swift"
                [ ! -f "$src/$rel" ] || { echo "diag consolidation: duplicate delivered source $rel" >&2; exit 1; }
                [ -e "$project_root/$rel" ] || continue
                [ -f "$project_root/$rel" ] && [ ! -L "$project_root/$rel" ] || { echo "diag consolidation: unexpected local file $rel" >&2; exit 1; }
                case "$old_diag" in
                    ThreadCpuDiag) expected_diag=aebe13945e48180d0e2c9554b7a342bfbaa421a92a57286ea530aa9c11a6db46 ;;
                    MainThreadDiag) expected_diag=0596077bd76cd8341999fa60eff4185b5ed112bb849d073fa76a0630a3a8e2c9 ;;
                esac
                actual_diag=$(shasum -a 256 "$project_root/$rel") || exit 1
                actual_diag=${actual_diag%% *}
                [ "$actual_diag" = "$expected_diag" ] || { echo "diag consolidation: local edits in $rel; nothing changed" >&2; exit 1; }
                it_deleted+=("$rel")
            done
        fi
    fi
    # Viewport S4a relocation: GorFit.swift moved byte-identical to
    # Sources/gor/Picture/Viewport.swift. The overlay never deletes, so the
    # stale copy must be retired explicitly or both files compile and every
    # GorCropFilter/GorVideoFit/GorCropPlan/GorClampFence use is ambiguous.
    # Same fail-closed rule as the diag consolidation: retire only the exact
    # delivered byte stream; any local edit stops the install untouched.
    if [ -f "$src/Sources/gor/Picture/Viewport.swift" ]; then
        if grep -q '^enum GorVideoFit {' "$src/Sources/gor/Picture/Viewport.swift" &&
           grep -q '^struct GorCropFilter' "$src/Sources/gor/Picture/Viewport.swift"; then
            local old_gorfit expected_gorfit actual_gorfit
            rel="Sources/gor/GorFit.swift"
            [ ! -f "$src/$rel" ] || { echo "viewport relocation: duplicate delivered source $rel" >&2; exit 1; }
            if [ -e "$project_root/$rel" ]; then
                [ -f "$project_root/$rel" ] && [ ! -L "$project_root/$rel" ] || { echo "viewport relocation: unexpected local file $rel" >&2; exit 1; }
                expected_gorfit=53752e4797fc2d252e0e813665b775d385c7aa960aa50209214b37f197ca3e65
                actual_gorfit=$(shasum -a 256 "$project_root/$rel") || exit 1
                actual_gorfit=${actual_gorfit%% *}
                [ "$actual_gorfit" = "$expected_gorfit" ] || { echo "viewport relocation: local edits in $rel; nothing changed" >&2; exit 1; }
                it_deleted+=("$rel")
            fi
        fi
    fi
    # Manifest-driven retirement (owner 2026-12-10): the previous install wrote down the files it
    # delivered. A path on that list that this delivery no longer carries was renamed or dropped
    # upstream; left in place it is a stale source (the 02:29 compile break) and a file on disk.
    # The list is the only authority: a path the previous install never delivered - the owner's own
    # file, an unknown path, anything a wildcard would match - is never considered, and with no
    # previous list this step retires nothing at all.
    # Only a full delivery may retire (owner run 2026-12-10 18:48). The architecture-bootstrap
    # overlay (see gor_architecture_bootstrap) hands this function a handful of staged assets; the
    # manifest rule then read the previous FULL delivered list as "paths this delivery dropped" and
    # retired 1803 project files - Sources, Package.swift, build.sh itself, Resources/vendor/mus2/*
    # and the capture helper among them - after which the build gate and the capture helper refused.
    # A partial staged overlay carries a few assets: its source list is never authority for what a
    # delivery dropped, and it must not rewrite the delivered list either (that list is the next
    # full update's authority). Fail closed if a partial overlay ever classifies a path as gone.
    case "$label" in update|rollback-verified) retire_ok=true ;; esac
    # E (architect block dia-20261210-1905): a gor project path may be retired only when the new
    # delivery names it in architecture/retire.tsv (path, reason, commit), it is absent from the new
    # delivery.tsv, and it is present in the previous .gor-installed-files.txt. The staged tree is
    # never the authority - that is what turned the 18:48 run into 1803 deletions. No retire.tsv
    # means no retirement authority at all, which keeps the generic deletion class disabled.
    retire_tsv="$src/architecture/retire.tsv"
    retire_authority=false
    if [ "$retire_ok" = true ] && [ -f "$retire_tsv" ] && [ ! -L "$retire_tsv" ]; then retire_authority=true; fi
    # E (same block): a delivery row with no file behind it in the staged tree means the staged tree
    # is not the delivery; refuse the whole install before anything is written. A row that is not a
    # tree-relative path is refused first, by name: "$src/$rel" concatenates an absolute row onto the
    # root, so the row can never exist there and a bad record would read as a missing file.
    if [ "$retire_ok" = true ]; then
        rows_file="$enum_dir/delivery-rows.txt"
        if ! awk -F'\t' 'NR>1 && $1!="" {print $1}' "$src/architecture/delivery.tsv" > "$rows_file"; then
            echo "      install refused: the delivery record cannot be read; nothing changed." >&2
            rm -rf "$enum_dir"; exit 1
        fi
        bad_rows=$(while IFS= read -r rel; do gor_record_row_relative "$rel" || printf '%s\n' "$rel"; done < "$rows_file")
        if [ -n "$bad_rows" ]; then
            bad_count=$(printf '%s\n' "$bad_rows" | wc -l | tr -d ' ')
            echo "      install refused: $bad_count delivery row(s) are not tree-relative paths; a row names a path inside the tree the record describes, so an absolute or parent-traversing row is a bad record, not a missing file. First 10:" >&2
            printf '%s\n' "$bad_rows" | head -10 | sed 's/^/        /' >&2
            rm -rf "$enum_dir"; exit 1
        fi
        missing_rows=$(while IFS= read -r rel; do [ -e "$src/$rel" ] || printf '%s\n' "$rel"; done < "$rows_file")
        if [ -n "$missing_rows" ]; then
            missing_count=$(printf '%s\n' "$missing_rows" | wc -l | tr -d ' ')
            echo "      install refused: $missing_count delivery row(s) are missing from the staged tree; nothing changed. First 10:" >&2
            printf '%s\n' "$missing_rows" | head -10 | sed 's/^/        /' >&2
            rm -rf "$enum_dir"; exit 1
        fi
    fi
    prev_manifest="$project_root/.gor-installed-files.txt"
    prev_skipped=false
    if [ "$retire_ok" = true ] && [ -f "$prev_manifest" ] && [ ! -L "$prev_manifest" ]; then
        # A list is only authority when it ends with its own count. A cut or half-written file
        # (power loss, a kill mid-write) fails that check and retires nothing: a truncated list
        # would otherwise look like a delivery that dropped whatever the tail happened to hold.
        prev_count=$(awk 'NF && $1 !~ /^#/' "$prev_manifest" | wc -l | tr -d ' ')
        prev_end=$(awk 'NF' "$prev_manifest" | tail -1)
        if [ "$prev_end" = "# end $prev_count" ]; then
            while IFS= read -r rel; do
                [ -n "$rel" ] || continue
                case "$rel" in '#'*) continue ;; esac
                case "$rel" in /*|*..*|*'*'*|*'?'*) continue ;; esac
                grep -Fxq -- "$rel" "$enum_dir/src.txt" && continue
                [ "$retire_authority" = true ] || continue
                awk -F'\t' -v p="$rel" '$1==p && $2!="" && $3!="" {found=1} END{exit found?0:1}' "$retire_tsv" || continue
                awk -F'\t' -v p="$rel" '$1==p {found=1} END{exit found?0:1}' "$src/architecture/delivery.tsv" && continue
                [ -f "$project_root/$rel" ] || continue
                [ -L "$project_root/$rel" ] && continue
                it_gone+=("$rel")
            done < "$prev_manifest"
        else
            prev_skipped=true
            echo "      delivered file list is not readable end to end; this run retires nothing" >&2
        fi
    elif [ "$retire_ok" = true ] && [ -d "$project_root/Sources" ]; then
        # No previous list: this install cannot know what an older delivery put here, so it retires
        # nothing. Name every installed source this delivery does not carry instead of leaving a
        # silent gap - these are the files that can still break a build until someone decides - and
        # say in the same breath that nothing was deleted.
        prev_absent_note=$( cd "$project_root" && find Sources -type f 2>/dev/null | grep -Fxv -f "$enum_dir/src.txt" || true )
        if [ -n "$prev_absent_note" ]; then
            prev_absent_count=$(printf '%s\n' "$prev_absent_note" | wc -l | tr -d ' ')
            echo "      no previous delivered list: $prev_absent_count installed source file(s) are not in this delivery; nothing was deleted:"
            printf '%s\n' "$prev_absent_note" | sed 's/^/        /'
        fi
    fi
    # retire.tsv names its own paths (owner order 2026-12-11 02:33). This is an addition to the
    # previous-list walk above, not a replacement: it reaches the files that list has forgotten,
    # and it reaches nothing else. The paths land in it_gone BEFORE the backup step below, so the
    # backup copies them into .gor-backups, journals them as deleted and records their sha256, and
    # --rollback restores them byte for byte. One log line per path, naming the rule.
    if [ "$retire_authority" = true ]; then
        while IFS=$'\t' read -r verb rel verdict why; do
            case "$verb" in
                retire)
                    it_gone+=("$rel")
                    it_retire_state+=("removed	$rel	$why")
                    echo "      retired by the retire.tsv rule: $rel ($why); backed up in the run's source backup" ;;
                keep)
                    it_retire_state+=("$verdict	$rel	$why")
                    echo "      retire.tsv names $rel; kept: $why" ;;
            esac
        done < <(gor_retire_named "$project_root" "$src/architecture/delivery.tsv" "$retire_tsv" "$enum_dir/src.txt")
    fi
    # One line per run whether it moved anything or not: a console log alone has to prove the walk ran.
    {
        it_r_removed=0 it_r_carried=0 it_r_absent=0 it_r_skipped=0
        for it_r_row in ${it_retire_state[@]+"${it_retire_state[@]}"}; do
            case "$it_r_row" in
                removed*) it_r_removed=$((it_r_removed + 1)) ;;
                carried*) it_r_carried=$((it_r_carried + 1)) ;;
                absent*)  it_r_absent=$((it_r_absent + 1)) ;;
                skipped*) it_r_skipped=$((it_r_skipped + 1)) ;;
            esac
        done
        gor_retire_summary_line install-tree "$it_r_removed" "$it_r_carried" "$it_r_absent" "$it_r_skipped"
    }
    # F (architect block dia-20261210-1905): a run may not retire more than 25 paths, and never one
    # of these. Both stop before anything is written.
    if [ ${#it_gone[@]} -gt 0 ]; then
        for rel in "${it_gone[@]}"; do
            case "$rel" in
                build.sh|Package.swift|gor-capture-channel.py|Sources/gor/App/*|Resources/vendor/*)
                    echo "      install refused: retirement would remove a protected path: $rel; nothing changed" >&2
                    rm -rf "$enum_dir"; exit 1 ;;
            esac
        done
        if [ "${#it_gone[@]}" -gt 25 ]; then
            echo "      install refused: this run would retire ${#it_gone[@]} paths (cap 25); nothing changed. First 10:" >&2
            printf '%s\n' "${it_gone[@]}" | head -10 | sed 's/^/        /' >&2
            rm -rf "$enum_dir"; exit 1
        fi
    fi
    # G (same block): what this run actually changes, so the red line can tell the truth.
    printf '%s\t%s\n' "$label" "$(( ${#it_changed[@]} + ${#it_added[@]} + ${#it_deleted[@]} + ${#it_gone[@]} ))" \
        >> "$project_root/.gor-tree-changes" 2>/dev/null || true
    installed_list=$(mktemp "$GOR_TMP_ROOT/installed-list.XXXXXX") || exit 1
    cp "$enum_dir/src.txt" "$installed_list" || { echo "      cannot record the delivered file list; nothing changed." >&2; rm -rf "$enum_dir"; exit 1; }
    rm -rf "$enum_dir"
    # ALL confirmations run here, BEFORE the backup and any project mutation:
    # one prompt per big file the install will overwrite or delete. Lists are
    # arrays, so the prompt's stdin is the real terminal, not a list file.
    for rel in ${it_changed[@]+"${it_changed[@]}"} ${it_deleted[@]+"${it_deleted[@]}"}; do
        [ -f "$project_root/$rel" ] || continue
        pf=$(stat -f%z "$project_root/$rel" 2>/dev/null || stat -c %s "$project_root/$rel" 2>/dev/null || echo 0)
        case "$pf" in ''|*[!0-9]*) pf=0 ;; esac
        if [ "$pf" -gt "$big_file_bytes" ]; then gor_big_file_confirm "$rel"; fi
    done
    # Mutation point. Backup first (shipped changes.txt kinds so --rollback can
    # undo it), then apply.
    rb_dir="$backups_dir/$(date +%y%m%d-%H%M%S)-pre-$label"
    # 174c: one timestamp name; a same-second collision stops loudly.
    [ -e "$rb_dir" ] && { echo "exists: $rb_dir — stopping, nothing moved" >&2; exit 1; }
    mkdir -p "$rb_dir" || exit 1
    : > "$rb_dir/changes.txt"
    for rel in ${it_changed[@]+"${it_changed[@]}"} ${it_deleted[@]+"${it_deleted[@]}"} ${it_gone[@]+"${it_gone[@]}"}; do
        mkdir -p "$rb_dir/$(dirname "$rel")"
        # Block dia-20261207-1545 D(d): the backup holds only the changed files, and as APFS clones (no second copy of the bytes; the install
        # replaces the project file by tmp+mv, so the clone keeps the old bytes). Falls back to a plain copy where cp -c is unavailable.
        cp -c -p "$project_root/$rel" "$rb_dir/$rel" 2>/dev/null || cp -p "$project_root/$rel" "$rb_dir/$rel" || { echo "      source backup: cp failed for $rel" >&2; exit 1; }
    done
    for rel in ${it_changed[@]+"${it_changed[@]}"}; do printf 'changed\t%s\n' "$rel" >> "$rb_dir/changes.txt"; done
    for rel in ${it_added[@]+"${it_added[@]}"};   do printf 'added\t%s\n'   "$rel" >> "$rb_dir/changes.txt"; done
    for rel in ${it_deleted[@]+"${it_deleted[@]}"}; do printf 'deleted\t%s\n' "$rel" >> "$rb_dir/changes.txt"; done
    for rel in ${it_gone[@]+"${it_gone[@]}"};    do printf 'deleted\t%s\n' "$rel" >> "$rb_dir/changes.txt"; done
    if [ "$prev_skipped" = true ]; then printf 'note\tlist unreadable, skipped deletions\n' >> "$rb_dir/changes.txt"; fi
    if [ -n "${prev_absent_note:-}" ]; then
        printf 'note\tno previous delivered list: %s installed source(s) not in this delivery, nothing deleted\n' \
            "$(printf '%s\n' "$prev_absent_note" | wc -l | tr -d ' ')" >> "$rb_dir/changes.txt"
    fi
    if [ "$label" = diag-consolidation ] && [ "${#it_deleted[@]}" -gt 0 ]; then
        # The previous overlay already added this file. Undo of THIS migration
        # must park it too when it restores the two original enum definitions.
        printf 'added\tSources/gor/Diag.swift\n' >> "$rb_dir/changes.txt"
    fi
    # C (owner run 2026-12-10 18:48): a full install that the following build then refuses must be
    # undoable byte for byte. Record, per journalled path, the sha256 of the bytes the backup holds
    # and of the bytes this install writes, so the rollback can prove both sides before it touches
    # anything. A partial overlay keeps no rollback plan: it never retires and never rewrites the
    # delivered list, so it has nothing of its own to undo.
    if [ "$retire_ok" = true ]; then
        : > "$rb_dir/sha256.txt" || exit 1
        for rel in ${it_changed[@]+"${it_changed[@]}"}; do
            printf 'changed\t%s\t%s\t%s\n' "$rel" \
                "$(shasum -a 256 "$rb_dir/$rel" | awk '{print $1}')" \
                "$(shasum -a 256 "$src/$rel" | awk '{print $1}')" >> "$rb_dir/sha256.txt" || exit 1
        done
        for rel in ${it_deleted[@]+"${it_deleted[@]}"} ${it_gone[@]+"${it_gone[@]}"}; do
            printf 'deleted\t%s\t%s\t-\n' "$rel" \
                "$(shasum -a 256 "$rb_dir/$rel" | awk '{print $1}')" >> "$rb_dir/sha256.txt" || exit 1
        done
        for rel in ${it_added[@]+"${it_added[@]}"}; do
            printf 'added\t%s\t-\t%s\n' "$rel" \
                "$(shasum -a 256 "$src/$rel" | awk '{print $1}')" >> "$rb_dir/sha256.txt" || exit 1
        done
        if [ -f "$prev_manifest" ] && [ ! -L "$prev_manifest" ]; then
            cp -p "$prev_manifest" "$rb_dir/.gor-installed-files.previous" || exit 1
        fi
    fi
    gor_install_selftest_fixtures "$src" "$rb_dir"
    # The pinned entry-point file ships outside the capture find set (the Mac's
    # capture/push gates never see it); back it up when the install changes it.
    if [ -f "$project_root/gor-selftest.sh" ] && [ -f "$src/gor-selftest.sh" ] && ! cmp -s "$project_root/gor-selftest.sh" "$src/gor-selftest.sh"; then
        cp -p "$project_root/gor-selftest.sh" "$rb_dir/gor-selftest.sh" || { echo "      source backup: cp failed for gor-selftest.sh" >&2; exit 1; }
        printf 'changed\t%s\n' "gor-selftest.sh" >> "$rb_dir/changes.txt"
    fi
    echo "      source backup: $rb_dir ($label)"
    # C2 (owner 2026-12-11): a run that stops between files leaves a tree that is part new and part old,
    # and the stamp at the end is written only once the whole overlay applied - so the red path sees no
    # completed install and correctly touches nothing, which leaves the mixed bytes with no automatic way
    # back. This marker, written immediately before the first file write and removed together with the
    # stamp on success, is the one signal that separates "no run started" from "a run started and did not
    # finish"; the next install restores from it. A partial overlay keeps no journal, so it never writes it.
    if [ "$retire_ok" = true ] && [ -s "$rb_dir/sha256.txt" ]; then
        { printf '%s\n' "$rb_dir"
          printf 'pid=%s\n' "$$"
          printf 'started=%s\n' "$(date +%y%m%d-%H%M%S)"; } > "$project_root/.gor-install-in-progress.tmp" &&
            mv "$project_root/.gor-install-in-progress.tmp" "$project_root/.gor-install-in-progress" || exit 1
    fi
    # Apply: per-file .tmp+mv (the snapshot re-exec guard covers build.sh itself).
    for rel in ${it_changed[@]+"${it_changed[@]}"} ${it_added[@]+"${it_added[@]}"}; do
        mkdir -p "$project_root/$(dirname "$rel")"
        cp -p "$src/$rel" "$project_root/$rel.tmp" && mv "$project_root/$rel.tmp" "$project_root/$rel" || { echo "      install: copy failed for $rel" >&2; exit 1; }
    done
    if [ -f "$src/gor-selftest.sh" ]; then
        if [ ! -f "$project_root/gor-selftest.sh" ] || ! cmp -s "$src/gor-selftest.sh" "$project_root/gor-selftest.sh"; then
            cp -p "$src/gor-selftest.sh" "$project_root/gor-selftest.sh.tmp" && mv "$project_root/gor-selftest.sh.tmp" "$project_root/gor-selftest.sh" || { echo "      install: copy failed for gor-selftest.sh" >&2; exit 1; }
        fi
    fi
    # Only explicit, hash-checked logger consolidation removals, already backed
    # up in changes.txt as deleted. No arbitrary absent-overlay file is removed.
    for rel in ${it_deleted[@]+"${it_deleted[@]}"}; do
        if ! rm -f "$project_root/$rel"; then
            echo "diag consolidation: retirement failed; restoring both originals" >&2
            local restore_rel restore_failed=false
            for restore_rel in ${it_deleted[@]+"${it_deleted[@]}"}; do
                cp -p "$rb_dir/$restore_rel" "$project_root/$restore_rel" || restore_failed=true
            done
            if [ "$restore_failed" = false ]; then
                # Avoid duplicate enums after restoring old files. Preserve the
                # newly installed replacement in this run's backup, never delete it.
                mv "$project_root/Sources/gor/Diag.swift" "$rb_dir/Diag.swift.failed-install" || {
                    echo "diag consolidation: replacement could not be parked; build refused" >&2; exit 1;
                }
            else
                echo "diag consolidation: rollback incomplete; backup=$rb_dir; build refused" >&2
            fi
            exit 1
        fi
    done
    # Retire the paths this delivery no longer carries. Each one is named, backed up above and
    # journalled as deleted, so --rollback restores it.
    for rel in ${it_gone[@]+"${it_gone[@]}"}; do
        if ! rm -f "$project_root/$rel"; then
            echo "      install: could not retire $rel; the backup is in $rb_dir" >&2
            rm -f "$installed_list"; exit 1
        fi
        echo "      retired (this delivery no longer carries it): $rel"
    done
    # An empty folder is still a folder: the parent of a retired path goes too when nothing else
    # is left in it (gor_retire_empty_dirs), and the line names the directory and the rule.
    if [ ${#it_gone[@]} -gt 0 ]; then
        while IFS=$'\t' read -r verb dir why; do
            [ "$verb" = dir ] || continue
            echo "      retired by the retire.tsv rule: $dir/ ($why)"
            printf 'note\tempty directory retired: %s\n' "$dir" >> "$rb_dir/changes.txt"
        done < <(gor_retire_empty_dirs "$project_root" ${it_gone[@]+"${it_gone[@]}"})
    fi
    # One state line per retire.tsv path, written where the removal has already happened.
    if [ ${#it_retire_state[@]} -gt 0 ]; then
        gor_install_state_begin install-tree "${GOR_DELIVERY_COMMIT:-unknown}"
        for entry in ${it_retire_state[@]+"${it_retire_state[@]}"}; do
            IFS=$'\t' read -r verdict rel why <<< "$entry"
            gor_install_state_path "$verdict" "$rel" "$why"
        done
        gor_install_state_end
    fi
    # What this install delivered is the next update's authority for what it may retire.
    if [ "$retire_ok" = true ]; then
        { printf '# gor-installed-files v1\n'; cat "$installed_list"
          printf '# end %s\n' "$(wc -l < "$installed_list" | tr -d ' ')"; } > "$project_root/.gor-installed-files.txt.tmp" &&
            mv "$project_root/.gor-installed-files.txt.tmp" "$project_root/.gor-installed-files.txt" || {
                echo "      install: could not record the delivered file list" >&2; rm -f "$installed_list"; exit 1; }
    else
        # A partial overlay never becomes the next update's authority for what may be retired.
        echo "      partial overlay ($label): delivered file list left unchanged"
    fi
    rm -f "$installed_list"
    # Vendor receipt cleanup (block dia-20261210-0100): the overlay never
    # deletes, so files a newer gorav payload removed stay behind and break the
    # compile (stale types, unknown extra build inputs). The new script removes
    # only files under Packages/gorav that the freshly installed source-lock.json
    # manifest does not list, keeping the lock itself, the p27 protected paths
    # and preserved_local files. Deletions are backed up into changes.txt as
    # 'deleted' rows so --rollback restores them; a missing lock means an old
    # payload shape and nothing is removed.
    if [ -d "$project_root/Packages/gorav" ] && [ -f "$src/tools/vendor_cleanup.py" ]; then
        /usr/bin/python3 "$src/tools/vendor_cleanup.py" --root "$project_root" --backup-dir "$rb_dir" || exit 1
    fi
    # After the overlay, remove only empty source directories. The new helper
    # also runs from record-delivery when an older installed updater calls it.
    if [ -f "$src/tools/gor_provenance.py" ]; then
        /usr/bin/python3 "$src/tools/gor_provenance.py" prune-empty-sources "$project_root" || { echo 'update: overlay retirement step reported a problem (check only; continuing)' >&2; _gor_update_finding empty_source_dir 'the overlay left an empty source directory the prune step could not remove'; }
    fi
    # C: the install is only rollback-able once it has fully applied. The marker and the pointer are
    # what the red path reads; a run that dies before this point has not replaced anything the pointer
    # would undo, and its own backup is still on disk.
    if [ "$retire_ok" = true ] && [ -s "$rb_dir/sha256.txt" ]; then
        : > "$rb_dir/INSTALL-COMPLETE" || exit 1
        printf '%s\n' "$rb_dir" > "$project_root/.gor-last-install.tmp" &&
            mv "$project_root/.gor-last-install.tmp" "$project_root/.gor-last-install" || exit 1
        # C2: the in-progress marker goes with the stamp, so a finished run leaves exactly the state it
        # left before this change and only an unfinished one leaves the marker behind.
        rm -f "$project_root/.gor-install-in-progress" || exit 1
    fi
    gor_backup_retention
}

gor_rollback_verified() {
    local sync_dir tag tmp
    sync_dir="$(gor_sidecar)"; tag="$(gor_verified_tag)"
    git -C "$sync_dir" rev-parse --verify "$tag" >/dev/null 2>&1 || { echo "--rollback verified: no $tag tag set" >&2; exit 1; }
    tmp="$(mktemp -d "$GOR_TMP_ROOT/rollback-verified.XXXXXX")" || exit 1
    if ! GIT_NO_LAZY_FETCH=1 git -c protocol.allow=never -C "$sync_dir" archive "$tag" archive/gor | tar -x -C "$tmp"; then
        rm -rf "$tmp"; echo "--rollback verified: cannot extract the tag tree" >&2; exit 1
    fi
    [ -d "$tmp/archive/gor" ] || { rm -rf "$tmp"; echo "--rollback verified: tag tree has no archive/gor" >&2; exit 1; }
    echo "rollback verified: restoring $tag ($(git -C "$sync_dir" rev-parse --short "$tag"))"
    gor_install_tree "$tmp/archive/gor" "rollback-verified"
    rm -rf "$tmp"
    echo "rollback verified: source restored; running a normal build now."
}

# ── block 176c: --update (ff-only) + selftest + result capture ─────────────
# Syncs the sidecar fast-forward-only, installs archive/gor into the project
# (backup-first; this file may be among the replaced bytes - the snapshot
# re-exec above keeps the run safe), then re-execs the freshly installed
# build.sh for build + selftest + result push. Divergence: print state,
# change nothing, stop. Never rebases, never forces, never touches main.
gor_update_progress() {  # live "[update +Ns] msg" line before every step that can take time
    printf '[update +%ss] %s\n' "$(( $(date +%s) - ${GOR_UPDATE_T0:-$(date +%s)} ))" "$*"
    gor_update_mark "$*"
}
# Stage-time record (owner 2026-12-07, relayed by main 13:57): every progress line also appends "epoch<TAB>label" to GOR_UPDATE_STAGES; the summary
# below prints each stage's duration at the end of the update. Measurement only: no step is changed, and any failure here is ignored.
gor_update_mark() {
    [ -n "${GOR_UPDATE_STAGES:-}" ] && printf '%s\t%s\n' "$(date +%s)" "$*" >> "$GOR_UPDATE_STAGES" 2>/dev/null
    return 0
}
# Owner 2026-12-14 23:53: the install path has two exits, not three - a tree whose checks all passed is installed,
# or nothing changes. This is the second one: one line, one state row, lock released, snapshot cleaned, and no
# write of any kind. The previous tree and the running app stay exactly as they are.
# Owner 2026-12-15 00:10: the update path may not die without a word. The owner's 23:52 run printed the gate's
# PASS line and returned to the prompt: the old compile-receipt read exited 2 under set -e with stderr thrown
# away, so nothing said what happened. Every verdict line now goes through gor_update_verdict, and the EXIT trap
# prints one line naming the last stage and the status whenever the run ends non-zero without one.
gor_update_verdict() { _update_verdict=1; echo "$@"; }
# Owner 2026-12-11 (relayed 2026-12-18): a successful --update writes WHAT IS INSTALLED into the repo, so "what are
# you running" is a file the next packet can anchor to, not a log the owner has to send. Called only after the install
# succeeded; a failed update returns above and never reaches the call, so a bad build cannot record itself as installed.
gor_record_installed() {
    local sha="$1" exe="$2" br="${3:-unknown}" out now short
    out="$project_root/docs/delivery/INSTALLED.json"
    mkdir -p "$(dirname "$out")" 2>/dev/null || return 0
    now=$(date -u +%Y-%m-%dT%H:%M:%SZ)
    short=$(printf '%s' "$sha" | cut -c1-12)
    printf '{"schema":1,"delivery":"%s","short":"%s","exe":"%s","branch":"%s","version":"%s@%s","built":"%s"}\n' \
        "$sha" "$short" "$exe" "$br" "$br" "$short" "$now" > "$out" 2>/dev/null || return 0
    echo "installed-record: $out delivery=$short"
}
gor_update_install_trap() {
    _trap_rc=$?
    trap - EXIT
    # Owner 2026-12-15 00:40: exit 0 without a verdict is also a silent stop (the run returned to the prompt
    # with nothing installed and nothing said), so the status no longer gates this line.
    if [ "${_update_verdict:-0}" -eq 0 ]; then
        _trap_stage=$(tail -1 "${GOR_UPDATE_STAGES:-/dev/null}" 2>/dev/null | cut -f2)
        # Card 2026-12-14 23:53 ("köşmadığı adımı reddetme yok"): name a stage only when a stage was entered. The old
        # "before the first step" claimed a step the run never took, on the line under the one that already said why.
        if [ -n "$_trap_stage" ]; then
            echo "update: stopped in stage '${_trap_stage}' (exit $_trap_rc)" >&2
        else
            echo "update: stopped before installing (exit $_trap_rc)" >&2
        fi
    fi
    exit "$_trap_rc"
}
gor_update_kept_current_build() {
    gor_update_verdict "update: kept current build — $*"
    printf 'gate\t%s\tKEPT\tnot_run=-\t%s\n' "update-$(date -u +%Y%m%dT%H%M%SZ)" "$*" \
        >> "${GOR_STATE_FILE:-$project_root/.gor-install-state.tsv}" 2>/dev/null || true
    _gor_update_finding kept_current_build "$*"
    gor_release_build_lock
    gor_cleanup_snapshot
    exit 0
}
gor_update_summary() {
    [ -n "${GOR_UPDATE_STAGES:-}" ] && [ -s "$GOR_UPDATE_STAGES" ] || return 0
    local t0="${GOR_UPDATE_T0:-0}"
    awk -F'\t' -v now="$(date +%s)" -v t0="$t0" 'NR==1 {print "update stages (seconds per stage, from the start of this invocation):"; if (t0>0 && $1>t0) printf "  %5ds  start: remote tip read and lock\n", $1-t0}
        {t[NR]=$1; l[NR]=$2} END {for (i=1;i<=NR;i++) printf "  %5ds  %s\n", (i<NR?t[i+1]:now)-t[i], l[i]}' "$GOR_UPDATE_STAGES" 2>/dev/null
    return 0
}
gor_release_integrity_gate() {  # $1 = staged source root; 0 = bytes verify, 1 = refuse
    /usr/bin/python3 "$1/tools/architecture.py" --root "$1" --integrity-only
}

gor_update_run() {
    export GOR_UPDATE_T0=$(date +%s || true)
    GOR_UPDATE_STAGES=$(mktemp "$GOR_TMP_ROOT/update-stages.XXXXXX" 2>/dev/null) && export GOR_UPDATE_STAGES || unset GOR_UPDATE_STAGES
    _update_verdict=0
    trap gor_update_install_trap EXIT
    # Owner decision 2026-12-07 12:09 (relayed by main): UI-iteration builds may skip the 60 s crash watch. Default stays ON.
    # `./build.sh --update --no-watch` turns it off for this run only (the flag rides the env across the re-exec). Manual undo stays: build.sh --rollback.
    # Owner 2026-12-15 00:59: the install path is fetch, install, open. The test chain, the second gate and the
    # crash watch are opt-in, each named on this same command, and each rides the re-exec through the env. Every
    # option is read, not just the first one, so `--update --selftest-full --watch` means both.
    shift
    for _opt in "$@"; do
        case "$_opt" in
            --no-watch) export GOR_POST_LAUNCH_WATCH=0; echo "update: --no-watch: the post-launch crash watch is off (it is off by default now; undo by hand: bash build.sh --rollback)" ;;
            --watch) export GOR_POST_LAUNCH_WATCH=1; echo "update: --watch: the post-launch crash watch is ON for this run" ;;
            --selftest-full) export GOR_UPDATE_SELFTEST=1; echo "update: --selftest-full: the selftest runs after the install for this run" ;;
            --arch-gate) export GOR_UPDATE_ARCH_GATE=1; echo "update: --arch-gate: the architecture bootstrap chain and the assessment run for this run" ;;
            --capture) export GOR_UPDATE_CAPTURE=1; echo "update: --capture: the result push is waited for instead of running in the background" ;;
            *) echo "update: unknown option $_opt (accepted: --watch, --no-watch, --selftest-full, --arch-gate, --capture); stopped" >&2; exit 2 ;;
        esac
    done
    export GOR_TIP_ONLY=1
    [ -z "${GOR_SELFTEST:-}" ] || { echo "--update inside the selftest is not allowed" >&2; exit 1; }
    local sync_dir branch sc_json
    branch="$(gor_sidecar_branch || true)"
    # Sidecarless: no ~/Downloads/gor-repo-sync is required. The gor-only tip is acquired into an own temp by the
    # module; the legacy fetch/pull/migrate/--existing path is gone. Capture queue lives in the project.
    local sc_mod="${GOR_SIDECARLESS_MODULE:-$project_root/tools/gor_sidecarless_update.py}"
    [ -f "$sc_mod" ] || { echo 'update: sidecarless module missing; stopped' >&2; exit 1; }
    # A push can land between reading the tip and acquiring it (agents push often). When the tip was read here (not pinned by the caller) and
    # prepare reports it moved, read the new tip and try again, up to 4 times; each try prints the tips so nothing is silent.
    local tip_pinned=0 prep_try=0 prep_err
    [ -n "${GOR_EXPECTED_TIP:-}" ] && tip_pinned=1
    # Owner 2026-12-14 23:53: a half-finished prepare from an interrupted run is cleared, one line, never a stop.
    if [ -f "$project_root/.gor-update-state.json" ]; then
        _old_pid=$( { sed -n 's/.*"owner_pid"[[:space:]]*:[[:space:]]*\([0-9][0-9]*\).*/\1/p' "$project_root/.gor-update-state.json" 2>/dev/null || true; } | head -1 )
        if [ -z "$_old_pid" ] || ! kill -0 "$_old_pid" 2>/dev/null; then
            rm -f "$project_root/.gor-update-state.json"
            echo "prepare: cleared stale state (no pid)" >&2
        fi
    fi
    prep_err=$(mktemp "$GOR_TMP_ROOT/prepare-err.XXXXXX") || prep_err=/dev/null
    while :; do
        if [ "$tip_pinned" = 0 ]; then
            # Owner 2026-12-15 03:01 (via main): reading the tip is an optimization, never a precondition. If the tree is
            # not a repo, has no origin or has no credentials, the read falls through and the fetch reports its own failure.
            GOR_EXPECTED_TIP=""
            gor_update_mark "resolving remote tip"
            _gor_tip_out=$(git -C "$project_root" ls-remote --heads origin "refs/heads/$branch" 2>&1) || _gor_tip_out=""
            GOR_EXPECTED_TIP=$(printf '%s\n' "$_gor_tip_out" | awk 'NR==1 && $1 ~ /^[0-9a-f]{40}$/ {print $1}')
            [ -n "$GOR_EXPECTED_TIP" ] || echo "update: remote tip not read from this tree; the fetch decides" >&2
            export GOR_EXPECTED_TIP
        fi
        gor_update_progress "acquiring gor-only tip (no sidecar) and draining project capture queue"
        if sc_json=$(/usr/bin/python3 "$sc_mod" prepare --project "$project_root" --expected-tip "$GOR_EXPECTED_TIP" --owner-pid "$$" --estimate-bytes "${GOR_UPDATE_ESTIMATE_BYTES:-515551232}" 2>"$prep_err"); then
            cat "$prep_err" >&2; break
        fi
        cat "$prep_err" >&2; prep_try=$((prep_try+1))
        if [ "$tip_pinned" = 0 ] && [ "$prep_try" -lt 4 ] && grep -q 'tip moved' "$prep_err" 2>/dev/null; then
            echo "update: the branch tip moved while acquiring (was ${GOR_EXPECTED_TIP:0:10}); reading the new tip and retrying ($prep_try/3)" >&2
            sleep 1; continue
        fi
        rm -f "$prep_err"; echo 'update: sidecarless prepare refused; nothing installed' >&2; exit 1
    done

    # Owner block dia-20261211-1415 item C, week 0: the delivery receipt is REPORTED, never enforced -
    # one line, read from the tag namespace of the same remote the tip came from. A missing receipt does
    # not stop the update here; refusing is the week-2 block. The tag is receipt/<tip sha12>.
    local receipt_sha12 receipt_ref
    receipt_sha12=$( { printf '%s' "${GOR_EXPECTED_TIP:-}" || true; } | cut -c1-12 )
    receipt_ref=""
    if [ -n "$receipt_sha12" ]; then
        receipt_ref=$( { git ls-remote --tags origin "refs/tags/receipt/$receipt_sha12" 2>/dev/null || true; } | awk 'NR==1 {print $2}' )
        [ -n "$receipt_ref" ] || receipt_ref=$( { git ls-remote --tags https://github.com/goreda/instinct.git "refs/tags/receipt/$receipt_sha12" 2>/dev/null || true; } | awk 'NR==1 {print $2}' )
    fi
    if [ -n "$receipt_ref" ]; then
        echo "receipt: present ${receipt_ref#refs/tags/}"
    else
        echo "receipt: absent"
    fi
    [ "$prep_err" = /dev/null ] || rm -f "$prep_err"
    # Parse the prepare report defensively: helper chatter or an empty/odd stdout must not abort the update. Take the last JSON object line;
    # if none parses, fall back to the state file prepare persisted (temp/token; source = temp/source). Readable error, never a bare traceback.
    gor_sc_field() {
        SC_JSON="$sc_json" SC_STATE="$project_root/.gor-update-state.json" /usr/bin/python3 - "$1" <<'GOR_SC_FIELD'
import json,os,sys
key=sys.argv[1];d=None
for line in reversed(os.environ.get("SC_JSON","").splitlines()):
    line=line.strip()
    if line.startswith("{"):
        try:d=json.loads(line);break
        except ValueError:pass
if d is None or key not in d:
    try:
        st=json.load(open(os.environ["SC_STATE"]));d={"temp":st["temp"],"token":st["token"],"source_root":os.path.join(st["temp"],"source")}
        print("update: prepare report unreadable ("+repr(os.environ.get("SC_JSON","")[:120])+"); using persisted state file",file=sys.stderr)
    except Exception as e:
        print("update: prepare produced no readable report and no state file ("+str(e)+"); stopped, nothing installed",file=sys.stderr);sys.exit(1)
print(d[key])
GOR_SC_FIELD
    }
    GOR_SOURCE_QUARANTINE=$(gor_sc_field source_root) || exit 1
    GOR_SC_TEMP=$(gor_sc_field temp) || exit 1
    GOR_SC_TOKEN=$(gor_sc_field token) || exit 1
    GOR_CAPTURE_QUARANTINE="$GOR_SC_TEMP/capture"
    unset GOR_SC_RESULT_QUEUED
    export GOR_SOURCE_QUARANTINE GOR_SC_TEMP GOR_SC_TOKEN GOR_CAPTURE_QUARANTINE GOR_CAPTURE_TIP_ONLY=1 GOR_SIDECARLESS=1
    # Failure before the exec: remove own temp + state, keep the sidecar and the queue. exec replaces the process, so this trap
    # never fires after a successful hand-off; the continuation owns finish.
    trap 'rc=$?; /usr/bin/python3 "$sc_mod" finish --project "$project_root" --owner-pid "$$" --install-ok 0 >/dev/null 2>&1 || true; gor_release_build_lock; gor_cleanup_snapshot; exit "$rc"' EXIT
    sync_dir="$GOR_SOURCE_QUARANTINE"
    local src_root="$sync_dir/archive/gor"
    [ -d "$src_root" ] || { echo "update: no archive/gor in the fetched branch" >&2; exit 1; }
    cp -p "$project_root/build.sh" "$project_root/.gor-last-working-build.sh" || exit 1
    gor_update_verdict "update: installing $(git -C "$sync_dir" rev-parse --short HEAD 2>/dev/null || echo unknown) from $branch"
    gor_update_progress "verifying release integrity"
    # A release whose bytes do not verify is not the release we fetched: refuse before the
    # backup, the confirmation prompts and the first write, so the installed tree and its
    # inventory are untouched. Previously this only warned ("check only; continuing") and the
    # run went on to install sources that then failed at a build gate, which is how the owner's
    # 2026-12-10 18:48 run left a new tree beside the old app.
    if ! gor_release_integrity_gate "$src_root"; then
        gor_update_kept_current_build "the fetched release did not verify"
    fi
    gor_update_progress "verifying delivery manifest against committed tree"
    # Blocking since 2026-12-11 (owner order via main): the four failure classes - a row without a
    # committed file, a row whose sha256 is not the committed blob, a tracked file with no row, a
    # deployed file with no manifest row - are each real corruption or a missed --emit, and the only
    # class that is benign (an uncommitted edit) cannot occur here because src_root is a clean checkout
    # of the fetched tip. A release whose manifest does not describe its own bytes is not installed.
    # Owner 2026-12-14 23:53: a tree check never refuses the install. The manifest comparison still runs and
    # still names what it found, as one warning line; the previous tree stays under .gor-backups.
    if [ -f "$src_root/Tests/Architecture/manifest_tree_test.py" ]; then
        _mt_out=$(mktemp "$GOR_TMP_ROOT/manifest-gate/out.XXXXXX") || _mt_out=/dev/null
        /usr/bin/python3 "$src_root/Tests/Architecture/manifest_tree_test.py" >"$_mt_out" 2>&1 || \
            gor_update_kept_current_build "manifest_tree_test: a listed file differs from the committed tree, or a tracked file has no delivery row"
        rm -f "$_mt_out"
    fi
    gor_update_progress "tree checks (install mode: the fast checks, no compile, no refusal)"
    # Owner 2026-12-14 23:53: fetch, check the tree, install, open. The checks never stop the install: the gate
    # runs only the fast tree checks in install mode, prints one line for the CI-only steps and one warning per
    # failed check, and returns 0 either way. Only a failed write stops this run.
    _dg_out=$(mktemp "$GOR_TMP_ROOT/delivery-gate/out.XXXXXX") || _dg_out=/dev/null
    _dg_rc=0
    /usr/bin/python3 "$src_root/Tests/Architecture/delivery_gate.py" "$src_root" --install >"$_dg_out" 2>&1 || _dg_rc=$?
    grep -E '^install mode: ' "$_dg_out" >&2 || true
    if [ "$_dg_rc" -ne 0 ]; then
        _dg_reason=$( { sed -n 's/^update: kept current build — //p' "$_dg_out" 2>/dev/null || true; } | head -1 )
        gor_update_kept_current_build "${_dg_reason:-a tree check failed (gate exit $_dg_rc)}"
    fi
    rm -f "$_dg_out"
    gor_update_progress "verifying the vendored tree against its lock"
    # Owner order via main 2026-12-13 19:30: a commit that writes into Packages/gorav has to record
    # the new hashes in the same commit. The tree check is the update-path half of that rule: it
    # catches the drift no matter who wrote it (a landing, a card that wrote a vendored file by
    # another path, or a hand commit), and it refuses before anything is installed.
    _vl_out=$(mktemp "$GOR_TMP_ROOT/vendor-lock-gate/out.XXXXXX") || _vl_out=/dev/null
    /usr/bin/python3 "$src_root/tools/sync-gorav-vendor.py" --check --dest "$src_root/Packages/gorav" >"$_vl_out" 2>&1 || \
        gor_update_kept_current_build "the vendored gorav tree and its source-lock.json disagree"
    rm -f "$_vl_out"
    gor_update_progress "verifying delivered commit/tree provenance"
    if ! /usr/bin/python3 - "$sync_dir" "$branch" "$src_root" <<'GOR_PRE_PROVENANCE'
import sys
sys.path.insert(0, sys.argv[3] + '/tools')
import gor_provenance as p
repo, branch, src = sys.argv[1:4]
try:
    tip = p.git(repo, 'rev-parse', 'origin/' + branch + '^{commit}').decode().strip()
    if tip != p.git(repo, 'rev-parse', 'HEAD^{commit}').decode().strip():
        raise p.Refusal('sidecar HEAD is not the fetched tip')
    p.verify_installed(repo, tip, src)
except p.Refusal as error:
    print('provenance REFUSED before install: ' + str(error), file=sys.stderr); sys.exit(1)
GOR_PRE_PROVENANCE
    then
        echo 'update provenance: delivered commit/tree could not be verified against the fetched bytes (check only; continuing)' >&2
        _gor_update_finding pre_install_provenance 'the delivered commit or tree could not be verified against the fetched bytes'
    fi
    # Minimal update: no installed baseline export or double package build.
    gor_update_progress "backing up and installing source tree"
    : > "$project_root/.gor-tree-changes" 2>/dev/null || true
    gor_install_tree "$src_root" "update"
    gor_update_progress "recording delivery provenance"
    if ! /usr/bin/python3 "$src_root/tools/gor_provenance.py" record-delivery "$sync_dir" "$project_root" "$branch"; then
        echo "update provenance: installed bytes do not match the delivered tree (check only; continuing). Pre-update backup under $backups_dir; undo with: bash build.sh --rollback" >&2
        _gor_update_finding record_delivery 'installed bytes do not match the delivered tree'
    fi
    cmp -s "$src_root/gor-capture-channel.py" "$project_root/gor-capture-channel.py" || { echo 'update: capture helper install/readback failed; build not started' >&2; exit 1; }
    _update_verdict=1  # a verdict is coming; the EXIT trap must not call this a stop before installing
    echo "update: source tree installed; the build that opens it runs next, and the one verdict line follows"
    gor_update_mark "restart into the installed build.sh (then: preflight, backup, inventory, build, DMG)"
    GOR_SNAPSHOT_OLD="${GOR_SNAPSHOT_PATH:-}" GOR_SNAPSHOT= GOR_SNAPSHOT_PATH= GOR_SNAPSHOT_ORIG= \
        GOR_BUILD_LOCK_HELD=1 exec bash "$project_root/build.sh" --update-build
    echo "update: re-exec failed" >&2
    exit 1
}

gor_install_architecture_assets() {
    local source_root="$1" staged relative
    [ -f "$source_root/docs/ARCHITECTURE.md" ] || { echo "architecture map missing from source" >&2; exit 1; }
    staged=$(mktemp -d "$GOR_TMP_ROOT/architecture-assets.XXXXXXXX") || exit 1
    mkdir -p "$staged/Sources" || exit 1
    for relative in Packages scripts tools architecture docs selftest-fixtures ffmpeg-provider.lock .swift-format plan models; do
        [ -e "$source_root/$relative" ] || { echo "architecture asset missing: $relative (looked for $source_root/$relative)" >&2; exit 1; }
        cp -Rp "$source_root/$relative" "$staged/$relative" || exit 1
    done
    # The staged gate imports this code closure relative to its own __file__.
    # Its manifest/station/menu/integrity data still come from --root below.
    mkdir -p "$staged/Tests/Structure" || exit 1
    for relative in Tests/Structure/threed_split.py Tests/Structure/section_source.py; do
        [ -f "$source_root/$relative" ] || { echo "architecture asset missing: $relative (looked for $source_root/$relative)" >&2; exit 1; }
        cp -p "$source_root/$relative" "$staged/$relative" || exit 1
    done
    /usr/bin/python3 - "$source_root" "$staged" <<'GOR_ARCH_STAGE' || exit 1
from pathlib import Path
import sys
source, staged = map(Path, sys.argv[1:])
for path in staged.rglob('*'):
    if path.is_file():
        original = source / path.relative_to(staged)
        if path.read_bytes() != original.read_bytes() or path.stat().st_mode & 0o777 != original.stat().st_mode & 0o777:
            raise SystemExit('architecture staging bytes/mode mismatch')
GOR_ARCH_STAGE
    # Fail closed (2026-12-10, same class as the update-path gate): a staged overlay whose
    # bytes do not verify is not this release's overlay. Return 2, a code the caller treats as
    # fatal, so the run stops before gor_install_tree instead of warning and carrying on.
    # An empty or absent project tree is not an integrity failure: --root above is the SOURCE, so
    # a first bootstrap (nothing installed yet) still reaches install. Only bytes that fail the
    # staged check are fatal.
    if [ "${GOR_UPDATE_ARCH_GATE:-0}" = 1 ] && ! /usr/bin/python3 "$staged/scripts/arch_check.py" --root "$source_root" --integrity-only; then
        echo 'architecture bootstrap: staged gate failed; install refused, nothing changed' >&2
        _gor_update_finding architecture_bootstrap 'the staged architecture assets failed the integrity-only gate; nothing was installed'
        rm -rf "$staged"
        return 2
    fi
    # The bootstrap/partial-overlay path used to run only the integrity-only check above, so the delivery gate
    # chain never saw the tree it was installing from: the owner's 2026-12-14 run went through this path and its
    # log carries no "delivery gate" line at all. Same chain, same verdicts, same place: before the first write.
    # It runs against the SOURCE tree (the staged overlay is a subset: no Sources, no Tests beyond two files).
    if [ "${GOR_UPDATE_ARCH_GATE:-0}" = 1 ]; then
        # Block 2468 G1 (owner 2026-12-15 02:28, architect 02:40): the install path is fetch, install,
        # compile, open. This chain refuses nothing there (the install has two exits, "installed" and
        # "nothing changed"), so it is not the owner's step: named as not run, never silently passed.
        gor_update_progress "running the delivery gate chain (architecture bootstrap) before the first write"
        _dg_out=$(mktemp "$GOR_TMP_ROOT/delivery-gate/out.XXXXXX") || _dg_out=/dev/null
        _dg_rc=0
        /usr/bin/python3 "$source_root/Tests/Architecture/delivery_gate.py" "$source_root" >"$_dg_out" 2>&1 || _dg_rc=$?
        if [ "$_dg_rc" -eq 1 ]; then
            # PROBE, first run only: this path has never run the chain, so a refusal here would stop the
            # owner's install on a verdict no target host has ever produced. The chain's own lines are
            # printed, the run continues, and the verdict lands in the next delivery - the card that says
            # so is architecture/bootstrap-gate-probe-card.md, in this same commit. This is not a
            # report-only label: it names itself, it expires at the next delivery, and it records a finding.
            echo 'delivery gate PROBE on this host: FAIL - the chain failed on the source tree; this run continues (first run on this path, verdict lands in the next delivery)' >&2
            { grep -E '^(FAIL    |NOT_RUN |delivery gate:)' "$_dg_out" | sort -u | tail -16 | sed 's/^/    /' >&2; } || true
            _gor_update_finding architecture_bootstrap_gate 'PROBE: the delivery gate chain failed on the source tree; this run continued, the next delivery refuses'
            printf 'gate\t%s\tPROBE_FAIL\tnot_run=-\t%s\n' "architecture-bootstrap-$(date -u +%Y%m%dT%H%M%SZ)" 'chain failed; continued (probe)' \
                >> "${GOR_STATE_FILE:-$project_root/.gor-install-state.tsv}"
        elif [ "$_dg_rc" -ne 0 ]; then
            _dg_notrun=$(sed -n 's/^NOT_RUN \([a-z_]*\): \(.*\)$/\1 (\2)/p' "$_dg_out" | paste -sd'; ' -)
            _dg_names=$(sed -n 's/^NOT_RUN \([a-z_]*\): .*/\1/p' "$_dg_out" | paste -sd, -)
            echo "architecture bootstrap: delivery gate INCOMPLETE on this host; not run: ${_dg_notrun:-none named}; the install continues" >&2
            printf 'gate\t%s\tINCOMPLETE\tnot_run=%s\t%s\n' "architecture-bootstrap-$(date -u +%Y%m%dT%H%M%SZ)" "${_dg_names:--}" "$(echo "$_dg_notrun" | tr '\t' ' ')" \
                >> "${GOR_STATE_FILE:-$project_root/.gor-install-state.tsv}"
        else
            echo 'architecture bootstrap: delivery gate PASS (every step ran and passed) before the first write' >&2
            printf 'gate\t%s\tPASS\tnot_run=-\t%s\n' "architecture-bootstrap-$(date -u +%Y%m%dT%H%M%SZ)" \
                >> "${GOR_STATE_FILE:-$project_root/.gor-install-state.tsv}"
        fi
        rm -f "$_dg_out"
    else
        echo 'architecture bootstrap: delivery gate chain not run (bash build.sh --update --arch-gate runs it)'
    fi
    gor_install_tree "$staged" "architecture-bootstrap"
    [ -d "$project_root/Packages" ] || mkdir -p "$project_root/Packages"
    printf '%s\n' 'Packages installed (M1 empty fixture; no GorKit target)' >> "$project_root/.gor-architecture-last.txt"
    for relative in scripts/arch-check.sh scripts/arch_check.py scripts/linux-model-tests.py Tests/Structure/threed_split.py Tests/Structure/section_source.py docs/ARCHITECTURE.md .swift-format plan/QUEUE.md; do
        cmp -s "$source_root/$relative" "$project_root/$relative" || { echo "architecture asset readback failed: $relative (source $source_root/$relative, project $project_root/$relative)" >&2; exit 1; }
    done
    rm -rf "$staged" # this invocation's private staged overlay only
}
# retire.tsv authority (owner order 2026-12-11 02:33, via block 0240-add A): the previous-list
# walk above can only reach paths that list still carries, so a file an older overlay installed
# and a later delivery dropped after the list was rewritten could never be retired at all. That
# hole was in the installer before any rename; the CGorExport rename is only how it surfaced.
# This function decides from retire.tsv alone, and its bound is the whole safety of it: it never
# retires a path the delivery still carries, and never a path retire.tsv does not name.
# Undo comes from the install's own backup: the caller adds these paths to it_gone, and the backup
# step below that point copies every it_gone path into .gor-backups, journals it as deleted in
# changes.txt and records its sha256, so --rollback restores the bytes.
# Prints one line per path it looked at: "retire<TAB>path<TAB>why" or "keep<TAB>path<TAB>why".
gor_retire_named() {
    local project="$1" delivery="$2" retire="$3" delivered="$4" rel reason commit dir dir_files df
    [ -f "$retire" ] || return 0
    [ -f "$delivery" ] || return 0
    while IFS=$'\t' read -r rel reason commit || [ -n "$rel" ]; do
        [ -n "$rel" ] || continue
        [ "$rel" = path ] && continue
        case "$rel" in '#'*) continue ;; esac
        case "$rel" in /*|*..*|*'*'*|*'?'*) continue ;; esac
        if [ -z "$reason" ] || [ -z "$commit" ]; then
            printf 'keep\t%s\tskipped\tretire.tsv row carries no reason and commit\n' "$rel"; continue
        fi
        if awk -F'\t' -v p="$rel" '$1==p {found=1} END{exit found?0:1}' "$delivery"; then
            printf 'keep\t%s\tcarried\tthis delivery still carries it\n' "$rel"; continue
        fi
        if [ -f "$delivered" ] && grep -Fxq -- "$rel" "$delivered"; then
            printf 'keep\t%s\tcarried\tthe staged delivery carries it\n' "$rel"; continue
        fi
        if [ -L "$project/$rel" ]; then
            printf 'keep\t%s\tskipped\ta symlink is never retired\n' "$rel"; continue
        fi
        case "$rel" in
            */)
                # A directory row - trailing slash - is a human decision to remove what an older
                # install left behind: the four Tests/ suites on the owner's 2026-12-11 tree that no
                # delivery row carries and that the previous-list walk cannot reach, because that
                # list has already forgotten them. The row expands to the files actually on disk,
                # refuses the whole directory when this delivery carries anything under it, and
                # names every file so the backup, the journal and --rollback see each one.
                dir="${rel%/}"
                case "$dir" in /*|*..*|*'*'*|*'?'*) continue ;; esac
                if [ -L "$project/$dir" ]; then
                    printf 'keep\t%s\tskipped\ta symlink is never retired\n' "$rel"; continue
                fi
                if [ ! -d "$project/$dir" ]; then
                    printf 'keep\t%s\tabsent\tnot present under the project root\n' "$rel"; continue
                fi
                if awk -F'\t' -v p="$dir/" 'index($1,p)==1 {found=1} END{exit found?0:1}' "$delivery"; then
                    printf 'keep\t%s\tcarried\tthis delivery still carries a file under it\n' "$rel"; continue
                fi
                dir_files=0
                while IFS= read -r df; do
                    [ -n "$df" ] || continue
                    case "$df" in */__pycache__/*) continue ;; esac
                    if [ -f "$delivered" ] && grep -Fxq -- "$df" "$delivered"; then
                        printf 'keep\t%s\tcarried\tthe staged delivery carries it\n' "$df"; continue
                    fi
                    dir_files=$((dir_files + 1))
                    printf 'retire\t%s\tremoved\t%s (%s)\n' "$df" "$reason" "$commit"
                done < <( cd "$project" && find "$dir" -type f 2>/dev/null | LC_ALL=C sort )
                [ "$dir_files" -gt 0 ] || printf 'keep\t%s\tabsent\tno file under it on this tree\n' "$rel"
                continue
                ;;
        esac
        if [ -d "$project/$rel" ]; then
            printf 'keep\t%s\tskipped\ta directory is never retired; its files are named one by one\n' "$rel"; continue
        fi
        if [ ! -f "$project/$rel" ]; then
            printf 'keep\t%s\tabsent\tnot present under the project root\n' "$rel"; continue
        fi
        printf 'retire\t%s\tremoved\t%s (%s)\n' "$rel" "$reason" "$commit"
    done < "$retire"
}

# A retired file can leave its parent standing empty, and an empty folder is still a folder to
# whoever looks at it: the CGorExport rename left Sources/CGorExport/include and then
# Sources/CGorExport standing once the files went, and the owner reported the folder as still
# installed. So each retired path's parent goes too, one level at a time, only while it is empty,
# only below a top-level tree, and never through a symlink. An empty directory holds no bytes, so
# the backup has nothing to copy; --rollback recreates it through the mkdir -p it already does
# when it restores the files that lived there. Prints one line per directory it removed:
# "dir<TAB>path<TAB>why".
gor_retire_empty_dirs() {
    local project="$1"; shift
    local rel dir
    for rel in "$@"; do
        dir=$(dirname "$rel")
        while [ -n "$dir" ] && [ "$dir" != "." ] && [ "$dir" != "/" ]; do
            case "$dir" in
                */*) : ;;
                *) break ;;
            esac
            [ -d "$project/$dir" ] || break
            [ -L "$project/$dir" ] && break
            [ -z "$(ls -A "$project/$dir" 2>/dev/null)" ] || break
            rmdir "$project/$dir" 2>/dev/null || break
            printf 'dir\t%s\tempty after its retired files went\n' "$dir"
            dir=$(dirname "$dir")
        done
    done
}

# ── gor_selftest (176b): the kit tests itself on the Mac. One command, no
#    eyes needed; every result is a PASS/FAIL line; ends with one paste-back
#    line and the one manual check. Child builds are ordinary build.sh runs
#    (no recursion: GOR_SELFTEST guards --selftest/--update). ───────────────
gor_st_wait_source_lock() {
    local n=0
    while [ -d "${GOR_SRC:-$project_root}/.gor-source.lock" ] && [ "$n" -lt 360 ]; do sleep 0.5; n=$((n+1)); done
    [ ! -d "${GOR_SRC:-$project_root}/.gor-source.lock" ]
}
# Disposable clone of the COMPLETE source tree for isolated pre-swap legs (tools/candidate_gate.py clone-tree: APFS clone-only, excludes only generated state).
gor_st_clone_tree() { /usr/bin/python3 "${GOR_ST_HARNESS:-$project_root}/tools/candidate_gate.py" clone-tree "$1" "$2"; }

gor_selftest() {
    local selftest_mode="${1:-lifetime}"
    # The delivery legs always qualify the shipping mpv backend. Optional GorAV
    # evidence is separate and can never change t1/l1-l4 or block an update.
    local requested_test_engine="${GOR_ENGINE:-mpv}"
    export GOR_ENGINE=mpv
    [ -z "${GOR_SELFTEST:-}" ] || { echo "selftest: recursive invocation refused" >&2; exit 1; }
    export GOR_SELFTEST=1
    # 199dn explicit test context (defaults unchanged = the installed app and project).
    # GOR_ST_* are set only by the pre-swap gate: exact app/bin/source root/results paths, no bundle-id or IPC-socket selection.
    local st_root="${GOR_ST_ROOT:-$project_root}" st_prebuilt="${GOR_ST_PREBUILT:-0}"
    local hn_root="${GOR_ST_HARNESS:-$st_root}"   # harness (scripts/helpers that DRIVE the test) vs st_root (source/product UNDER test)
    if [ "$st_prebuilt" != 1 ]; then
        gor_release_build_lock   # child builds take the build lock individually (176 item 1)
        # --update-build inherited this flag across an exec with the SAME pid.
        # Selftest children have new pids and must acquire their own locks.
        unset GOR_BUILD_LOCK_HELD
    fi
    local app="${GOR_ST_APP:-$project_root/gor.app}"
    local bin="${GOR_ST_BIN:-$app/Contents/MacOS/gor}"
    local qlog="$HOME/Library/Logs/gor/quit-debug.log"
    local buildlog="${GOR_ST_BUILDLOG:-$project_root/.gor-selftest-build.log}"
    local results="${GOR_ST_RESULTS:-$project_root/.gor-selftest-last.txt}"
    # helpers that hardcode the installed root get the context through the environment, never a patched identity
    export GOR_TEST_APP="$app" GOR_TEST_BIN="$bin" GOR_TEST_ROOT="$st_root"
    local pass=0 fail=0 skips=0 t0 s
    local skip_names=()
    local -a pass_names=() fail_names=()
    local ran_names failed_names
    t0=$(date +%s)
    # Keep previous feature failures visible as historical evidence, never as this run's verdict.
    local prior_features=""
    if [ -f "$results" ]; then
        prior_features=$(sed -n -E 's/^HISTORICAL (FAIL .*)/\1/p; /^FAIL (r[1-4]-|v[1-3]-|vr-|av-|ipd-)/p' "$results" | sort -u)
    fi
    : > "$results"
    if [ -f "$st_root/.gor-architecture-last.txt" ]; then cat "$st_root/.gor-architecture-last.txt" >> "$results"; fi
    if [ -n "$prior_features" ]; then
        printf '%s\n' 'HISTORICAL open feature failures from previous run (not rerun in lifecycle-only mode):' >> "$results"
        printf '%s\n' "$prior_features" | sed 's/^/HISTORICAL /' >> "$results"
    fi
    update_results_fresh=true
    : > "$buildlog"
    { printf 'Swift toolchain: '; swift --version; } >> "$buildlog" 2>&1 || true
    local uid pattern vpat
    uid=$(id -u)
    pattern="^$(printf '%s' "$bin" | sed 's/[][\.^$*+?(){}|]/\\&/g')([[:space:]]|$)"
    vpat="$(printf '%s' "$project_root/Resources/vendor" | sed 's/[][\.^$*+?(){}|]/\\&/g')"
    local store_not_run=false
    st_note() { echo "$*"; printf '%s\n' "$*" >> "$results"; }
    st_pass() { st_note "PASS $1${2:+  ($2)}"; pass=$((pass+1)); pass_names+=("$1"); }
    st_fail() { st_note "FAIL $1: $2"; fail=$((fail+1)); fail_names+=("$1"); }
    # A check this mode does not run is counted, never left as a bare note. On the owner's
    # 2026-12-11 run the closing line read "SELFTEST FAIL 3/4" while only one check was red and
    # 21 were not run at all: the denominator was the checks that decided, not the checks
    # planned, and nothing on the line said so.
    st_skip() { st_note "SKIP $1: $2"; skips=$((skips+1)); skip_names+=("$1"); }
    st_running() { local p; p=$(/usr/bin/python3 "$hn_root/tools/axes_acceptance.py" --list-interactive "$bin") || return 0; [ -n "$p" ]; }
    st_wait_running() { local n=0; while [ "$n" -lt $(( $1 * 2 )) ]; do st_running && return 0; sleep 0.5; n=$((n+1)); done; return 1; }
    st_wait_gone()    { local n=0; while [ "$n" -lt $(( $1 * 2 )) ]; do st_running || return 0; sleep 0.5; n=$((n+1)); done; return 1; }
    st_helpers_alive() { pgrep -u "$uid" -f "$vpat" >/dev/null 2>&1; }
    st_quit() { local out rc=0; out=$(/usr/bin/python3 "$hn_root/tools/axes_acceptance.py" --stop-interactive "$bin" 2>&1) || rc=$?; st_note "$out"; return "$rc"; }

    # Coverage of this gate, stated rather than implied: the manifest is generated from
    # build.sh by tools/test_gate_manifest.py, so it cannot claim more than the gate runs.
    # A suite being ungated is recorded in architecture/test-gate.tsv, not enforced here;
    # what fails is drift, when the committed manifest and the tree disagree.
    local gate_out gate_rc=0
    if [ -f "$st_root/tools/test_gate_manifest.py" ]; then
        gate_out=$(/usr/bin/python3 "$st_root/tools/test_gate_manifest.py" --root "$st_root" --check 2>&1) || gate_rc=$?
    else
        gate_out="test gate coverage: manifest tool absent at $st_root/tools/test_gate_manifest.py (not checked)"
        gate_rc=0
    fi
    printf '%s\n' "$gate_out" | while IFS= read -r line; do st_note "$line"; done
    if [ "$gate_rc" != 0 ]; then
        st_fail test-gate-manifest "the committed manifest does not match the tree (regenerate with tools/test_gate_manifest.py --write)"
    fi

    # 176d: stop before any lifecycle launch if the actual vendor rejects EOF IPC.
    local mpv_options
    if ! mpv_options=$("$project_root/Resources/vendor/mpv/bin/mpv" --list-options 2>>"$buildlog") ||
       ! grep -Eq '^[[:space:]]*--input-ipc-client([[:space:]]|$)' <<< "$mpv_options"; then
        st_fail lifeline-vendor-option "input-ipc-client unavailable; stopped, no fallback"
        return 1
    fi

    # --update already completed its build before entering this function.
    # Standalone selftests build once; never double-build an update.
    s=$(date +%s)
    local t1_build_ok=true
    if [ "${update_mode:-false}" != true ]; then
        /usr/bin/python3 "$hn_root/tools/gor_step.py" "selftest build" bash "$st_root/build.sh" --no-launch >>"$buildlog" 2>&1 || t1_build_ok=false
    fi
    if [ "$t1_build_ok" = true ]; then
        st_quit || return 1
        # arch196e E1 collection runs inside this release's normal update, before gor launches.
        if [ "${update_mode:-false}" = true ]; then
            local e1_rc=0 e1_out
            e1_out=$(/usr/bin/python3 "$st_root/tools/vision_e1_probe.py" 2>&1) || e1_rc=$?
            printf '%s\n' "$e1_out" | while IFS= read -r line; do st_note "$line"; done
            st_note "E1 collector_exit=$e1_rc (independent from application acceptance)"
        fi
        open -g -n "$app" --args --gor-no-activate || true
        if st_wait_running 120; then st_pass t1-build-launch "$(( $(date +%s) - s ))s"
        else st_fail t1-build-launch "app did not start after the build"; fi
    else st_fail t1-build-launch "build failed (see .gor-selftest-build.log)"; fi

    # capture health after t1: no new capture-failed flags in the sidecar
    local sync_dir_st; sync_dir_st="$(gor_sidecar)"
    if [ -d "$sync_dir_st" ]; then
        gor_st_wait_source_lock || true
        if ls "$sync_dir_st"/capture-failed.* >/dev/null 2>&1; then
            st_fail capture-after-t1 "capture-failed flag present in $sync_dir_st (see capture.log)"
        else
            st_pass capture-after-t1
        fi
    fi

    # ZoomClamp: out of the A group (owner 2026-12-15 05:31). The rail now stops one design pad short of the edge,
    # and that pad is font-dependent: pad = metrics.capH * padRatio (Style.swift:492, :94) and metrics builds a
    # CTFont (:978). This harness is fontless - it compiles only Style.swift's chrome geometry - so `designPad` is
    # not in scope and the harness cannot compile; a fixed pad would make the case measure a constant instead of the
    # product. It returns to this group when the harness can build the font and its expectations carry 2*pad:
    # architecture/zoom-clamp-harness-font-capable-card.md.
    st_note "NOT_RUN zoom-clamp: Tests/ZoomClamp/run.py needs a font-capable harness (the rail's pad is metrics.capH x padRatio and this harness is fontless); see architecture/zoom-clamp-harness-font-capable-card.md"
    # CropDecision (Tests/gorTests): the crop decision rule is pure (CropDetector.mayDecide) and its tests are the
    # only thing that proves an interim batch cannot decide and a short sample set cannot decide. Until this line
    # the suite had a runner-less row (test-gate: no_runner) and no receipt ever showed it, which is the same shape
    # as a gate reporting on something it never ran. The runner path and st_pass share one line on purpose:
    # tools/test_gate_manifest.py classifies a suite only from the line that names Tests/<suite>/.
    if [ ! -f "$st_root/Tests/gorTests/run.sh" ]; then
        st_note "NOT_RUN gor-tests: Tests/gorTests/run.sh is not in this tree"
    elif ! command -v swift >/dev/null 2>&1; then
        st_note "NOT_RUN gor-tests: no Swift toolchain on PATH (Tests/gorTests/run.sh needs swift test)"
    elif /bin/sh "$st_root/Tests/gorTests/run.sh" >>"$results" 2>&1; then st_pass gor-tests "crop decision: interim never decides, 12-sample floor, two thirds"
    else
        st_fail gor-tests "see fixture output above"
    fi
    # UI containment (Tests/UIContainment): the harness landed 2026-12-17 with its golden table, but
    # nothing ran it - its test-gate row read NOT_NAMED / runner_not_called, which is the shape of a gate
    # that is written, committed and run by nobody. It is Python only, so it runs here on any host. It
    # answers exit 3 (NOT_RUN) while the zoom/rotate/chrome work is excluded from the tree, and that is a
    # recorded note, not a red tree. The runner path and the note share one line on purpose:
    # tools/test_gate_manifest.py classifies a suite only from the line that names Tests/<suite>/.
    if [ ! -f "$st_root/Tests/UIContainment/run.py" ]; then
        st_note "NOT_RUN ui-containment: Tests/UIContainment/run.py is not in this tree"
    elif /usr/bin/python3 "$st_root/Tests/UIContainment/run.py" >>"$results" 2>&1; then st_pass ui-containment "pads 19, product and panel frames measured"
    else
        # Exit 3 is the one code that is a note: the subject the case measures is not in the tree, and the
        # reason is written above it. Every other code - 1 and 2 included - is a red step: a rule the harness
        # checks was broken, and a note would hide that exactly the way a silent green does.
        ui_rc=$?
        if [ "$ui_rc" = 3 ]; then
            st_note "NOT_RUN ui-containment: Tests/UIContainment/run.py exit 3 (the subject is absent; reason line above, never a pass)"
        elif [ "$ui_rc" = 2 ]; then
            # Exit 2 is the host, not the tree: the product and the panel frames are measured on the Mac through
            # the product, and a host without a compiler cannot. A missing compiler is not a rule violation.
            st_note "NOT_RUN ui-containment: Tests/UIContainment/run.py exit 2 - the product or the panel frames were not measured on this host (no compiler); a Mac measures them"
        else
            st_fail ui-containment "Tests/UIContainment/run.py exit $ui_rc - see its reason line above"
        fi
    fi
    # check-vendor-manifest: the vendored gorav Package.swift's four invariants against the tree it
    # ships with - M1 every target's path is a directory, M2 every product names a target that exists,
    # M3 every file the pin adds is compiled by the target that owns its directory, M4 no exclude
    # escapes its target. Nothing ran this check: not build.sh, not the workflows, so a hand edit to
    # the vendored manifest could break a target and no receipt would say so.
    # RULE, from a mistake measured 2026-12-16: this tool's defaults are misleading, so every caller
    # passes --package, --pin and --tree explicitly. A bare run resolves them against the working
    # directory, and --tree archive/gor makes every target path look missing, because the vendored
    # manifest's paths are relative to the package directory, not to the project root. Neither shape
    # is a red tree; both are a wrong reading. Passed explicitly, the check reads the same three files
    # from a checkout and from an installed tree.
    if /usr/bin/python3 "$st_root/tools/check-vendor-manifest.py" \
        --package "$st_root/Packages/gorav/Package.swift" \
        --pin "$st_root/gorav-197d-pin.json" \
        --tree "$st_root/Packages/gorav" >>"$results" 2>&1; then st_pass vendor-manifest-check "M1 target paths, M2 products, M3 pin added_files, M4 excludes"
    else
        st_fail vendor-manifest-check "see fixture output above"
    fi
    # Ungated suites, named so a red is visible instead of silent. tools/test_gate_manifest.py read
    # 243 suites as NOT_NAMED on this tree; the ones below are the suites this harness carries files
    # for. A suite that is green on this tree becomes a VERDICT and can refuse the install; a suite
    # whose pin is already red in the line this harness came from stays report-only (st_note), with
    # the measured reason on the FAIL line, until its pin is fixed.
    # CacheKeyMemo: the render key memo: one tick does not call PrepareSupport. Its test-gate row read no_runner until this line. VERDICT.
    if /usr/bin/python3 "$st_root/Tests/CacheKeyMemo/cache_key_memo_test.py" >>"$results" 2>&1; then st_pass cache-key-memo "the render key memo: one tick does not call PrepareSupport"
    else
        st_fail cache-key-memo "see fixture output above"
    fi
    # DarwinTypecheck: the C1 view member names read out of the Python declaration. Its test-gate row read no_runner until this line. VERDICT.
    if /usr/bin/python3 "$st_root/Tests/DarwinTypecheck/darwin_typecheck_test.py" >>"$results" 2>&1; then st_pass darwin-typecheck "the C1 view member names read out of the Python declaration"
    else
        st_fail darwin-typecheck "see fixture output above"
    fi
    # DepthTemporalEMA: the temporal depth EMA wiring. Its test-gate row read no_runner until this line. VERDICT.
    if /usr/bin/python3 "$st_root/Tests/DepthTemporalEMA/depth_temporal_ema_test.py" >>"$results" 2>&1; then st_pass depth-temporal-ema "the temporal depth EMA wiring"
    else
        st_fail depth-temporal-ema "see fixture output above"
    fi
    # NunifPipeline: the nunif pipeline row. Its test-gate row read no_runner until this line. VERDICT.
    if /usr/bin/python3 "$st_root/Tests/NunifPipeline/nunif_pipeline_test.py" >>"$results" 2>&1; then st_pass nunif-pipeline "the nunif pipeline row"
    else
        st_fail nunif-pipeline "see fixture output above"
    fi
    # TemporalDepth: the temporal depth wiring in ShotPrepareAssembly. Its test-gate row read no_runner until this line. VERDICT.
    if /usr/bin/python3 "$st_root/Tests/TemporalDepth/temporal_depth_test.py" >>"$results" 2>&1; then st_pass temporal-depth "the temporal depth wiring in ShotPrepareAssembly"
    else
        st_fail temporal-depth "see fixture output above"
    fi
    # UpdatePlayingGuard: the update guard: order, fatal call, eight checks. Its test-gate row read no_runner until this line. VERDICT.
    if /usr/bin/python3 "$st_root/Tests/UpdatePlayingGuard/guard_test.py" >>"$results" 2>&1; then st_pass update-playing-guard "the update guard: order, fatal call, eight checks"
    else
        st_fail update-playing-guard "see fixture output above"
    fi
    # UpdateProgress: the whole-update beat starts before update_mode. Its test-gate row read no_runner until this line. VERDICT.
    if /usr/bin/python3 "$st_root/Tests/UpdateProgress/gor_step_test.py" >>"$results" 2>&1; then st_pass update-progress "the whole-update beat starts before update_mode"
    else
        st_fail update-progress "see fixture output above"
    fi
    # PrepareCooperativePause: the compile leg's three-valued verdict. Its test-gate row read no_runner until this line. VERDICT.
    if /usr/bin/python3 "$st_root/Tests/PrepareCooperativePause/cooperative_pause_test.py" >>"$results" 2>&1; then st_pass prepare-cooperative-pause "the compile leg's three-valued verdict"
    else
        st_fail prepare-cooperative-pause "see fixture output above"
    fi
    # RenderPrefsReader: the render prefs reader's section window. Its test-gate row read no_runner until this line. VERDICT.
    if /usr/bin/python3 "$st_root/Tests/RenderPrefsReader/render_prefs_reader_test.py" >>"$results" 2>&1; then st_pass render-prefs-reader "the render prefs reader's section window"
    else
        st_fail render-prefs-reader "see fixture output above"
    fi
    # SphericalTag: the spherical tag's own section window, not its station's. Its test-gate row read no_runner until this line. VERDICT.
    if /usr/bin/python3 "$st_root/Tests/SphericalTag/spherical_tag_test.py" >>"$results" 2>&1; then st_pass spherical-tag "the spherical tag's own section window, not its station's"
    else
        st_fail spherical-tag "see fixture output above"
    fi
    # ThreeDSynthMethod: the 3D synth method row. Its test-gate row read no_runner until this line. VERDICT.
    if /usr/bin/python3 "$st_root/Tests/ThreeDSynthMethod/synth_method_test.py" >>"$results" 2>&1; then st_pass threed-synth-method "the 3D synth method row"
    else
        st_fail threed-synth-method "see fixture output above"
    fi
    # Structure: the split helper's windows and its 12 mutants. Its test-gate row read no_runner until this line. VERDICT.
    if /usr/bin/python3 "$st_root/Tests/Structure/threed-split-helper-test.py" >>"$results" 2>&1; then st_pass threed-split-helper "the split helper's windows and its 12 mutants"
    else
        st_fail threed-split-helper "see fixture output above"
    fi
    # DepthPrepareMath: REPORT-ONLY, and the reason is measured, not assumed: its text pins (min pairs 16, rint half-even, 64x64 nearest, +inf mask) are absent from DepthPrepareMath.swift in this tree and in the line the harness came from.
    if /usr/bin/python3 "$st_root/Tests/DepthPrepareMath/depth_prepare_math_test.py" >>"$results" 2>&1; then
        st_note "PASS ungated DepthPrepareMath"
    else
        st_note "FAIL ungated DepthPrepareMath: rc=$? - its text pins (min pairs 16, rint half-even, 64x64 nearest, +inf mask) are absent from DepthPrepareMath.swift in this tree and in the line the harness came from"
    fi
    # ThreeDOutputLook: REPORT-ONLY, and the reason is measured, not assumed: its anaglyph pin reads the plan and output-mode files, and that text lives in Sources/gor/ThreeD/Render.swift in both trees.
    if /usr/bin/python3 "$st_root/Tests/ThreeDOutputLook/three_d_output_look_test.py" >>"$results" 2>&1; then
        st_note "PASS ungated ThreeDOutputLook"
    else
        st_note "FAIL ungated ThreeDOutputLook: rc=$? - its anaglyph pin reads the plan and output-mode files, and that text lives in Sources/gor/ThreeD/Render.swift in both trees"
    fi
    # ThreeDThermalGate: REPORT-ONLY, and the reason is measured, not assumed: it reads // BEGIN relocated markers and neither tree writes them (0 occurrences in both).
    if /usr/bin/python3 "$st_root/Tests/ThreeDThermalGate/three_d_thermal_gate_test.py" >>"$results" 2>&1; then
        st_note "PASS ungated ThreeDThermalGate"
    else
        st_note "FAIL ungated ThreeDThermalGate: rc=$? - it reads // BEGIN relocated markers and neither tree writes them (0 occurrences in both)"
    fi
    # HiddenFontRetypeset: REPORT-ONLY, and the reason is measured, not assumed: it reads Sources/gor/IPTV.swift, absent in this tree, in the line it came from and at the owner's commit.
    if /usr/bin/python3 "$st_root/Tests/HiddenFontRetypeset/hidden_font_test.py" >>"$results" 2>&1; then
        st_note "PASS ungated HiddenFontRetypeset"
    else
        st_note "FAIL ungated HiddenFontRetypeset: rc=$? - it reads Sources/gor/IPTV.swift, absent in this tree, in the line it came from and at the owner's commit"
    fi
    # StoreAcceptance: REPORT-ONLY, and the reason is measured, not assumed: two pins are red in both trees: the AppDelegate.swift:2796 main-actor install and the 65-case matrix line.
    if /usr/bin/python3 "$st_root/Tests/StoreAcceptance/store_acceptance_test.py" >>"$results" 2>&1; then
        st_note "PASS ungated StoreAcceptance"
    else
        st_note "FAIL ungated StoreAcceptance: rc=$? - two pins are red in both trees: the AppDelegate.swift:2796 main-actor install and the 65-case matrix line"
    fi
    # MagnetRowIdentity: REPORT-ONLY, and the reason is measured, not assumed: its hard-coded sha256 of the scratch row text no longer matches (run.py:33).
    if /usr/bin/python3 "$st_root/Tests/MagnetRowIdentity/run.py" >>"$results" 2>&1; then
        st_note "PASS ungated MagnetRowIdentity"
    else
        st_note "FAIL ungated MagnetRowIdentity: rc=$? - its hard-coded sha256 of the scratch row text no longer matches (run.py:33)"
    fi
    # HeadTrackVisionOnce (head_track_vision_once_test.py): REPORT-ONLY: the head-track once path compiles shipped source. It needs a Swift toolchain, so it says NOT_RUN
    # with its reason where there is none.
    if [ -z "$(command -v swiftc 2>/dev/null || true)" ]; then
        st_note "NOT_RUN ungated HeadTrackVisionOnce: no Swift toolchain on PATH"
    elif /usr/bin/python3 "$st_root/Tests/HeadTrackVisionOnce/head_track_vision_once_test.py" >>"$results" 2>&1; then
        st_note "PASS ungated HeadTrackVisionOnce"
    else
        st_note "FAIL ungated HeadTrackVisionOnce: rc=$? (head_track_vision_once_test.py)"
    fi
    # Harness (test_rollback_drill.py): REPORT-ONLY: the rollback drill's refusal paths. It needs a Swift toolchain, so it says NOT_RUN
    # with its reason where there is none.
    if [ -z "$(command -v swiftc 2>/dev/null || true)" ]; then
        st_note "NOT_RUN ungated Harness: no Swift toolchain on PATH"
    elif /usr/bin/python3 "$st_root/Tests/Harness/RollbackDrill/test_rollback_drill.py" >>"$results" 2>&1; then
        st_note "PASS ungated Harness"
    else
        st_note "FAIL ungated Harness: rc=$? (test_rollback_drill.py)"
    fi
    # Harness (camera_effects_test.py): REPORT-ONLY: the screen-camera effects stub against the product methods. It needs a Swift toolchain, so it says NOT_RUN
    # with its reason where there is none.
    if [ -z "$(command -v swiftc 2>/dev/null || true)" ]; then
        st_note "NOT_RUN ungated Harness: no Swift toolchain on PATH"
    elif /usr/bin/python3 "$st_root/Tests/Harness/ScreenCamera/camera_effects_test.py" >>"$results" 2>&1; then
        st_note "PASS ungated Harness"
    else
        st_note "FAIL ungated Harness: rc=$? (camera_effects_test.py)"
    fi
    # Harness (watchdog_recovery_test.py): REPORT-ONLY: the watchdog recovery deadline and its precondition. It needs a Swift toolchain, so it says NOT_RUN
    # with its reason where there is none.
    if [ -z "$(command -v swiftc 2>/dev/null || true)" ]; then
        st_note "NOT_RUN ungated Harness: no Swift toolchain on PATH"
    elif /usr/bin/python3 "$st_root/Tests/Harness/ScreenCamera/watchdog_recovery_test.py" >>"$results" 2>&1; then
        st_note "PASS ungated Harness"
    else
        st_note "FAIL ungated Harness: rc=$? (watchdog_recovery_test.py)"
    fi
    # Second pass over the ungated suites: every suite the gate recorded NOT_NAMED is named
    # below, so nothing under Tests/ is silently counted as green. Report-only this round,
    # because 72 of the 79 runners are already red on this host (measured 2026-12-16: 5 green,
    # 72 red, 2 needing a command this host lacks) and a blocking step on a red that predates
    # this branch would refuse the owner's install for something the branch did not break.
    # Three shapes:
    #   - a suite with a runner: the runner is called; PASS or FAIL is printed with the reason
    #     measured here, so a red is visible in the receipt instead of absent from it.
    #   - a suite with test files and no runner: NOT_RUN with the count, because there is no
    #     entry point to call. Giving each of those a runner is the next item, not this one.
    #   - a suite with neither: NOT_RUN, named, because it was invisible before.
    # Serial cost measured on this host with millisecond timing: 14.4s for the 77 runners, the
    # slowest being Architecture at 3.4s. An earlier figure of 119s was wrong: it summed
    # per-suite wall times taken at one-second resolution during a parallel run. Parallel does not
    # help at this size (P=4 measured 17s, P=8 16s against 14.4s serial), so the calls stay serial.
    # Architecture: 46 test file(s), runner Tests/Architecture/run.py.
    if /usr/bin/python3 "$st_root/Tests/Architecture/run.py" >>"$results" 2>&1; then
        st_note "PASS ungated Architecture"
    else
        st_note "FAIL ungated Architecture: rc=$? - rc=1, no FAIL line printed"
    fi
    # AspectReset: 0 test file(s), runner Tests/AspectReset/run.py.
    if /usr/bin/python3 "$st_root/Tests/AspectReset/run.py" >>"$results" 2>&1; then
        st_note "PASS ungated AspectReset"
    else
        st_note "FAIL ungated AspectReset: rc=$? - needs a Swift toolchain, which this host does not have"
    fi
    # AudioDeviceHandoff: 2 test file(s), runner Tests/AudioDeviceHandoff/run.py.
    # measured 2026-12-16: it created Tests/AudioDeviceHandoff/results/ with two .swift files when called, so it is not called from the selftest until it
    # uses a scratch directory; a suite that dirties the delivered tree is a defect of its own.
    st_note "NOT_RUN ungated AudioDeviceHandoff: it created Tests/AudioDeviceHandoff/results/ with two .swift files when run, so calling it would leave the tree dirty"
    # AudioMenu: 0 test file(s), runner Tests/AudioMenu/run.py.
    if /usr/bin/python3 "$st_root/Tests/AudioMenu/run.py" >>"$results" 2>&1; then
        st_note "PASS ungated AudioMenu"
    else
        st_note "FAIL ungated AudioMenu: rc=$? - rc=1, no FAIL line printed"
    fi
    # AutoSBSFit: 0 test file(s), runner Tests/AutoSBSFit/run.py.
    if /usr/bin/python3 "$st_root/Tests/AutoSBSFit/run.py" >>"$results" 2>&1; then
        st_note "PASS ungated AutoSBSFit"
    else
        st_note "FAIL ungated AutoSBSFit: rc=$? - rc=1, no FAIL line printed"
    fi
    # BlinkEntryRouting: 0 test file(s), runner Tests/BlinkEntryRouting/run.py.
    if /usr/bin/python3 "$st_root/Tests/BlinkEntryRouting/run.py" >>"$results" 2>&1; then
        st_note "PASS ungated BlinkEntryRouting"
    else
        st_note "FAIL ungated BlinkEntryRouting: rc=$? - rc=1, no FAIL line printed"
    fi
    # BlinkRecognizer: 0 test file(s), runner Tests/BlinkRecognizer/run.sh.
    if /bin/sh "$st_root/Tests/BlinkRecognizer/run.sh" >>"$results" 2>&1; then
        st_note "PASS ungated BlinkRecognizer"
    else
        st_note "FAIL ungated BlinkRecognizer: rc=$? - reads Sources/gor/Camera/BlinkEpisodes.swift, which this tree does not carry"
    fi
    # BlinkRoute: 2 test file(s), runner Tests/BlinkRoute/run.sh.
    if /bin/sh "$st_root/Tests/BlinkRoute/run.sh" >>"$results" 2>&1; then
        st_note "PASS ungated BlinkRoute"
    else
        st_note "FAIL ungated BlinkRoute: rc=$? - needs a Swift toolchain, which this host does not have"
    fi
    # ClipModifiers: 0 test file(s), runner Tests/ClipModifiers/run.py.
    if /usr/bin/python3 "$st_root/Tests/ClipModifiers/run.py" >>"$results" 2>&1; then
        st_note "PASS ungated ClipModifiers"
    else
        st_note "FAIL ungated ClipModifiers: rc=$? - needs a Swift toolchain, which this host does not have"
    fi
    # ConsumerContracts: 0 test file(s), runner Tests/ConsumerContracts/run.py.
    if /usr/bin/python3 "$st_root/Tests/ConsumerContracts/run.py" >>"$results" 2>&1; then
        st_note "PASS ungated ConsumerContracts"
    else
        st_note "FAIL ungated ConsumerContracts: rc=$? - rc=1, no FAIL line printed"
    fi
    # Crop199bd: 0 test file(s), runner Tests/Crop199bd/run.py.
    if /usr/bin/python3 "$st_root/Tests/Crop199bd/run.py" >>"$results" 2>&1; then
        st_note "PASS ungated Crop199bd"
    else
        st_note "FAIL ungated Crop199bd: rc=$? - rc=1, no FAIL line printed"
    fi
    # CropManualFollowthrough: 0 test file(s), runner Tests/CropManualFollowthrough/run.py.
    if /usr/bin/python3 "$st_root/Tests/CropManualFollowthrough/run.py" >>"$results" 2>&1; then
        st_note "PASS ungated CropManualFollowthrough"
    else
        st_note "FAIL ungated CropManualFollowthrough: rc=$? - rc=1, no FAIL line printed"
    fi
    # CropMenuTitle: 0 test file(s), runner Tests/CropMenuTitle/run.py.
    if /usr/bin/python3 "$st_root/Tests/CropMenuTitle/run.py" >>"$results" 2>&1; then
        st_note "PASS ungated CropMenuTitle"
    else
        st_note "FAIL ungated CropMenuTitle: rc=$? - rc=1, no FAIL line printed"
    fi
    # CropOwner: 0 test file(s), runner Tests/CropOwner/run.sh.
    if /bin/sh "$st_root/Tests/CropOwner/run.sh" >>"$results" 2>&1; then
        st_note "PASS ungated CropOwner"
    else
        st_note "FAIL ungated CropOwner: rc=$? - needs a Swift toolchain, which this host does not have"
    fi
    # CursorSpaces: 0 test file(s), runner Tests/CursorSpaces/run.py.
    if /usr/bin/python3 "$st_root/Tests/CursorSpaces/run.py" >>"$results" 2>&1; then
        st_note "PASS ungated CursorSpaces"
    else
        st_note "FAIL ungated CursorSpaces: rc=$? - rc=1, no FAIL line printed"
    fi
    # DiskBudget: 0 test file(s), runner Tests/DiskBudget/run.py.
    if /usr/bin/python3 "$st_root/Tests/DiskBudget/run.py" >>"$results" 2>&1; then
        st_note "PASS ungated DiskBudget"
    else
        st_note "FAIL ungated DiskBudget: rc=$? - needs a Swift toolchain, which this host does not have"
    fi
    # DiskLawD2: 0 test file(s), runner Tests/DiskLawD2/run.py.
    # measured 2026-12-16: it rewrote Tests/DiskLawD2/RESULTS.json when called, so it is not called from the selftest until it
    # uses a scratch directory; a suite that dirties the delivered tree is a defect of its own.
    st_note "NOT_RUN ungated DiskLawD2: it rewrote Tests/DiskLawD2/RESULTS.json when run, so calling it would leave the tree dirty"
    # DisplayHeadroom: 0 test file(s), runner Tests/DisplayHeadroom/run.py.
    if /usr/bin/python3 "$st_root/Tests/DisplayHeadroom/run.py" >>"$results" 2>&1; then
        st_note "PASS ungated DisplayHeadroom"
    else
        st_note "FAIL ungated DisplayHeadroom: rc=$? - needs a Swift toolchain, which this host does not have"
    fi
    # FirstClick: 0 test file(s), runner Tests/FirstClick/run.py.
    if /usr/bin/python3 "$st_root/Tests/FirstClick/run.py" >>"$results" 2>&1; then
        st_note "PASS ungated FirstClick"
    else
        st_note "FAIL ungated FirstClick: rc=$? - reads Sources/gor/SpineUI.swift, which this tree does not carry"
    fi
    # FullscreenPiPTransitionTick: 0 test file(s), runner Tests/FullscreenPiPTransitionTick/run.py.
    if /usr/bin/python3 "$st_root/Tests/FullscreenPiPTransitionTick/run.py" >>"$results" 2>&1; then
        st_note "PASS ungated FullscreenPiPTransitionTick"
    else
        st_note "FAIL ungated FullscreenPiPTransitionTick: rc=$? - rc=1, no FAIL line printed"
    fi
    # GeometryTransitions: 0 test file(s), runner Tests/GeometryTransitions/run.py.
    if /usr/bin/python3 "$st_root/Tests/GeometryTransitions/run.py" >>"$results" 2>&1; then
        st_note "PASS ungated GeometryTransitions"
    else
        st_note "FAIL ungated GeometryTransitions: rc=$? - needs a Swift toolchain, which this host does not have"
    fi
    # GorAV: 1 test file, runner Tests/GorAV/check.py. The register reads the vendored gorav sources
    # only (19 rows, one per place the video path can stop before a frame); it builds nothing.
    if /usr/bin/python3 "$st_root/Tests/GorAV/check.py" >>"$results" 2>&1; then
        st_note "PASS ungated GorAV"
    else
        st_note "FAIL ungated GorAV: rc=$? - a video-path gate moved or a refused throw came back"
    fi
    # GorAVFacade: 0 test file(s), runner Tests/GorAVFacade/run.py.
    if /usr/bin/python3 "$st_root/Tests/GorAVFacade/run.py" >>"$results" 2>&1; then
        st_note "PASS ungated GorAVFacade"
    else
        st_note "FAIL ungated GorAVFacade: rc=$? - rc=1, no FAIL line printed"
    fi
    # IconBarFit: 0 test file(s), runner Tests/IconBarFit/run.py.
    if /usr/bin/python3 "$st_root/Tests/IconBarFit/run.py" >>"$results" 2>&1; then
        st_note "PASS ungated IconBarFit"
    else
        st_note "FAIL ungated IconBarFit: rc=$? - reads Sources/gor/UI/IconBarFit.swift, which this tree does not carry"
    fi
    # LiveCaptionBlocks: 0 test file(s), runner Tests/LiveCaptionBlocks/run.py.
    if /usr/bin/python3 "$st_root/Tests/LiveCaptionBlocks/run.py" >>"$results" 2>&1; then
        st_note "PASS ungated LiveCaptionBlocks"
    else
        st_note "FAIL ungated LiveCaptionBlocks: rc=$? - rc=1, no FAIL line printed"
    fi
    # LiveCaptionDiagnostics: 0 test file(s), runner Tests/LiveCaptionDiagnostics/run.py.
    if /usr/bin/python3 "$st_root/Tests/LiveCaptionDiagnostics/run.py" >>"$results" 2>&1; then
        st_note "PASS ungated LiveCaptionDiagnostics"
    else
        st_note "FAIL ungated LiveCaptionDiagnostics: rc=$? - needs a Swift toolchain, which this host does not have"
    fi
    # LiveCaptionStartup: 0 test file(s), runner Tests/LiveCaptionStartup/run.py.
    if /usr/bin/python3 "$st_root/Tests/LiveCaptionStartup/run.py" >>"$results" 2>&1; then
        st_note "PASS ungated LiveCaptionStartup"
    else
        st_note "FAIL ungated LiveCaptionStartup: rc=$? - needs a Swift toolchain, which this host does not have"
    fi
    # LongClosure: 1 test file(s), runner Tests/LongClosure/run.sh.
    if /bin/sh "$st_root/Tests/LongClosure/run.sh" >>"$results" 2>&1; then
        st_note "PASS ungated LongClosure"
    else
        st_note "FAIL ungated LongClosure: rc=$? - reads Sources/gor/Camera/HeadPose.swift, which this tree does not carry"
    fi
    # LongClosureChain: 0 test file(s), runner Tests/LongClosureChain/run.sh.
    if /bin/sh "$st_root/Tests/LongClosureChain/run.sh" >>"$results" 2>&1; then
        st_note "PASS ungated LongClosureChain"
    else
        st_note "FAIL ungated LongClosureChain: rc=$? - reads Sources/gor/Camera/HeadPose.swift, which this tree does not carry"
    fi
    # MenuCasing: 0 test file(s), runner Tests/MenuCasing/run.py.
    if /usr/bin/python3 "$st_root/Tests/MenuCasing/run.py" >>"$results" 2>&1; then
        st_note "PASS ungated MenuCasing"
    else
        st_note "FAIL ungated MenuCasing: rc=$? - rc=1, no FAIL line printed"
    fi
    # MenuExactTitles: 0 test file(s), runner Tests/MenuExactTitles/run.py.
    if /usr/bin/python3 "$st_root/Tests/MenuExactTitles/run.py" >>"$results" 2>&1; then
        st_note "PASS ungated MenuExactTitles"
    else
        st_note "FAIL ungated MenuExactTitles: rc=$? - rc=1, no FAIL line printed"
    fi
    # MenuShortcuts: 0 test file(s), runner Tests/MenuShortcuts/run.py.
    if /usr/bin/python3 "$st_root/Tests/MenuShortcuts/run.py" >>"$results" 2>&1; then
        st_note "PASS ungated MenuShortcuts"
    else
        st_note "FAIL ungated MenuShortcuts: rc=$? - rc=1, no FAIL line printed"
    fi
    # MenuStructure: 2 test file(s), runner Tests/MenuStructure/run.py.
    if /usr/bin/python3 "$st_root/Tests/MenuStructure/run.py" >>"$results" 2>&1; then
        st_note "PASS ungated MenuStructure"
    else
        st_note "FAIL ungated MenuStructure: rc=$? - rc=1, no FAIL line printed"
    fi
    # NativeTrackMenu: 0 test file(s), runner Tests/NativeTrackMenu/run.py.
    if /usr/bin/python3 "$st_root/Tests/NativeTrackMenu/run.py" >>"$results" 2>&1; then
        st_note "PASS ungated NativeTrackMenu"
    else
        st_note "FAIL ungated NativeTrackMenu: rc=$? - needs a Swift toolchain, which this host does not have"
    fi
    # OverlayGeometryTiming: 0 test file(s), runner Tests/OverlayGeometryTiming/run.py.
    if /usr/bin/python3 "$st_root/Tests/OverlayGeometryTiming/run.py" >>"$results" 2>&1; then
        st_note "PASS ungated OverlayGeometryTiming"
    else
        st_note "FAIL ungated OverlayGeometryTiming: rc=$? - needs a Swift toolchain, which this host does not have"
    fi
    # OverlayTickGate: 0 test file(s), runner Tests/OverlayTickGate/run.py.
    if /usr/bin/python3 "$st_root/Tests/OverlayTickGate/run.py" >>"$results" 2>&1; then
        st_note "PASS ungated OverlayTickGate"
    else
        st_note "FAIL ungated OverlayTickGate: rc=$? - needs a Swift toolchain, which this host does not have"
    fi
    # PiPCropAspect: 0 test file(s), runner Tests/PiPCropAspect/run.py.
    if /usr/bin/python3 "$st_root/Tests/PiPCropAspect/run.py" >>"$results" 2>&1; then
        st_note "PASS ungated PiPCropAspect"
    else
        st_note "FAIL ungated PiPCropAspect: rc=$? - rc=1, no FAIL line printed"
    fi
    # PiPDirectionalCorners: 0 test file(s), runner Tests/PiPDirectionalCorners/run.py.
    if /usr/bin/python3 "$st_root/Tests/PiPDirectionalCorners/run.py" >>"$results" 2>&1; then
        st_note "PASS ungated PiPDirectionalCorners"
    else
        st_note "FAIL ungated PiPDirectionalCorners: rc=$? - needs a Swift toolchain, which this host does not have"
    fi
    # PiPFullscreenSync: 0 test file(s), runner Tests/PiPFullscreenSync/run.py.
    if /usr/bin/python3 "$st_root/Tests/PiPFullscreenSync/run.py" >>"$results" 2>&1; then
        st_note "PASS ungated PiPFullscreenSync"
    else
        st_note "FAIL ungated PiPFullscreenSync: rc=$? - rc=1, no FAIL line printed"
    fi
    # PiPNormalIsolation: 0 test file(s), runner Tests/PiPNormalIsolation/run.py.
    if /usr/bin/python3 "$st_root/Tests/PiPNormalIsolation/run.py" >>"$results" 2>&1; then
        st_note "PASS ungated PiPNormalIsolation"
    else
        st_note "FAIL ungated PiPNormalIsolation: rc=$? - rc=1, no FAIL line printed"
    fi
    # PiPSubtitleTypography: 0 test file(s), runner Tests/PiPSubtitleTypography/run.py.
    if /usr/bin/python3 "$st_root/Tests/PiPSubtitleTypography/run.py" >>"$results" 2>&1; then
        st_note "PASS ungated PiPSubtitleTypography"
    else
        st_note "FAIL ungated PiPSubtitleTypography: rc=$? - needs a Swift toolchain, which this host does not have"
    fi
    # PiPWrapping: 0 test file(s), runner Tests/PiPWrapping/run.py.
    if /usr/bin/python3 "$st_root/Tests/PiPWrapping/run.py" >>"$results" 2>&1; then
        st_note "PASS ungated PiPWrapping"
    else
        st_note "FAIL ungated PiPWrapping: rc=$? - needs a Swift toolchain, which this host does not have"
    fi
    # PiPZoom: 0 test file(s), runner Tests/PiPZoom/run.py.
    if /usr/bin/python3 "$st_root/Tests/PiPZoom/run.py" >>"$results" 2>&1; then
        st_note "PASS ungated PiPZoom"
    else
        st_note "FAIL ungated PiPZoom: rc=$? - rc=1, no FAIL line printed"
    fi
    # PictureInPicture: 0 test file(s), runner Tests/PictureInPicture/run.py.
    if /usr/bin/python3 "$st_root/Tests/PictureInPicture/run.py" >>"$results" 2>&1; then
        st_note "PASS ungated PictureInPicture"
    else
        st_note "FAIL ungated PictureInPicture: rc=$? - rc=1, no FAIL line printed"
    fi
    # PipFullscreen: 1 test file(s), runner Tests/PipFullscreen/run.py.
    if /usr/bin/python3 "$st_root/Tests/PipFullscreen/run.py" >>"$results" 2>&1; then
        st_note "PASS ungated PipFullscreen"
    else
        st_note "FAIL ungated PipFullscreen: rc=$? - needs a Swift toolchain, which this host does not have"
    fi
    # PipWindowMenuGate: 0 test file(s), runner Tests/PipWindowMenuGate/run.py.
    if /usr/bin/python3 "$st_root/Tests/PipWindowMenuGate/run.py" >>"$results" 2>&1; then
        st_note "PASS ungated PipWindowMenuGate"
    else
        st_note "FAIL ungated PipWindowMenuGate: rc=$? - needs a Swift toolchain, which this host does not have"
    fi
    # PreparedLiveEdit: 1 test file(s), runner Tests/PreparedLiveEdit/run.py.
    if /usr/bin/python3 "$st_root/Tests/PreparedLiveEdit/run.py" >>"$results" 2>&1; then
        st_note "PASS ungated PreparedLiveEdit"
    else
        st_note "FAIL ungated PreparedLiveEdit: rc=$? - rc=1, no FAIL line printed"
    fi
    # Runner: 1 test file(s), runner Tests/Runner/run.py.
    if /usr/bin/python3 "$st_root/Tests/Runner/run.py" >>"$results" 2>&1; then
        st_note "PASS ungated Runner"
    else
        st_note "FAIL ungated Runner: rc=$? - rc=0, no FAIL line printed"
    fi
    # SBSOpen: 0 test file(s), runner Tests/SBSOpen/run.py.
    if /usr/bin/python3 "$st_root/Tests/SBSOpen/run.py" >>"$results" 2>&1; then
        st_note "PASS ungated SBSOpen"
    else
        st_note "FAIL ungated SBSOpen: rc=$? - needs a Swift toolchain, which this host does not have"
    fi
    # SBSPacking: 0 test file(s), runner Tests/SBSPacking/run.sh.
    if /bin/sh "$st_root/Tests/SBSPacking/run.sh" >>"$results" 2>&1; then
        st_note "PASS ungated SBSPacking"
    else
        st_note "FAIL ungated SBSPacking: rc=$? - reads Tests/SBSPacking/../../Sources/gor/Stereo/StereoDetection.swift, which this tree does not carry"
    fi
    # ShortcutRouting: 1 test file(s), runner Tests/ShortcutRouting/run.py.
    if /usr/bin/python3 "$st_root/Tests/ShortcutRouting/run.py" >>"$results" 2>&1; then
        st_note "PASS ungated ShortcutRouting"
    else
        st_note "FAIL ungated ShortcutRouting: rc=$? - needs a Swift toolchain, which this host does not have"
    fi
    # SingleEyeAspect: 0 test file(s), runner Tests/SingleEyeAspect/run.sh.
    if /bin/sh "$st_root/Tests/SingleEyeAspect/run.sh" >>"$results" 2>&1; then
        st_note "PASS ungated SingleEyeAspect"
    else
        st_note "FAIL ungated SingleEyeAspect: rc=$? - needs a Swift toolchain, which this host does not have"
    fi
    # SmoothChrome: 1 test file(s), runner Tests/SmoothChrome/run.py.
    if /usr/bin/python3 "$st_root/Tests/SmoothChrome/run.py" >>"$results" 2>&1; then
        st_note "PASS ungated SmoothChrome"
    else
        st_note "FAIL ungated SmoothChrome: rc=$? - needs a Swift toolchain, which this host does not have"
    fi
    # StatusHUDPlacement: 0 test file(s), runner Tests/StatusHUDPlacement/run.py.
    if /usr/bin/python3 "$st_root/Tests/StatusHUDPlacement/run.py" >>"$results" 2>&1; then
        st_note "PASS ungated StatusHUDPlacement"
    else
        st_note "FAIL ungated StatusHUDPlacement: rc=$? - needs a Swift toolchain, which this host does not have"
    fi
    # StereoMetadata: 0 test file(s), runner Tests/StereoMetadata/run.py.
    if /usr/bin/python3 "$st_root/Tests/StereoMetadata/run.py" >>"$results" 2>&1; then
        st_note "PASS ungated StereoMetadata"
    else
        st_note "FAIL ungated StereoMetadata: rc=$? - rc=1, no FAIL line printed"
    fi
    # StereoTypography: 0 test file(s), runner Tests/StereoTypography/run.py.
    if /usr/bin/python3 "$st_root/Tests/StereoTypography/run.py" >>"$results" 2>&1; then
        st_note "PASS ungated StereoTypography"
    else
        st_note "FAIL ungated StereoTypography: rc=$? - needs a Swift toolchain, which this host does not have"
    fi
    # SubtitleMenuControls: 0 test file(s), runner Tests/SubtitleMenuControls/run.py.
    if /usr/bin/python3 "$st_root/Tests/SubtitleMenuControls/run.py" >>"$results" 2>&1; then
        st_note "PASS ungated SubtitleMenuControls"
    else
        st_note "FAIL ungated SubtitleMenuControls: rc=$? - needs a Swift toolchain, which this host does not have"
    fi
    # SubtitleSelection: the cue selection rule - latest start wins, the rest named in suppressedCueIndices,
    # equal starts to the first in track order, nothing merged, zero-length neither covers nor suppresses,
    # empty past the last cue. Reads source shape and applies the rule; it does not run the renderer, compile
    # Swift or observe a frame, and the file says so. Its own red arm replays the corpus with the tie flipped
    # and requires exactly the tie cases to fail. VERDICT: a landing that moves the rule goes red here.
    if /usr/bin/python3 "$st_root/Tests/SubtitleSelection/selection_rule_test.py" >>"$results" 2>&1; then st_pass subtitle-selection "the cue selection rule, with its own red arm"
    else
        st_fail subtitle-selection "see fixture output above"
    fi
    # SubtitleModeScale: 0 test file(s), runner Tests/SubtitleModeScale/run.py.
    if /usr/bin/python3 "$st_root/Tests/SubtitleModeScale/run.py" >>"$results" 2>&1; then
        st_note "PASS ungated SubtitleModeScale"
    else
        st_note "FAIL ungated SubtitleModeScale: rc=$? - needs a Swift toolchain, which this host does not have"
    fi
    # SubtitlePosition199bd: 0 test file(s), runner Tests/SubtitlePosition199bd/run.py.
    if /usr/bin/python3 "$st_root/Tests/SubtitlePosition199bd/run.py" >>"$results" 2>&1; then
        st_note "PASS ungated SubtitlePosition199bd"
    else
        st_note "FAIL ungated SubtitlePosition199bd: rc=$? - needs a Swift toolchain, which this host does not have"
    fi
    # SubtitlePositionPresets: 0 test file(s), runner Tests/SubtitlePositionPresets/run.py.
    if /usr/bin/python3 "$st_root/Tests/SubtitlePositionPresets/run.py" >>"$results" 2>&1; then
        st_note "PASS ungated SubtitlePositionPresets"
    else
        st_note "FAIL ungated SubtitlePositionPresets: rc=$? - rc=1, no FAIL line printed"
    fi
    # SubtitleRegression: 0 test file(s), runner Tests/SubtitleRegression/run.py.
    if /usr/bin/python3 "$st_root/Tests/SubtitleRegression/run.py" >>"$results" 2>&1; then
        st_note "PASS ungated SubtitleRegression"
    else
        st_note "FAIL ungated SubtitleRegression: rc=$? - needs a Swift toolchain, which this host does not have"
    fi
    # SubtitleSizePersistence: 0 test file(s), runner Tests/SubtitleSizePersistence/run.py.
    if /usr/bin/python3 "$st_root/Tests/SubtitleSizePersistence/run.py" >>"$results" 2>&1; then
        st_note "PASS ungated SubtitleSizePersistence"
    else
        st_note "FAIL ungated SubtitleSizePersistence: rc=$? - needs a Swift toolchain, which this host does not have"
    fi
    # SwiftAPINames: 0 test file(s), runner Tests/SwiftAPINames/run.py.
    if /usr/bin/python3 "$st_root/Tests/SwiftAPINames/run.py" >>"$results" 2>&1; then
        st_note "PASS ungated SwiftAPINames"
    else
        st_note "FAIL ungated SwiftAPINames: rc=$? - reads Sources/gor/AppDelegate.swift, which this tree does not carry"
    fi
    # ThreeDCornerTune: 0 test file(s), runner Tests/ThreeDCornerTune/run.py.
    if /usr/bin/python3 "$st_root/Tests/ThreeDCornerTune/run.py" >>"$results" 2>&1; then
        st_note "PASS ungated ThreeDCornerTune"
    else
        st_note "FAIL ungated ThreeDCornerTune: rc=$? - needs a Swift toolchain, which this host does not have"
    fi
    # ThreeDState: 0 test file(s), runner Tests/ThreeDState/run.py.
    if /usr/bin/python3 "$st_root/Tests/ThreeDState/run.py" >>"$results" 2>&1; then
        st_note "PASS ungated ThreeDState"
    else
        st_note "FAIL ungated ThreeDState: rc=$? - needs a Swift toolchain, which this host does not have"
    fi
    # UpdateMenu: 0 test file(s), runner Tests/UpdateMenu/run.py.
    if /usr/bin/python3 "$st_root/Tests/UpdateMenu/run.py" >>"$results" 2>&1; then
        st_note "PASS ungated UpdateMenu"
    else
        st_note "FAIL ungated UpdateMenu: rc=$? - rc=1, no FAIL line printed"
    fi
    # UserSizePiPSnap: 0 test file(s), runner Tests/UserSizePiPSnap/run.py.
    if /usr/bin/python3 "$st_root/Tests/UserSizePiPSnap/run.py" >>"$results" 2>&1; then
        st_note "PASS ungated UserSizePiPSnap"
    else
        st_note "FAIL ungated UserSizePiPSnap: rc=$? - rc=1, no FAIL line printed"
    fi
    # VR180Restore: 0 test file(s), runner Tests/VR180Restore/run.sh.
    if /bin/sh "$st_root/Tests/VR180Restore/run.sh" >>"$results" 2>&1; then
        st_note "PASS ungated VR180Restore"
    else
        st_note "FAIL ungated VR180Restore: rc=$? - reads Tests/VR180Restore/../../Sources/gor/Stereo/StereoDetection.swift, which this tree does not carry"
    fi
    # VR191CRoll: 3 test file(s), runner Tests/VR191CRoll/run.py.
    if /usr/bin/python3 "$st_root/Tests/VR191CRoll/run.py" >>"$results" 2>&1; then
        st_note "PASS ungated VR191CRoll"
    else
        st_note "FAIL ungated VR191CRoll: rc=$? - rc=1, no FAIL line printed"
    fi
    # VendorSync: 0 test file(s), runner Tests/VendorSync/run.py.
    if /usr/bin/python3 "$st_root/Tests/VendorSync/run.py" >>"$results" 2>&1; then
        st_note "PASS ungated VendorSync"
    else
        st_note "FAIL ungated VendorSync: rc=$? - rc=0, no FAIL line printed"
    fi
    # VideoFormatCycle: 0 test file(s), runner Tests/VideoFormatCycle/run.py.
    if /usr/bin/python3 "$st_root/Tests/VideoFormatCycle/run.py" >>"$results" 2>&1; then
        st_note "PASS ungated VideoFormatCycle"
    else
        st_note "FAIL ungated VideoFormatCycle: rc=$? - rc=1, no FAIL line printed"
    fi
    # VideoFormats: 0 test file(s), runner Tests/VideoFormats/run.py.
    if /usr/bin/python3 "$st_root/Tests/VideoFormats/run.py" >>"$results" 2>&1; then
        st_note "PASS ungated VideoFormats"
    else
        st_note "FAIL ungated VideoFormats: rc=$? - needs a Swift toolchain, which this host does not have"
    fi
    # VisiblePictureStates: 0 test file(s), runner Tests/VisiblePictureStates/run.py.
    if /usr/bin/python3 "$st_root/Tests/VisiblePictureStates/run.py" >>"$results" 2>&1; then
        st_note "PASS ungated VisiblePictureStates"
    else
        st_note "FAIL ungated VisiblePictureStates: rc=$? - needs a Swift toolchain, which this host does not have"
    fi
    # WT: 2 test file(s), runner Tests/WT/run.py.
    if /usr/bin/python3 "$st_root/Tests/WT/run.py" >>"$results" 2>&1; then
        st_note "PASS ungated WT"
    else
        st_note "FAIL ungated WT: rc=$? - rc=0, no FAIL line printed"
    fi
    # WhisperSilence: 0 test file(s), runner Tests/WhisperSilence/run.py.
    if /usr/bin/python3 "$st_root/Tests/WhisperSilence/run.py" >>"$results" 2>&1; then
        st_note "PASS ungated WhisperSilence"
    else
        st_note "FAIL ungated WhisperSilence: rc=$? - rc=0, no FAIL line printed"
    fi
    # WindowActivationRoute: 0 test file(s), runner Tests/WindowActivationRoute/run.py.
    if /usr/bin/python3 "$st_root/Tests/WindowActivationRoute/run.py" >>"$results" 2>&1; then
        st_note "PASS ungated WindowActivationRoute"
    else
        st_note "FAIL ungated WindowActivationRoute: rc=$? - needs a Swift toolchain, which this host does not have"
    fi
    # WindowCorners: 2 test file(s), runner Tests/WindowCorners/run.py.
    if /usr/bin/python3 "$st_root/Tests/WindowCorners/run.py" >>"$results" 2>&1; then
        st_note "PASS ungated WindowCorners"
    else
        st_note "FAIL ungated WindowCorners: rc=$? - needs a Swift toolchain, which this host does not have"
    fi
    # WindowHelpMenus: 0 test file(s), runner Tests/WindowHelpMenus/run.py.
    if /usr/bin/python3 "$st_root/Tests/WindowHelpMenus/run.py" >>"$results" 2>&1; then
        st_note "PASS ungated WindowHelpMenus"
    else
        st_note "FAIL ungated WindowHelpMenus: rc=$? - needs a Swift toolchain, which this host does not have"
    fi
    # WindowMenuRouting: 0 test file(s), runner Tests/WindowMenuRouting/run.py.
    if /usr/bin/python3 "$st_root/Tests/WindowMenuRouting/run.py" >>"$results" 2>&1; then
        st_note "PASS ungated WindowMenuRouting"
    else
        st_note "FAIL ungated WindowMenuRouting: rc=$? - rc=1, no FAIL line printed"
    fi
    # WindowRoundTrip: 0 test file(s), runner Tests/WindowRoundTrip/run.py.
    if /usr/bin/python3 "$st_root/Tests/WindowRoundTrip/run.py" >>"$results" 2>&1; then
        st_note "PASS ungated WindowRoundTrip"
    else
        st_note "FAIL ungated WindowRoundTrip: rc=$? - needs a Swift toolchain, which this host does not have"
    fi
    # Tests/Archive/: 2 test file(s), no run.py/run.sh/selftest.sh entry point.
    st_note "NOT_RUN ungated Archive: 2 python files and no single entry point; a runner for this suite has to be written"
    # Tests/ArchiveCSV/: 3 test file(s), no run.py/run.sh/selftest.sh entry point.
    st_note "NOT_RUN ungated ArchiveCSV: 3 python files and no single entry point; a runner for this suite has to be written"
    # Tests/AutoUpdate/: 2 test file(s), no run.py/run.sh/selftest.sh entry point.
    st_note "NOT_RUN ungated AutoUpdate: 2 python files and no single entry point; a runner for this suite has to be written"
    # AxisSteps: 1 test file(s); the entry is Tests/AxisSteps/axis_steps_test.py, named by Tests/AxisSteps/suite.entry.
    if /usr/bin/python3 "$st_root/Tests/AxisSteps/axis_steps_test.py" >>"$results" 2>&1; then
        st_note "PASS ungated AxisSteps"
    else
        st_note "FAIL ungated AxisSteps: rc=$? - rc=1, no FAIL line printed"
    fi
    # BuildInclusion: 1 test file(s); the entry is Tests/BuildInclusion/test_build_inclusion.py, named by Tests/BuildInclusion/suite.entry.
    if /usr/bin/python3 "$st_root/Tests/BuildInclusion/test_build_inclusion.py" >>"$results" 2>&1; then
        st_note "PASS ungated BuildInclusion"
    else
        st_note "FAIL ungated BuildInclusion: rc=$? - rc=1, no FAIL line printed"
    fi
    # Tests/CameraPipUI/: 2 test file(s), no run.py/run.sh/selftest.sh entry point.
    st_note "NOT_RUN ungated CameraPipUI: 2 python files and no single entry point; a runner for this suite has to be written"
    # Tests/CandidateGate/: 5 test file(s), no run.py/run.sh/selftest.sh entry point.
    st_note "NOT_RUN ungated CandidateGate: 5 test file(s) and no runner file, so nothing calls it"
    # ClaimsLint: 1 test file(s); the entry is Tests/ClaimsLint/claims_lint_test.py, named by Tests/ClaimsLint/suite.entry.
    if /usr/bin/python3 "$st_root/Tests/ClaimsLint/claims_lint_test.py" >>"$results" 2>&1; then
        st_note "PASS ungated ClaimsLint"
    else
        st_note "FAIL ungated ClaimsLint: rc=$? - rc=0, no FAIL line printed"
    fi
    # Cleanup: 1 test file(s); the entry is Tests/Cleanup/test_gor_cleanup.py, named by Tests/Cleanup/suite.entry.
    if /usr/bin/python3 "$st_root/Tests/Cleanup/test_gor_cleanup.py" >>"$results" 2>&1; then
        st_note "PASS ungated Cleanup"
    else
        st_note "FAIL ungated Cleanup: rc=$? - rc=0, no FAIL line printed"
    fi
    # Tests/ContainerMode/: 1 test file(s), no run.py/run.sh/selftest.sh entry point.
    st_note "NOT_RUN ungated ContainerMode: 1 test file(s) and no runner file, so nothing calls it"
    # Tests/CoreMLDepth/: 1 test file(s), no run.py/run.sh/selftest.sh entry point.
    st_note "NOT_RUN ungated CoreMLDepth: 1 test file(s) and no runner file, so nothing calls it"
    # Tests/CropAcceptPolicy/: 2 test file(s), no run.py/run.sh/selftest.sh entry point.
    st_note "NOT_RUN ungated CropAcceptPolicy: 2 python files and no single entry point; a runner for this suite has to be written"
    # Tests/CropDetect/: 41 test file(s), no run.py/run.sh/selftest.sh entry point.
    st_note "NOT_RUN ungated CropDetect: 42 python files and no single entry point; a runner for this suite has to be written"
    # Tests/DependencyFetch/: 2 test file(s), no run.py/run.sh/selftest.sh entry point.
    st_note "NOT_RUN ungated DependencyFetch: 2 python files and no single entry point; a runner for this suite has to be written"
    # Tests/DepthAnalysis/: 47 test file(s), no run.py/run.sh/selftest.sh entry point.
    st_note "NOT_RUN ungated DepthAnalysis: 47 python files and no single entry point; a runner for this suite has to be written"
    # DepthContainerReader: 1 test file(s); the entry is Tests/DepthContainerReader/depth_container_reader_test.py, named by Tests/DepthContainerReader/suite.entry.
    if /usr/bin/python3 "$st_root/Tests/DepthContainerReader/depth_container_reader_test.py" >>"$results" 2>&1; then
        st_note "PASS ungated DepthContainerReader"
    else
        st_note "FAIL ungated DepthContainerReader: rc=$? - rc=0, no FAIL line printed"
    fi
    # DepthDefocus: 1 test file(s); the entry is Tests/DepthDefocus/depth_defocus_test.py, named by Tests/DepthDefocus/suite.entry.
    if /usr/bin/python3 "$st_root/Tests/DepthDefocus/depth_defocus_test.py" >>"$results" 2>&1; then
        st_note "PASS ungated DepthDefocus"
    else
        st_note "FAIL ungated DepthDefocus: rc=$? - rc=0, no FAIL line printed"
    fi
    # DepthFrameReader: 1 test file(s); the entry is Tests/DepthFrameReader/depth_frame_reader_test.py, named by Tests/DepthFrameReader/suite.entry.
    if /usr/bin/python3 "$st_root/Tests/DepthFrameReader/depth_frame_reader_test.py" >>"$results" 2>&1; then
        st_note "PASS ungated DepthFrameReader"
    else
        st_note "FAIL ungated DepthFrameReader: rc=$? - rc=1, no FAIL line printed"
    fi
    # Tests/DepthGuards/: 1 test file(s), no run.py/run.sh/selftest.sh entry point.
    st_note "NOT_RUN ungated DepthGuards: 1 test file(s) and no runner file, so nothing calls it"
    # DepthShotIndex: 1 test file(s); the entry is Tests/DepthShotIndex/depth_shot_index_test.py, named by Tests/DepthShotIndex/suite.entry.
    if /usr/bin/python3 "$st_root/Tests/DepthShotIndex/depth_shot_index_test.py" >>"$results" 2>&1; then
        st_note "PASS ungated DepthShotIndex"
    else
        st_note "FAIL ungated DepthShotIndex: rc=$? - rc=1, no FAIL line printed"
    fi
    # DepthUpsample: 1 test file(s); the entry is Tests/DepthUpsample/depth_upsample_test.py, named by Tests/DepthUpsample/suite.entry.
    if /usr/bin/python3 "$st_root/Tests/DepthUpsample/depth_upsample_test.py" >>"$results" 2>&1; then
        st_note "PASS ungated DepthUpsample"
    else
        st_note "FAIL ungated DepthUpsample: rc=$? - rc=1, no FAIL line printed"
    fi
    # Tests/ExperimentMaster/: 2 test file(s), no run.py/run.sh/selftest.sh entry point.
    st_note "NOT_RUN ungated ExperimentMaster: 2 python files and no single entry point; a runner for this suite has to be written"
    # Tests/ExperimentOptions/: 1 test file(s), no run.py/run.sh/selftest.sh entry point.
    st_note "NOT_RUN ungated ExperimentOptions: 1 test file(s) and no runner file, so nothing calls it"
    # Tests/ExportCapabilityDerived/: 1 test file(s), no run.py/run.sh/selftest.sh entry point.
    st_note "NOT_RUN ungated ExportCapabilityDerived: 1 test file(s) and no runner file, so nothing calls it"
    # Tests/ExportPlanReceiptExact/: 1 test file(s), no run.py/run.sh/selftest.sh entry point.
    st_note "NOT_RUN ungated ExportPlanReceiptExact: 1 test file(s) and no runner file, so nothing calls it"
    # Tests/ExportPresentReceipt/: 1 test file(s), no run.py/run.sh/selftest.sh entry point.
    st_note "NOT_RUN ungated ExportPresentReceipt: 1 test file(s) and no runner file, so nothing calls it"
    # Tests/ExportReadbackSource/: 1 test file(s), no run.py/run.sh/selftest.sh entry point.
    st_note "NOT_RUN ungated ExportReadbackSource: 1 test file(s) and no runner file, so nothing calls it"
    # Tests/ExportSourcePtsPlan/: 1 test file(s), no run.py/run.sh/selftest.sh entry point.
    st_note "NOT_RUN ungated ExportSourcePtsPlan: 1 test file(s) and no runner file, so nothing calls it"
    # ExportVideoPtsStart: 1 test file(s); the entry is Tests/ExportVideoPtsStart/export_video_pts_start_test.py, named by Tests/ExportVideoPtsStart/suite.entry.
    if /usr/bin/python3 "$st_root/Tests/ExportVideoPtsStart/export_video_pts_start_test.py" >>"$results" 2>&1; then
        st_note "PASS ungated ExportVideoPtsStart"
    else
        st_note "FAIL ungated ExportVideoPtsStart: rc=$? - rc=0, no FAIL line printed"
    fi
    # FilmPrepareStatus: 1 test file(s); the entry is Tests/FilmPrepareStatus/film_prepare_status_test.py, named by Tests/FilmPrepareStatus/suite.entry.
    if /usr/bin/python3 "$st_root/Tests/FilmPrepareStatus/film_prepare_status_test.py" >>"$results" 2>&1; then
        st_note "PASS ungated FilmPrepareStatus"
    else
        st_note "FAIL ungated FilmPrepareStatus: rc=$? - rc=0, no FAIL line printed"
    fi
    # FirstRun: 1 test file(s); the entry is Tests/FirstRun/test_first_run_risk.py, named by Tests/FirstRun/suite.entry.
    if /usr/bin/python3 "$st_root/Tests/FirstRun/test_first_run_risk.py" >>"$results" 2>&1; then
        st_note "PASS ungated FirstRun"
    else
        st_note "FAIL ungated FirstRun: rc=$? - reads Sources/gor/AppDelegate.swift, which this tree does not carry"
    fi
    # FloatingWindow: 1 test file(s); the entry is Tests/FloatingWindow/floating_window_test.py, named by Tests/FloatingWindow/suite.entry.
    if /usr/bin/python3 "$st_root/Tests/FloatingWindow/floating_window_test.py" >>"$results" 2>&1; then
        st_note "PASS ungated FloatingWindow"
    else
        st_note "FAIL ungated FloatingWindow: rc=$? - rc=0, no FAIL line printed"
    fi
    # FontCache: 1 test file(s); the entry is Tests/FontCache/font_cache_lru_test.py, named by Tests/FontCache/suite.entry.
    if /usr/bin/python3 "$st_root/Tests/FontCache/font_cache_lru_test.py" >>"$results" 2>&1; then
        st_note "PASS ungated FontCache"
    else
        st_note "FAIL ungated FontCache: rc=$? - FAIL actual extracted cacheKey semantics"
    fi
    # Tests/Gaze/: 2 test file(s), no run.py/run.sh/selftest.sh entry point.
    st_note "NOT_RUN ungated Gaze: 2 python files and no single entry point; a runner for this suite has to be written"
    # GofilePreflight: 1 test file(s); the entry is Tests/GofilePreflight/test_gofile_preflight.py, named by Tests/GofilePreflight/suite.entry.
    if /usr/bin/python3 "$st_root/Tests/GofilePreflight/test_gofile_preflight.py" >>"$results" 2>&1; then
        st_note "PASS ungated GofilePreflight"
    else
        st_note "FAIL ungated GofilePreflight: rc=$? - rc=1, no FAIL line printed"
    fi
    # GorAVLocalOffer: 1 test file(s); the entry is Tests/GorAVLocalOffer/probe_arguments_test.py, named by Tests/GorAVLocalOffer/suite.entry.
    if /usr/bin/python3 "$st_root/Tests/GorAVLocalOffer/probe_arguments_test.py" >>"$results" 2>&1; then
        st_note "PASS ungated GorAVLocalOffer"
    else
        st_note "FAIL ungated GorAVLocalOffer: rc=$? - rc=0, no FAIL line printed"
    fi
    # GorStateDump: 1 test file(s); the entry is Tests/GorStateDump/gor_state_dump_test.py, named by Tests/GorStateDump/suite.entry.
    if /usr/bin/python3 "$st_root/Tests/GorStateDump/gor_state_dump_test.py" >>"$results" 2>&1; then
        st_note "PASS ungated GorStateDump"
    else
        st_note "FAIL ungated GorStateDump: rc=$? - rc=0, no FAIL line printed"
    fi
    # Tests/GrainReliability/: 2 test file(s), no run.py/run.sh/selftest.sh entry point.
    st_note "NOT_RUN ungated GrainReliability: 5 python files and no single entry point; a runner for this suite has to be written"
    # Tests/HeadPose/: 29 test file(s), no run.py/run.sh/selftest.sh entry point.
    st_note "NOT_RUN ungated HeadPose: 30 python files and no single entry point; a runner for this suite has to be written"
    # HeatBrightnessIPC: 1 test file(s); the entry is Tests/HeatBrightnessIPC/brightness_ipc_test.py, named by Tests/HeatBrightnessIPC/suite.entry.
    if /usr/bin/python3 "$st_root/Tests/HeatBrightnessIPC/brightness_ipc_test.py" >>"$results" 2>&1; then
        st_note "PASS ungated HeatBrightnessIPC"
    else
        st_note "FAIL ungated HeatBrightnessIPC: rc=$? - rc=0, no FAIL line printed"
    fi
    # Tests/HeatKit/: 2 test file(s), no run.py/run.sh/selftest.sh entry point.
    st_note "NOT_RUN ungated HeatKit: 2 python files and no single entry point; a runner for this suite has to be written"
    # HoleFillGradient: 1 test file(s); the entry is Tests/HoleFillGradient/hole_fill_gradient_test.py, named by Tests/HoleFillGradient/suite.entry.
    if /usr/bin/python3 "$st_root/Tests/HoleFillGradient/hole_fill_gradient_test.py" >>"$results" 2>&1; then
        st_note "PASS ungated HoleFillGradient"
    else
        st_note "FAIL ungated HoleFillGradient: rc=$? - rc=0, no FAIL line printed"
    fi
    # Input: 1 test file(s); the entry is Tests/Input/photon_power_key_before_panel_gate_test.py, named by Tests/Input/suite.entry.
    if /usr/bin/python3 "$st_root/Tests/Input/photon_power_key_before_panel_gate_test.py" >>"$results" 2>&1; then
        st_note "PASS ungated Input"
    else
        st_note "FAIL ungated Input: rc=$? - rc=0, no FAIL line printed"
    fi
    # InstallEvidence: 1 test file(s); the entry is Tests/InstallEvidence/install_evidence_test.py, named by Tests/InstallEvidence/suite.entry.
    if /usr/bin/python3 "$st_root/Tests/InstallEvidence/install_evidence_test.py" >>"$results" 2>&1; then
        st_note "PASS ungated InstallEvidence"
    else
        st_note "FAIL ungated InstallEvidence: rc=$? - FAILURES: 0"
    fi
    # LaunchIdentity: 1 test file(s); the entry is Tests/LaunchIdentity/launch_identity_test.py, named by Tests/LaunchIdentity/suite.entry.
    if /usr/bin/python3 "$st_root/Tests/LaunchIdentity/launch_identity_test.py" >>"$results" 2>&1; then
        st_note "PASS ungated LaunchIdentity"
    else
        st_note "FAIL ungated LaunchIdentity: rc=$? - needs a Swift toolchain, which this host does not have"
    fi
    # LookToolsRoute: 1 test file(s); the entry is Tests/LookToolsRoute/look_tools_route_test.py, named by Tests/LookToolsRoute/suite.entry.
    if /usr/bin/python3 "$st_root/Tests/LookToolsRoute/look_tools_route_test.py" >>"$results" 2>&1; then
        st_note "PASS ungated LookToolsRoute"
    else
        st_note "FAIL ungated LookToolsRoute: rc=$? - FAIL tools-active has no aspect/keepaspect/stereo/projection words"
    fi
    # Lua: 1 test file(s); the entry is Tests/Lua/gor_fit_crop_packet_drop_log_test.py, named by Tests/Lua/suite.entry.
    if /usr/bin/python3 "$st_root/Tests/Lua/gor_fit_crop_packet_drop_log_test.py" >>"$results" 2>&1; then
        st_note "PASS ungated Lua"
    else
        st_note "FAIL ungated Lua: rc=$? - rc=1, no FAIL line printed"
    fi
    # Magnet199bd: 1 test file(s); the entry is Tests/Magnet199bd/test_popular_state.py, named by Tests/Magnet199bd/suite.entry.
    if /usr/bin/python3 "$st_root/Tests/Magnet199bd/test_popular_state.py" >>"$results" 2>&1; then
        st_note "PASS ungated Magnet199bd"
    else
        st_note "FAIL ungated Magnet199bd: rc=$? - rc=1, no FAIL line printed"
    fi
    # MagnetPopular: 1 test file(s); the entry is Tests/MagnetPopular/test_analysis_and_popular.py, named by Tests/MagnetPopular/suite.entry.
    if /usr/bin/python3 "$st_root/Tests/MagnetPopular/test_analysis_and_popular.py" >>"$results" 2>&1; then
        st_note "PASS ungated MagnetPopular"
    else
        st_note "FAIL ungated MagnetPopular: rc=$? - rc=0, no FAIL line printed"
    fi
    # ModelLock: 1 test file(s); the entry is Tests/ModelLock/model_lock_test.py, named by Tests/ModelLock/suite.entry.
    if /usr/bin/python3 "$st_root/Tests/ModelLock/model_lock_test.py" >>"$results" 2>&1; then
        st_note "PASS ungated ModelLock"
    else
        st_note "FAIL ungated ModelLock: rc=$? - rc=0, no FAIL line printed"
    fi
    # MouseVariationOnce: 1 test file(s); the entry is Tests/MouseVariationOnce/mouse_variation_once_test.py, named by Tests/MouseVariationOnce/suite.entry.
    if /usr/bin/python3 "$st_root/Tests/MouseVariationOnce/mouse_variation_once_test.py" >>"$results" 2>&1; then
        st_note "PASS ungated MouseVariationOnce"
    else
        st_note "FAIL ungated MouseVariationOnce: rc=$? - rc=0, no FAIL line printed"
    fi
    # Tests/NativeGate/: 10 test file(s), no run.py/run.sh/selftest.sh entry point.
    st_note "NOT_RUN ungated NativeGate: 10 test file(s) and no runner file, so nothing calls it"
    # Tests/NunifCoreMLParity/: 1 test file(s), no run.py/run.sh/selftest.sh entry point.
    st_note "NOT_RUN ungated NunifCoreMLParity: 1 test file(s) and no runner file, so nothing calls it"
    # Tests/NunifMath/: 2 test file(s), no run.py/run.sh/selftest.sh entry point.
    st_note "NOT_RUN ungated NunifMath: 2 python files and no single entry point; a runner for this suite has to be written"
    # OwnedSocket: 1 test file(s); the entry is Tests/OwnedSocket/owned_player_socket_wiring_test.py, named by Tests/OwnedSocket/suite.entry.
    if /usr/bin/python3 "$st_root/Tests/OwnedSocket/owned_player_socket_wiring_test.py" >>"$results" 2>&1; then
        st_note "PASS ungated OwnedSocket"
    else
        st_note "FAIL ungated OwnedSocket: rc=$? - rc=0, no FAIL line printed"
    fi
    # Tests/OwnerActionAcceptance/: 3 test file(s), no run.py/run.sh/selftest.sh entry point.
    st_note "NOT_RUN ungated OwnerActionAcceptance: 3 python files and no single entry point; a runner for this suite has to be written"
    # Panels: 1 test file(s); the entry is Tests/Panels/panels_logic_test.py, named by Tests/Panels/suite.entry.
    if /usr/bin/python3 "$st_root/Tests/Panels/panels_logic_test.py" >>"$results" 2>&1; then
        st_note "PASS ungated Panels"
    else
        st_note "FAIL ungated Panels: rc=$? - FAIL source: magnet inline editing count=-1"
    fi
    # PermissionStateLog: 1 test file(s); the entry is Tests/PermissionStateLog/test_permission_log.py, named by Tests/PermissionStateLog/suite.entry.
    if /usr/bin/python3 "$st_root/Tests/PermissionStateLog/test_permission_log.py" >>"$results" 2>&1; then
        st_note "PASS ungated PermissionStateLog"
    else
        st_note "FAIL ungated PermissionStateLog: rc=$? - reads Sources/gor/main.swift, which this tree does not carry"
    fi
    # Tests/Photon/: 28 test file(s), no run.py/run.sh/selftest.sh entry point.
    st_note "NOT_RUN ungated Photon: 28 test file(s) and no runner file, so nothing calls it"
    # Tests/PlaybackCost/: 9 test file(s), no run.py/run.sh/selftest.sh entry point.
    st_note "NOT_RUN ungated PlaybackCost: 11 python files and no single entry point; a runner for this suite has to be written"
    # Tests/PrepareLifetime/: 1 test file(s), no run.py/run.sh/selftest.sh entry point.
    st_note "NOT_RUN ungated PrepareLifetime: 1 test file(s) and no runner file, so nothing calls it"
    # Tests/PresentEvidence/: 1 test file(s), no run.py/run.sh/selftest.sh entry point.
    st_note "NOT_RUN ungated PresentEvidence: 1 test file(s) and no runner file, so nothing calls it"
    # Tests/PreviewGuard/: 3 test file(s), no run.py/run.sh/selftest.sh entry point.
    st_note "NOT_RUN ungated PreviewGuard: 3 python files and no single entry point; a runner for this suite has to be written"
    # Tests/Provenance/: 7 test file(s), no run.py/run.sh/selftest.sh entry point.
    st_note "NOT_RUN ungated Provenance: 7 python files and no single entry point; a runner for this suite has to be written"
    # QuitFade: 1 test file(s); the entry is Tests/QuitFade/choreography_test.py, named by Tests/QuitFade/suite.entry.
    if /usr/bin/python3 "$st_root/Tests/QuitFade/choreography_test.py" >>"$results" 2>&1; then
        st_note "PASS ungated QuitFade"
    else
        st_note "FAIL ungated QuitFade: rc=$? - rc=1, no FAIL line printed"
    fi
    # RealismNative: 1 test file(s); the entry is Tests/RealismNative/realism_native_test.py, named by Tests/RealismNative/suite.entry.
    if /usr/bin/python3 "$st_root/Tests/RealismNative/realism_native_test.py" >>"$results" 2>&1; then
        st_note "PASS ungated RealismNative"
    else
        st_note "FAIL ungated RealismNative: rc=$? - reads Sources/gor/DepthGuards.swift, which this tree does not carry"
    fi
    # Tests/RollbackGate/: 1 test file(s), no run.py/run.sh/selftest.sh entry point.
    st_note "NOT_RUN ungated RollbackGate: 1 test file(s) and no runner file, so nothing calls it"
    # Tests/SeekLanding/: 1 test file(s), no run.py/run.sh/selftest.sh entry point.
    st_note "NOT_RUN ungated SeekLanding: 1 test file(s) and no runner file, so nothing calls it"
    # Tests/SessionLogs/: 9 test file(s), no run.py/run.sh/selftest.sh entry point.
    st_note "NOT_RUN ungated SessionLogs: 9 python files and no single entry point; a runner for this suite has to be written"
    # Tests/ShotComfort/: 1 test file(s), no run.py/run.sh/selftest.sh entry point.
    st_note "NOT_RUN ungated ShotComfort: 1 test file(s) and no runner file, so nothing calls it"
    # Tests/ShotComfortSpan/: 1 test file(s), no run.py/run.sh/selftest.sh entry point.
    st_note "NOT_RUN ungated ShotComfortSpan: 1 test file(s) and no runner file, so nothing calls it"
    # Tests/SourceFormat/: 1 test file(s), no run.py/run.sh/selftest.sh entry point.
    st_note "NOT_RUN ungated SourceFormat: 1 test file(s) and no runner file, so nothing calls it"
    # Tests/Spaces/: 4 test file(s), no run.py/run.sh/selftest.sh entry point.
    st_note "NOT_RUN ungated Spaces: 5 python files and no single entry point; a runner for this suite has to be written"
    # Tests/SpineUI/: 12 test file(s), no run.py/run.sh/selftest.sh entry point.
    st_note "NOT_RUN ungated SpineUI: 12 python files and no single entry point; a runner for this suite has to be written"
    # Stereo: 1 test file(s); the entry is Tests/Stereo/vr_autodetect_replay_key_test.py, named by Tests/Stereo/suite.entry.
    if /usr/bin/python3 "$st_root/Tests/Stereo/vr_autodetect_replay_key_test.py" >>"$results" 2>&1; then
        st_note "PASS ungated Stereo"
    else
        st_note "FAIL ungated Stereo: rc=$? - FAIL usage: vr_autodetect_replay_key_test.py <VR180Controller.swift>"
    fi
    # Tests/Stereo2D3D/: 2 test file(s), no run.py/run.sh/selftest.sh entry point.
    st_note "NOT_RUN ungated Stereo2D3D: 2 python files and no single entry point; a runner for this suite has to be written"
    # Tests/Stereo3DKernel/: 6 test file(s), no run.py/run.sh/selftest.sh entry point.
    st_note "NOT_RUN ungated Stereo3DKernel: 6 python files and no single entry point; a runner for this suite has to be written"
    # Tests/StereoLook/: 3 test file(s), no run.py/run.sh/selftest.sh entry point.
    st_note "NOT_RUN ungated StereoLook: 3 python files and no single entry point; a runner for this suite has to be written"
    # Tests/StereoSource/: 2 test file(s), no run.py/run.sh/selftest.sh entry point.
    st_note "NOT_RUN ungated StereoSource: 2 test file(s) and no runner file, so nothing calls it"
    # SubtitleTypography: 1 test file(s); the entry is Tests/SubtitleTypography/subtitle_typography_test.py, named by Tests/SubtitleTypography/suite.entry.
    if /usr/bin/python3 "$st_root/Tests/SubtitleTypography/subtitle_typography_test.py" >>"$results" 2>&1; then
        st_note "PASS ungated SubtitleTypography"
    else
        st_note "FAIL ungated SubtitleTypography: rc=$? - rc=1, no FAIL line printed"
    fi
    # TextLayerColor: 1 test file(s); the entry is Tests/TextLayerColor/text_layer_color_test.py, named by Tests/TextLayerColor/suite.entry.
    if /usr/bin/python3 "$st_root/Tests/TextLayerColor/text_layer_color_test.py" >>"$results" 2>&1; then
        st_note "PASS ungated TextLayerColor"
    else
        st_note "FAIL ungated TextLayerColor: rc=$? - reads Sources/gor/PhotonFont.swift, which this tree does not carry"
    fi
    # Tests/ThreeDAutoRoute/: 66 test file(s), no run.py/run.sh/selftest.sh entry point.
    st_note "NOT_RUN ungated ThreeDAutoRoute: 66 test file(s) and no runner file, so nothing calls it"
    # ThreeDDefaultMode: 1 test file(s); the entry is Tests/ThreeDDefaultMode/three_d_default_mode_test.py, named by Tests/ThreeDDefaultMode/suite.entry.
    if /usr/bin/python3 "$st_root/Tests/ThreeDDefaultMode/three_d_default_mode_test.py" >>"$results" 2>&1; then
        st_note "PASS ungated ThreeDDefaultMode"
    else
        st_note "FAIL ungated ThreeDDefaultMode: rc=$? - rc=0, no FAIL line printed"
    fi
    # Tests/ThreeDDegrade/: 1 test file(s), no run.py/run.sh/selftest.sh entry point.
    st_note "NOT_RUN ungated ThreeDDegrade: 2 python files and no single entry point; a runner for this suite has to be written"
    # ThreeDKeymap: 1 test file(s); the entry is Tests/ThreeDKeymap/keymap_test.py, named by Tests/ThreeDKeymap/suite.entry.
    if /usr/bin/python3 "$st_root/Tests/ThreeDKeymap/keymap_test.py" >>"$results" 2>&1; then
        st_note "PASS ungated ThreeDKeymap"
    else
        st_note "FAIL ungated ThreeDKeymap: rc=$? - reads Sources/gor/PPController_Features.swift, which this tree does not carry"
    fi
    # Tests/ThreeDKit/: 8 test file(s), no run.py/run.sh/selftest.sh entry point.
    st_note "NOT_RUN ungated ThreeDKit: 8 python files and no single entry point; a runner for this suite has to be written"
    # ThreeDMenu: 1 test file(s); the entry is Tests/ThreeDMenu/three_d_menu_test.py, named by Tests/ThreeDMenu/suite.entry.
    if /usr/bin/python3 "$st_root/Tests/ThreeDMenu/three_d_menu_test.py" >>"$results" 2>&1; then
        st_note "PASS ungated ThreeDMenu"
    else
        st_note "FAIL ungated ThreeDMenu: rc=$? - rc=0, no FAIL line printed"
    fi
    # Tests/ThreeDModels/: 1 test file(s), no run.py/run.sh/selftest.sh entry point.
    st_note "NOT_RUN ungated ThreeDModels: 1 test file(s) and no runner file, so nothing calls it"
    # ThreeDPlanLock: 1 test file(s); the entry is Tests/ThreeDPlanLock/three_d_plan_lock_test.py, named by Tests/ThreeDPlanLock/suite.entry.
    if /usr/bin/python3 "$st_root/Tests/ThreeDPlanLock/three_d_plan_lock_test.py" >>"$results" 2>&1; then
        st_note "PASS ungated ThreeDPlanLock"
    else
        st_note "FAIL ungated ThreeDPlanLock: rc=$? - rc=1, no FAIL line printed"
    fi
    # ThreeDPreflight: 1 test file(s); the entry is Tests/ThreeDPreflight/three_d_preflight_test.py, named by Tests/ThreeDPreflight/suite.entry.
    if /usr/bin/python3 "$st_root/Tests/ThreeDPreflight/three_d_preflight_test.py" >>"$results" 2>&1; then
        st_note "PASS ungated ThreeDPreflight"
    else
        st_note "FAIL ungated ThreeDPreflight: rc=$? - needs a Swift toolchain, which this host does not have"
    fi
    # ThreeDPrepareLauncher: 1 test file(s); the entry is Tests/ThreeDPrepareLauncher/three_d_prepare_launcher_test.py, named by Tests/ThreeDPrepareLauncher/suite.entry.
    if /usr/bin/python3 "$st_root/Tests/ThreeDPrepareLauncher/three_d_prepare_launcher_test.py" >>"$results" 2>&1; then
        st_note "PASS ungated ThreeDPrepareLauncher"
    else
        st_note "FAIL ungated ThreeDPrepareLauncher: rc=$? - rc=1, no FAIL line printed"
    fi
    # ThreeDPrepareSpawn: 1 test file(s); the entry is Tests/ThreeDPrepareSpawn/three_d_prepare_spawn_test.py, named by Tests/ThreeDPrepareSpawn/suite.entry.
    if /usr/bin/python3 "$st_root/Tests/ThreeDPrepareSpawn/three_d_prepare_spawn_test.py" >>"$results" 2>&1; then
        st_note "PASS ungated ThreeDPrepareSpawn"
    else
        st_note "FAIL ungated ThreeDPrepareSpawn: rc=$? - rc=1, no FAIL line printed"
    fi
    # Tests/ThreeDPresentation/: 2 test file(s), no run.py/run.sh/selftest.sh entry point.
    st_note "NOT_RUN ungated ThreeDPresentation: 2 python files and no single entry point; a runner for this suite has to be written"
    # Tests/ThreeDSubtitleDepth/: 3 test file(s), no run.py/run.sh/selftest.sh entry point.
    st_note "NOT_RUN ungated ThreeDSubtitleDepth: 3 python files and no single entry point; a runner for this suite has to be written"
    # Update3DCheck: 1 test file(s); the entry is Tests/Update3DCheck/update_3d_check_test.py, named by Tests/Update3DCheck/suite.entry.
    if /usr/bin/python3 "$st_root/Tests/Update3DCheck/update_3d_check_test.py" >>"$results" 2>&1; then
        st_note "PASS ungated Update3DCheck"
    else
        st_note "FAIL ungated Update3DCheck: rc=$? - rc=1, no FAIL line printed"
    fi
    # UpdateRedRestore: 1 test file(s); the entry is Tests/UpdateRedRestore/update_red_restore_test.py, named by Tests/UpdateRedRestore/suite.entry.
    if /usr/bin/python3 "$st_root/Tests/UpdateRedRestore/update_red_restore_test.py" >>"$results" 2>&1; then
        st_note "PASS ungated UpdateRedRestore"
    else
        st_note "FAIL ungated UpdateRedRestore: rc=$? - FAIL build.sh at or under the 2773-line ceiling"
    fi
    # UpdateScRetirement: 1 test file(s); the entry is Tests/UpdateScRetirement/sc_retirement_gate_test.py, named by Tests/UpdateScRetirement/suite.entry.
    if /usr/bin/python3 "$st_root/Tests/UpdateScRetirement/sc_retirement_gate_test.py" >>"$results" 2>&1; then
        st_note "PASS ungated UpdateScRetirement"
    else
        st_note "FAIL ungated UpdateScRetirement: rc=$? - rc=0, no FAIL line printed"
    fi
    # Tests/VDAWindow/: 2 test file(s), no run.py/run.sh/selftest.sh entry point.
    st_note "NOT_RUN ungated VDAWindow: 2 python files and no single entry point; a runner for this suite has to be written"
    # VR180AutoDetect: 1 test file(s); the entry is Tests/VR180AutoDetect/vr180_autodetect_test.py, named by Tests/VR180AutoDetect/suite.entry.
    if /usr/bin/python3 "$st_root/Tests/VR180AutoDetect/vr180_autodetect_test.py" >>"$results" 2>&1; then
        st_note "PASS ungated VR180AutoDetect"
    else
        st_note "FAIL ungated VR180AutoDetect: rc=$? - rc=0, no FAIL line printed"
    fi
    # VR180Ortho: 1 test file(s); the entry is Tests/VR180Ortho/vr180_ortho_test.py, named by Tests/VR180Ortho/suite.entry.
    if /usr/bin/python3 "$st_root/Tests/VR180Ortho/vr180_ortho_test.py" >>"$results" 2>&1; then
        st_note "PASS ungated VR180Ortho"
    else
        st_note "FAIL ungated VR180Ortho: rc=$? - rc=0, no FAIL line printed"
    fi
    # VR180Render: 1 test file(s); the entry is Tests/VR180Render/vr180_render_test.py, named by Tests/VR180Render/suite.entry.
    if /usr/bin/python3 "$st_root/Tests/VR180Render/vr180_render_test.py" >>"$results" 2>&1; then
        st_note "PASS ungated VR180Render"
    else
        st_note "FAIL ungated VR180Render: rc=$? - rc=0, no FAIL line printed"
    fi
    # VR180ReplayKey: 1 test file(s); the entry is Tests/VR180ReplayKey/vr180_replay_key_test.py, named by Tests/VR180ReplayKey/suite.entry.
    if /usr/bin/python3 "$st_root/Tests/VR180ReplayKey/vr180_replay_key_test.py" >>"$results" 2>&1; then
        st_note "PASS ungated VR180ReplayKey"
    else
        st_note "FAIL ungated VR180ReplayKey: rc=$? - rc=0, no FAIL line printed"
    fi
    # Tests/VRCost/: 4 test file(s), no run.py/run.sh/selftest.sh entry point.
    st_note "NOT_RUN ungated VRCost: 4 python files and no single entry point; a runner for this suite has to be written"
    # VRFilename: 1 test file(s); the entry is Tests/VRFilename/filename_half_test.py, named by Tests/VRFilename/suite.entry.
    if /usr/bin/python3 "$st_root/Tests/VRFilename/filename_half_test.py" >>"$results" 2>&1; then
        st_note "PASS ungated VRFilename"
    else
        st_note "FAIL ungated VRFilename: rc=$? - rc=1, no FAIL line printed"
    fi
    # VRPackProbe: 1 test file(s); the entry is Tests/VRPackProbe/vr_pack_probe_test.py, named by Tests/VRPackProbe/suite.entry.
    if /usr/bin/python3 "$st_root/Tests/VRPackProbe/vr_pack_probe_test.py" >>"$results" 2>&1; then
        st_note "PASS ungated VRPackProbe"
    else
        st_note "FAIL ungated VRPackProbe: rc=$? - FAILURES: 0"
    fi
    # VRProbeMemo: 1 test file(s); the entry is Tests/VRProbeMemo/vr_probe_memo_test.py, named by Tests/VRProbeMemo/suite.entry.
    if /usr/bin/python3 "$st_root/Tests/VRProbeMemo/vr_probe_memo_test.py" >>"$results" 2>&1; then
        st_note "PASS ungated VRProbeMemo"
    else
        st_note "FAIL ungated VRProbeMemo: rc=$? - FAIL parse harness anchors intact"
    fi
    # VTShotEncoder: 1 test file(s); the entry is Tests/VTShotEncoder/vt_shot_encoder_test.py, named by Tests/VTShotEncoder/suite.entry.
    if /usr/bin/python3 "$st_root/Tests/VTShotEncoder/vt_shot_encoder_test.py" >>"$results" 2>&1; then
        st_note "PASS ungated VTShotEncoder"
    else
        st_note "FAIL ungated VTShotEncoder: rc=$? - rc=0, no FAIL line printed"
    fi
    # Tests/VendorCleanup/: 2 test file(s), no run.py/run.sh/selftest.sh entry point.
    st_note "NOT_RUN ungated VendorCleanup: 2 python files and no single entry point; a runner for this suite has to be written"
    # Tests/Wireframe/: 5 test file(s), no run.py/run.sh/selftest.sh entry point.
    st_note "NOT_RUN ungated Wireframe: 5 python files and no single entry point; a runner for this suite has to be written"
    # Tests/_retired-195q/: 2 test file(s), no run.py/run.sh/selftest.sh entry point.
    st_note "NOT_RUN ungated _retired-195q: 4 python files and no single entry point; a runner for this suite has to be written"
    # Tests/gorExportE2ETests/: 2 test file(s), no run.py/run.sh/selftest.sh entry point.
    st_note "NOT_RUN ungated gorExportE2ETests: Swift sources only; it needs a Swift toolchain and a main entry"
    # Tests/gorLibavTests/: 5 test file(s), no run.py/run.sh/selftest.sh entry point.
    st_note "NOT_RUN ungated gorLibavTests: Swift sources only; it needs a Swift toolchain and a main entry"
    # Tests/subtitle-lab/: 5 test file(s), no run.py/run.sh/selftest.sh entry point.
    st_note "NOT_RUN ungated subtitle-lab: 4 sub-directories and no entry at the top level; each sub-suite needs its own"
    # Tests/BlinkHarness/: no runner and no test file.
    st_note "NOT_RUN ungated BlinkHarness: neither a runner nor a test file in the suite"
    # Tests/BlinkLatency/: no runner and no test file.
    # BlinkLatency: no test file by the naming rule; the entry is Tests/BlinkLatency/transport.py, named by
    # Tests/BlinkLatency/suite.entry.
    if /usr/bin/python3 "$st_root/Tests/BlinkLatency/transport.py" >>"$results" 2>&1; then
        st_note "PASS ungated BlinkLatency"
    else
        st_note "FAIL ungated BlinkLatency: rc=$? - rc=1, no FAIL line printed"
    fi
    # Tests/CropAcceptSources/: no runner and no test file.
    st_note "NOT_RUN ungated CropAcceptSources: neither a runner nor a test file in the suite"
    # Tests/CropFitEvidence/: no runner and no test file.
    st_note "NOT_RUN ungated CropFitEvidence: neither a runner nor a test file in the suite"
    # Tests/DeepVolume199j/: no runner and no test file.
    st_note "NOT_RUN ungated DeepVolume199j: 5 python files and no single entry point; a runner for this suite has to be written"
    # Tests/EyeRectResolver/: no runner and no test file.
    st_note "NOT_RUN ungated EyeRectResolver: neither a runner nor a test file in the suite"
    # Tests/FaceHoldMachine/: no runner and no test file.
    st_note "NOT_RUN ungated FaceHoldMachine: neither a runner nor a test file in the suite"
    # Tests/FitNaturalSequence/: no runner and no test file.
    st_note "NOT_RUN ungated FitNaturalSequence: neither a runner nor a test file in the suite"
    # Tests/FrameCadence/: no runner and no test file.
    st_note "NOT_RUN ungated FrameCadence: neither a runner nor a test file in the suite"
    # Tests/GorAVLogLines/: no runner and no test file.
    st_note "NOT_RUN ungated GorAVLogLines: neither a runner nor a test file in the suite"
    # Tests/HandInputChoice/: no runner and no test file.
    st_note "NOT_RUN ungated HandInputChoice: neither a runner nor a test file in the suite"
    # Tests/HeadTrackingFilter/: no runner and no test file.
    st_note "NOT_RUN ungated HeadTrackingFilter: neither a runner nor a test file in the suite"
    # Tests/IPC/: no runner and no test file.
    # IPC: no test file by the naming rule; the entry is Tests/IPC/ipc_numeric_set.py, named by
    # Tests/IPC/suite.entry.
    if /usr/bin/python3 "$st_root/Tests/IPC/ipc_numeric_set.py" >>"$results" 2>&1; then
        st_note "PASS ungated IPC"
    else
        st_note "FAIL ungated IPC: rc=$? - reads Sources/gor/UI/MenuActions.swift, which this tree does not carry"
    fi
    # Tests/IndependentDocuments/: no runner and no test file.
    st_note "NOT_RUN ungated IndependentDocuments: neither a runner nor a test file in the suite"
    # Tests/LaunchNonce/: no runner and no test file.
    # LaunchNonce: no test file by the naming rule; the entry is Tests/LaunchNonce/launch_nonce_regression.py, named by
    # Tests/LaunchNonce/suite.entry.
    if /usr/bin/python3 "$st_root/Tests/LaunchNonce/launch_nonce_regression.py" >>"$results" 2>&1; then
        st_note "PASS ungated LaunchNonce"
    else
        st_note "FAIL ungated LaunchNonce: rc=$? - rc=1, no FAIL line printed"
    fi
    # Tests/LifecycleAutomatic/: no runner and no test file.
    st_note "NOT_RUN ungated LifecycleAutomatic: neither a runner nor a test file in the suite"
    # Tests/PackageSources/: no runner and no test file.
    st_note "NOT_RUN ungated PackageSources: neither a runner nor a test file in the suite"
    # Tests/PanelFocus/: no runner and no test file.
    st_note "NOT_RUN ungated PanelFocus: neither a runner nor a test file in the suite"
    # Tests/Predispatch/: no runner and no test file.
    # Predispatch: no test file by the naming rule; the entry is Tests/Predispatch/predispatch.py, named by
    # Tests/Predispatch/suite.entry.
    if /usr/bin/python3 "$st_root/Tests/Predispatch/predispatch.py" >>"$results" 2>&1; then
        st_note "PASS ungated Predispatch"
    else
        st_note "FAIL ungated Predispatch: rc=$? - rc=2, no FAIL line printed"
    fi
    # Tests/SBSPillarbox/: no runner and no test file.
    # SBSPillarbox: no test file by the naming rule; the entry is Tests/SBSPillarbox/render.py, named by
    # Tests/SBSPillarbox/suite.entry.
    if /usr/bin/python3 "$st_root/Tests/SBSPillarbox/render.py" >>"$results" 2>&1; then
        st_note "PASS ungated SBSPillarbox"
    else
        st_note "FAIL ungated SBSPillarbox: rc=$? - rc=1, no FAIL line printed"
    fi
    # Tests/StampQuads/: no runner and no test file.
    st_note "NOT_RUN ungated StampQuads: neither a runner nor a test file in the suite"
    # Tests/Support/: no runner and no test file.
    st_note "NOT_RUN ungated Support: Swift sources only; it needs a Swift toolchain and a main entry"
    # Tests/TriangleShade/: no runner and no test file.
    st_note "NOT_RUN ungated TriangleShade: neither a runner nor a test file in the suite"
    # Tests/TypedBackend/: no runner and no test file.
    # TypedBackend: no test file by the naming rule; the entry is Tests/TypedBackend/playback-ops-source-check.py, named by
    # Tests/TypedBackend/suite.entry.
    if /usr/bin/python3 "$st_root/Tests/TypedBackend/playback-ops-source-check.py" >>"$results" 2>&1; then
        st_note "PASS ungated TypedBackend"
    else
        st_note "FAIL ungated TypedBackend: rc=$? - not measured on this host"
    fi
    # Tests/UpdateInterruptedSwap/: no runner and no test file.
    st_note "NOT_RUN ungated UpdateInterruptedSwap: 4 python files and no single entry point; a runner for this suite has to be written"
    # Tests/UpdateReconcile/: no runner and no test file.
    st_note "NOT_RUN ungated UpdateReconcile: neither a runner nor a test file in the suite"
    # Tests/WireDefaults/: no runner and no test file.
    st_note "NOT_RUN ungated WireDefaults: neither a runner nor a test file in the suite"
    # Tests/WireDrawList/: no runner and no test file.
    st_note "NOT_RUN ungated WireDrawList: neither a runner nor a test file in the suite"
    # Tests/WireFrameStep/: no runner and no test file.
    st_note "NOT_RUN ungated WireFrameStep: neither a runner nor a test file in the suite"
    # Tests/WireGlyphRun/: no runner and no test file.
    st_note "NOT_RUN ungated WireGlyphRun: neither a runner nor a test file in the suite"
    # Tests/WireLogCollector/: no runner and no test file.
    st_note "NOT_RUN ungated WireLogCollector: neither a runner nor a test file in the suite"
    # Tests/portable/: no runner and no test file.
    st_note "NOT_RUN ungated portable: 15 sub-directories and no entry at the top level; each sub-suite needs its own"
    # MagnetPolicy: the zero-seed filter, the uindex-first order and the panel wiring that has to agree with
    # them. Its test-gate row read runner_not_called until this line, so the owner's own complaint (a zero-seeder
    # row in the list, uindex results below the fold) had no lane checking it. It compiles a slice of the shipped
    # source, so it needs a Swift toolchain and says NOT_RUN with its reason without one.
    # REPORT-ONLY this round (owner order via main, 2026-12-14, same rule as zoom-clamp): the suite is named and a
    # red prints its FAIL row, but it does not touch pass/fail, so it cannot refuse the owner's install.
    # The runner path and st_pass share one line on purpose: tools/test_gate_manifest.py classifies a suite only
    # from the line that names Tests/<suite>/, so a split line leaves the suite NOT_NAMED.
    st_magnet_swiftc=$(xcrun -f swiftc 2>/dev/null || command -v swiftc || true)
    if [ -z "$st_magnet_swiftc" ]; then
        st_note "NOT_RUN magnet-policy: no Swift toolchain on PATH (the suite compiles the shipped policy source)"
    elif SWIFTC="$st_magnet_swiftc" /usr/bin/python3 "$st_root/Tests/MagnetPolicy/run.py" >>"$results" 2>&1; then st_pass magnet-policy "zero-seed filter, uindex-first order and the panel wiring"
    else
        st_fail magnet-policy "see fixture output above"
    fi
    # DeadTapRebuild: the liveness rebuild is a bounded recovery attempt (owner 2026-12-11: ~40 dead-tap
    # rebuilds in one session, each a teardown and a capture gap, and the tap never came back by rebuilding).
    # REPORT-ONLY this round, same rule as zoom-clamp and magnet-policy: a red prints its FAIL row and does not
    # refuse the install. The runner path and st_pass share one line for tools/test_gate_manifest.py.
    if /usr/bin/python3 "$st_root/Tests/DeadTapRebuild/run.py" >>"$results" 2>&1; then st_pass dead-tap-rebuild "liveness rebuild is capped and stops cycling"
    else
        st_fail dead-tap-rebuild "see fixture output above"
    fi
    # ChildCPUVisible: the playback-cost line has to show every owned child's CPU, not only a binary named exactly
    # "ffmpeg" (owner 2026-12-11: the grain child ran at 146% and no counter showed it). REPORT-ONLY this round.
    if /usr/bin/python3 "$st_root/Tests/ChildCPUVisible/run.py" >>"$results" 2>&1; then st_pass child-cpu-visible "every owned child is summed in playback-cost"
    else
        st_fail child-cpu-visible "see fixture output above"
    fi
    # SubtitleSamplePaused: while paused the subtitle tick took a capture every 0.1 s tick (222 samples, 151
    # blocked in the capture); it must sample on subtitle geometry change or once per second, and playing is
    # unchanged. Its test-gate row read no_runner until this line. REPORT-ONLY this round (owner order via main,
    # 2026-12-14, same rule as zoom-clamp and magnet-policy): a red prints its FAIL row and does not refuse the
    # install; it goes blocking after one green on the owner's Mac. The runner path and st_pass share one line on
    # purpose: tools/test_gate_manifest.py classifies a suite only from the line that names Tests/<suite>/.
    if /usr/bin/python3 "$st_root/Tests/SubtitleSamplePaused/run.py" >>"$results" 2>&1; then st_pass subtitle-sample-paused "paused subtitle tick samples on geometry change or once per second"
    else
        st_fail subtitle-sample-paused "see fixture output above"
    fi
    # ArchiveProfileTitle: a "@user/lists/12?q=..." link must classify as a list, so the profile
    # label has to strip the query and fragment before it reads the ID. Its test-gate row read
    # no_runner until this line. REPORT-ONLY this round (owner order via main, 2026-12-14, same
    # rule as zoom-clamp, magnet-policy and subtitle-sample-paused): a red prints its FAIL row and
    # does not refuse the install. The runner path and st_pass share one line on purpose:
    # tools/test_gate_manifest.py classifies a suite only from the line that names Tests/<suite>/.
    if /usr/bin/python3 "$st_root/Tests/ArchiveProfileTitle/run.py" >>"$results" 2>&1; then st_pass archive-profile-title "profile label strips query and fragment before the list-ID check"
    else
        st_fail archive-profile-title "see fixture output above"
    fi
    # ArchiveSources: one spreadsheet source only, and the cache file name keyed by that list.
    # Its test-gate row read no_runner until this line. REPORT-ONLY this round, same rule.
    if /usr/bin/python3 "$st_root/Tests/ArchiveSources/run.py" >>"$results" 2>&1; then st_pass archive-sources "single source, keyed cache name, stale snapshots deleted"
    else
        st_fail archive-sources "see fixture output above"
    fi
    # AxesAcceptance: the pixel comparator against decoded PNGs and its refusal mutants. It needs
    # ffmpeg, so without one it says NOT_RUN with its reason. Its test-gate row read no_runner until
    # this line. REPORT-ONLY this round, same rule.
    st_axes_ffmpeg=$(command -v ffmpeg || true)
    if [ -z "$st_axes_ffmpeg" ]; then st_note "NOT_RUN axes-acceptance: no ffmpeg on PATH (the suite compares decoded PNGs)"
    elif /usr/bin/python3 "$st_root/Tests/AxesAcceptance/run.py" >>"$results" 2>&1; then st_pass axes-acceptance "comparator verdicts, refusal mutants and the launch guards hold"
    else
        st_fail axes-acceptance "see fixture output above"
    fi
    # SubtitleSamplePaused: while paused the subtitle tick took a capture every 0.1 s tick (222 samples, 151
    # blocked in the capture); it must sample on subtitle geometry change or once per second, and playing is
    # unchanged. Its test-gate row read no_runner until this line. REPORT-ONLY this round (owner order via main,
    # 2026-12-14, same rule as zoom-clamp and magnet-policy): a red prints its FAIL row and does not refuse the
    # install; it goes blocking after one green on the owner's Mac. The runner path and st_pass share one line on
    # purpose: tools/test_gate_manifest.py classifies a suite only from the line that names Tests/<suite>/.
    if /usr/bin/python3 "$st_root/Tests/SubtitleSamplePaused/run.py" >>"$results" 2>&1; then st_pass subtitle-sample-paused "paused subtitle tick samples on geometry change or once per second"
    else
        st_note "FAIL subtitle-sample-paused (report-only, does not refuse this install): see fixture output above"
    fi
    # DeadTapRebuild: the liveness rebuild is a bounded recovery attempt (owner 2026-12-11: ~40 dead-tap
    # rebuilds in one session, each a teardown and a capture gap, and the tap never came back by rebuilding).
    # REPORT-ONLY this round, same rule as zoom-clamp and magnet-policy: a red prints its FAIL row and does not
    # refuse the install. The runner path and st_pass share one line for tools/test_gate_manifest.py.
    if /usr/bin/python3 "$st_root/Tests/DeadTapRebuild/run.py" >>"$results" 2>&1; then st_pass dead-tap-rebuild "liveness rebuild is capped and stops cycling"
    else
        st_note "FAIL dead-tap-rebuild (report-only, does not refuse this install): see fixture output above"
    fi
    if [ "$selftest_mode" = full ]; then
    # Optional E1 has its own verdict; never increment lifecycle pass/fail counters.
    if [ "$requested_test_engine" = gorav ]; then
        if GOR_ENGINE=gorav bash "$st_root/Tests/PlayerBackend/selftest.sh" >>"$results" 2>&1; then :
        else st_note "FAIL gorav-e1 (optional; delivery-gate183 unchanged)"; fi
    fi
    # Block184 new feature legs are explicit full-only, never part of automatic lifecycle delivery.
    if sh "$st_root/Tests/Block185/run.sh" >>"$results" 2>&1; then st_pass 185-production-contracts; else st_fail 185-production-contracts "see fixture output"; fi
    if /usr/bin/python3 "$st_root/Tests/Block185/render-mpv.py" "$st_root/.gor-selftest-185-pngs" >>"$results" 2>&1; then st_pass 185a-production-render; else st_fail 185a-production-render "see fixture output and retained PNGs"; fi
    if sh "$st_root/Tests/VRProjection/run.sh" >>"$results" 2>&1; then st_pass 184-2-recognition; else st_fail 184-2-recognition "see fixture output"; fi
    if sh "$st_root/Tests/Block184/run.sh" >>"$results" 2>&1; then st_pass 184-3-5-7-contracts; else st_fail 184-3-5-7-contracts "see fixture output"; fi
    # A3 (block 2452): the chrome rail mapping, compiled from the production source and run in
    # seconds. Until this line the suite was recorded as runner_not_called in test-gate.tsv; the
    # gate now runs it, so the rail change is checked against the table it was cut from.
    st_swiftc=$(xcrun -f swiftc 2>/dev/null || command -v swiftc || true)
    if [ -n "$st_swiftc" ] && PATH="$(dirname "$st_swiftc"):$PATH" /usr/bin/python3 "$st_root/Tests/ZoomChromeGeometry/run.py" --repo-root "$st_root" --require-swift >>"$results" 2>&1; then st_pass zoom-chrome-geometry "a3 rail vectors compiled from the tree"; else st_fail zoom-chrome-geometry "see fixture output"; fi
    # t3: a launched build releases the build lock; a second build runs while
    # the app is still open (176 item 1), timed.
    if [ "$st_prebuilt" = 1 ]; then
        # t3 pre-swap: runs for real against a DISPOSABLE APFS clone of this context's source. The clone's build.sh builds and launches
        # the clone's own app (exact clone path); nothing in the installed app, the stage app or the real project is touched.
        local t3root t3app t3bin t3a t3n=0 t3lock=false t3saw=false t3rc=0
        t3root=$(mktemp -d "$GOR_TMP_ROOT/selftest-t3.XXXXXXXX"); t3app="$t3root/proj/gor.app"; t3bin="$t3app/Contents/MacOS/$app_name"
        s=$(date +%s)
        if gor_st_clone_tree "$st_root" "$t3root/proj" >>"$buildlog" 2>&1; then
            GOR_SNAPSHOT= GOR_SNAPSHOT_PATH= GOR_SNAPSHOT_ORIG= GOR_PROJECT_ROOT= bash "$t3root/proj/build.sh" --log off >>"$buildlog" 2>&1 &
            t3a=$!
            while [ "$t3n" -lt 36000 ]; do
                if [ "$(cat "$t3root/proj/.gor-build.lock/pid" 2>/dev/null)" = "$t3a" ]; then t3saw=true; fi
                if [ "$t3saw" = true ] && [ ! -d "$t3root/proj/.gor-build.lock" ] && [ -n "$(/usr/bin/python3 "$hn_root/tools/axes_acceptance.py" --list-interactive "$t3bin" 2>/dev/null)" ]; then t3lock=true; break; fi
                kill -0 "$t3a" 2>/dev/null || break
                sleep 0.05; t3n=$((t3n+1))
            done
            if [ "$t3lock" != true ]; then
                st_fail t3-rebuild-while-open "isolated clone: first build's launch did not release the lock in time"
                kill "$t3a" 2>/dev/null || true; wait "$t3a" 2>/dev/null || true
            else
                GOR_SNAPSHOT= GOR_SNAPSHOT_PATH= GOR_SNAPSHOT_ORIG= GOR_PROJECT_ROOT= bash "$t3root/proj/build.sh" --no-launch >>"$buildlog" 2>&1 || t3rc=$?
                if [ "$t3rc" -eq 0 ]; then st_pass t3-rebuild-while-open "$(( $(date +%s) - s ))s isolated clone"
                else st_fail t3-rebuild-while-open "isolated clone: second build failed while the clone app was open rc=$t3rc"; fi
                /usr/bin/python3 "$hn_root/tools/axes_acceptance.py" --stop-interactive "$t3bin" >>"$buildlog" 2>&1 || true   # exact clone binary only
                wait "$t3a" 2>/dev/null || true
            fi
        else st_fail t3-rebuild-while-open "could not create isolated clone"; fi
        rm -rf "$t3root"
    else
    s=$(date +%s)
    bash "$st_root/build.sh" --log off >>"$buildlog" 2>&1 &
    local a=$! n=0 lockfree=false saw_a_lock=false
    while [ "$n" -lt 36000 ]; do
        if [ "$(cat "$st_root/.gor-build.lock/pid" 2>/dev/null)" = "$a" ]; then saw_a_lock=true; fi
        if [ "$saw_a_lock" = true ] && [ ! -d "$st_root/.gor-build.lock" ] && st_running; then lockfree=true; break; fi
        kill -0 "$a" 2>/dev/null || break
        sleep 0.05; n=$((n+1))
    done
    if [ "$lockfree" != true ]; then
        st_fail t3-rebuild-while-open "first build's launch did not release the lock in time"
        kill "$a" 2>/dev/null || true; wait "$a" 2>/dev/null || true
    else
        if /usr/bin/python3 "$hn_root/tools/gor_step.py" "selftest build" bash "$st_root/build.sh" --no-launch >>"$buildlog" 2>&1; then
            st_pass t3-rebuild-while-open "$(( $(date +%s) - s ))s"
        else
            st_fail t3-rebuild-while-open "second build failed while the app was open"
        fi
        wait "$a" 2>/dev/null || true
    fi

    fi
    if [ "$selftest_mode" = full ]; then
    # Explicit full-only: no rollback-clone child build during ordinary update.
    # t3b: actual build + shipped --rollback while the real app stays open.
    # Isolate source/app/backups: rollback must never revert the current update.
    local rbtest rbcopy
    rbtest=$(mktemp -d "$GOR_TMP_ROOT/selftest-rollback.XXXXXXXX")
    rbcopy="$rbtest/proj"
    if /usr/bin/python3 - "$st_root" "$rbcopy" <<'GOR_ROLLBACK_COPY'
import os,shutil,sys,ctypes
from pathlib import Path
src,dst=map(Path,sys.argv[1:])
# clonefile provides cp -c cloning semantics, but unlike cp it NEVER falls back to
# byte copying on unsupported filesystems. Refuse before any large copy.
lib=ctypes.CDLL('/usr/lib/libSystem.B.dylib',use_errno=True)
clone=lib.clonefile;clone.argtypes=[ctypes.c_char_p,ctypes.c_char_p,ctypes.c_int];clone.restype=ctypes.c_int
cloned_bytes=0
def clone_only(source,target):
    global cloned_bytes
    if clone(os.fsencode(source),os.fsencode(target),0)!=0:
        raise OSError(ctypes.get_errno(),'APFS clone refused; no byte-copy fallback')
    cloned_bytes+=os.stat(source).st_size
    return target
dst.mkdir()
shutil.copytree(src/'Sources',dst/'Sources',symlinks=True,copy_function=clone_only)
if (src/'Packages').exists():shutil.copytree(src/'Packages',dst/'Packages',symlinks=True,copy_function=clone_only)
if (src/'selftest-fixtures').exists():shutil.copytree(src/'selftest-fixtures',dst/'selftest-fixtures',symlinks=True,copy_function=clone_only)
for name in ['Package.swift','build.sh','gor-selftest.sh']:
    if (src/name).exists():clone_only(src/name,dst/name)
if (src/'Resources').exists():
    shutil.copytree(src/'Resources',dst/'Resources',symlinks=True,copy_function=clone_only,ignore=lambda p,n:['vendor'] if Path(p)==src/'Resources' else [])
    if (src/'Resources/vendor').exists():
        shutil.copytree((src/'Resources/vendor').resolve(),dst/'Resources/vendor',symlinks=True,copy_function=clone_only)
print('t3b APFS clone-only logical-bytes='+str(cloned_bytes)+'; zero byte-copy fallback',flush=True)
backup=dst/'.gor-backups/000000-000000-selftest';backup.mkdir(parents=True)
shutil.copy2(dst/'Package.swift',backup/'Package.swift')
(backup/'changes.txt').write_text('changed\tPackage.swift\n')
with (dst/'Package.swift').open('a') as f:f.write('\n// selftest rollback marker\n')
GOR_ROLLBACK_COPY
    then
        st_quit || return 1; open -g -n "$app" --args --gor-no-activate || true
        if st_wait_running 120; then
            s=$(date +%s)
            local rb_rc=0
            GOR_SNAPSHOT= GOR_SNAPSHOT_PATH= GOR_SNAPSHOT_ORIG= GOR_PROJECT_ROOT= \
               bash "$rbcopy/build.sh" --no-launch --rollback 000000-000000-selftest >"$rbtest/rollback.log" 2>&1 || rb_rc=$?
            cat "$rbtest/rollback.log" >>"$buildlog"
            if [ "$rb_rc" -ne 0 ]; then
                st_fail t3b-rollback-open "isolated build/rollback rc=$rb_rc; see bounded result diagnostics"
                /usr/bin/python3 - "$rbtest/rollback.log" <<'GOR_ROLLBACK_DIAG' | tee -a "$results"
import pathlib,re,sys
p=pathlib.Path(sys.argv[1])
with p.open('rb') as f:
    f.seek(0,2);size=f.tell();f.seek(max(0,size-65536));lines=f.read(65536).decode('utf-8','replace').splitlines()
for name,pattern in [
 ('asset-containment',r'external assets preflight:'),
 ('compile-error',r'error:'),
 ('signing',r'(?:signing|signature).*(?:failed|refused|cannot|invalid)'),
 ('vendor-gate',r'lifeline:|mpv gate:'),
 ('rollback',r'rollback:.*(?:failed|missing|no backup)'),
 ('source-lock',r'lock.*(?:held|mismatch|exists)'),
]:
    count=sum(bool(re.search(pattern,l,re.I)) for l in lines)
    if count:print('t3b-diagnostic '+name+' count='+str(count))
GOR_ROLLBACK_DIAG
            elif ! cmp -s "$st_root/Package.swift" "$rbcopy/Package.swift"; then
                st_fail t3b-rollback-open "isolated rollback did not restore exact Package.swift"
            elif ! st_running; then
                st_fail t3b-rollback-open "real app closed during test; lifetime/rollback outcome not qualified"
            else
                st_pass t3b-rollback-open "$(( $(date +%s) - s ))s isolated actual source/build/rollback; real app stayed open"
            fi
        else st_fail t3b-rollback-open "real app not running before isolated rollback"; fi
    else st_fail t3b-rollback-open "could not create isolated source copy"; fi
    rm -rf "$rbtest" # only this test's mktemp tree, never real project/source.

    # verified-tag flow on a SCRATCH tag, SCRATCH sidecar, SCRATCH project:
    # the real gor-verified tag, sidecar and project tree are never touched.
    local sc scp scs stag
    sc=$(mktemp -d "$GOR_TMP_ROOT/selftest-scratch.XXXXXXXX")
    scp="$sc/proj"
    scs="$sc/sidecar"
    stag="scratch-verified-$$"
    mkdir -p "$scp/Sources/gor" "$scs/archive/gor/Sources/gor"
    cp "$st_root/build.sh" "$scp/build.sh"
    cp "$st_root/Package.swift" "$scp/Package.swift" 2>/dev/null || true
    echo '// scratch' > "$scp/Sources/gor/Scratch.swift"
    cp "$scp/build.sh" "$scs/archive/gor/build.sh"
    cp "$scp/Package.swift" "$scs/archive/gor/Package.swift" 2>/dev/null || true
    cp "$scp/Sources/gor/Scratch.swift" "$scs/archive/gor/Sources/gor/Scratch.swift"
    local ok=true unv orig_sha
    git -C "$scs" init -q && git -C "$scs" add -A && git -C "$scs" -c user.name=gor-selftest -c user.email=gor-selftest@localhost commit -qm scratch || ok=false
    orig_sha=$(shasum -a 256 "$scp/Sources/gor/Scratch.swift" | awk '{print $1}')
    env -u GOR_SOURCE_QUARANTINE GOR_DST="$scs" GOR_VERIFIED_TAG="$stag" bash "$scp/build.sh" --no-build --verified >>"$buildlog" 2>&1 || ok=false
    echo '// touched' >> "$scp/Sources/gor/Scratch.swift"
    cp "$scp/Sources/gor/Scratch.swift" "$scs/archive/gor/Sources/gor/Scratch.swift"
    git -C "$scs" add -A && git -C "$scs" -c user.name=gor-selftest -c user.email=gor-selftest@localhost commit -qm touch || ok=false
    unv=$(env -u GOR_SOURCE_QUARANTINE GOR_DST="$scs" GOR_VERIFIED_TAG="$stag" bash "$scp/build.sh" --no-build --unverified 2>&1) || ok=false
    [ "$(printf '%s\n' "$unv" | grep -c .)" = "1" ] || { ok=false; echo "      selftest: --unverified printed $(printf '%s\n' "$unv" | grep -c .) lines, expected 1"; }
    env -u GOR_SOURCE_QUARANTINE GOR_DST="$scs" GOR_VERIFIED_TAG="$stag" bash "$scp/build.sh" --no-build --rollback verified >>"$buildlog" 2>&1 || ok=false
    [ "$(shasum -a 256 "$scp/Sources/gor/Scratch.swift" | awk '{print $1}')" = "$orig_sha" ] || { ok=false; echo "      selftest: scratch file sha mismatch after --rollback verified"; }
    # restore the touched state via the shipped undo of the pre-rollback backup
    bash "$scp/build.sh" --no-build --rollback >>"$buildlog" 2>&1 || ok=false
    grep -q '^// touched' <(tail -1 "$scp/Sources/gor/Scratch.swift") || { ok=false; echo "      selftest: shipped --rollback did not restore the touched file"; }
    # the source backup holds the touched file
    local bb; bb=$(ls -1d "$scp"/.gor-backups/*-pre-rollback-verified 2>/dev/null | head -1)
    [ -n "$bb" ] && grep -q '^changed	Sources/gor/Scratch.swift$' "$bb/changes.txt" && tail -1 "$bb/Sources/gor/Scratch.swift" | grep -q '^// touched' || { ok=false; echo "      selftest: pre-rollback-verified backup does not hold the touched file"; }
    git -C "$scs" tag -d "$stag" >/dev/null 2>&1 || true
    rm -rf "$sc"
    if [ "$ok" = true ]; then st_pass verified-tag-scratch; else st_fail verified-tag-scratch "scratch tag flow broke (see .gor-selftest-build.log)"; fi

    fi

    fi  # explicit full-only rollback and scratch qualification

    st_quit || true
    if st_wait_gone 30; then
        # A leg this mode does not run is NOT_RUN, never FAIL: the verdict comes from the harness's own counts
        # (SELFTEST-VERDICT passed/failed/skipped), not from the exit code, which the owner's 2026-12-12 run
        # returned non-zero on with every leg skipped and nothing red.
        lc_out=$(GOR_LIFETIME_FULL=$([ "$selftest_mode" = full ] && echo 1 || echo 0) /usr/bin/python3 "$hn_root/tools/gor_step.py" "lifecycle selftest" bash "$hn_root/gor-selftest.sh" --lifeline-only 2>&1); lc_rc=$?
        printf '%s\n' "$lc_out" | while IFS= read -r lc_line; do st_note "$lc_line"; done
        lc_verdict=$(printf '%s\n' "$lc_out" | grep -m1 '^SELFTEST-VERDICT ' || true)
        lc_failed=$(printf '%s' "$lc_verdict" | sed -n 's/.*failed=\([0-9][0-9]*\).*/\1/p')
        lc_passed=$(printf '%s' "$lc_verdict" | sed -n 's/.*passed=\([0-9][0-9]*\).*/\1/p')
        lc_skipped=$(printf '%s' "$lc_verdict" | sed -n 's/.*skipped=\([0-9][0-9]*\).*/\1/p')
        if [ -z "$lc_verdict" ]; then
            if [ "$lc_rc" = 0 ]; then st_pass lifecycle-external; else st_fail lifecycle-external "no SELFTEST-VERDICT line and rc=$lc_rc; the harness reported nothing to judge"; fi
        elif [ "${lc_failed:-0}" -gt 0 ]; then
            st_fail lifecycle-external "${lc_failed} leg(s) ran red; the FAIL lines above name them"
        elif [ "${lc_passed:-0}" -gt 0 ]; then
            st_pass lifecycle-external "${lc_passed} leg(s) ran, ${lc_skipped:-0} not run in this mode"
        else
            st_skip lifecycle-external "no leg ran in this mode (${lc_skipped:-0} not run); nothing decided either way"
        fi
        # 191a A acceptance: real installed-menu walk; the pixel verdict is computed, never claimed by the runner.
        if [ "$selftest_mode" = full ] && [ -f "$hn_root/tools/store_acceptance.py" ]; then echo "store acceptance: every 3D source x output pair plus sequences 1-5 through the real menu and store; about 10 min; hard cap 15 min"; store_rc=0; store_out=$(GOR_STEP_LIMIT=900 /usr/bin/python3 "$hn_root/tools/gor_step.py" "store acceptance" /usr/bin/python3 "$hn_root/tools/store_acceptance.py" "$st_root" 2>&1) || store_rc=$?; printf '%s\n' "$store_out" | { grep 3D-STORE || true; } | while read -r l; do st_note "store: $l"; done; if [ "$store_rc" = 0 ]; then st_pass store-acceptance; elif [ "$store_rc" = 2 ] && printf '%s\n' "$store_out" | grep -q '3D-STORE v1 verdict=NOT_RUN'; then store_not_run=true; st_note "NOT_RUN store-acceptance: $(printf '%s\n' "$store_out" | grep '3D-STORE v1 verdict=NOT_RUN' | tail -1)"; else st_fail store-acceptance "store/menu/keys case failed; the 3D-STORE lines above name the case and reason"; fi; fi
    else st_fail lifecycle-external "prior gor did not quit; refused extra test instance"; fi

    if [ "$selftest_mode" = full ] && [ -f "$hn_root/tools/owner_action_acceptance.py" ]; then
        st_note "KNOWN-RESIDUAL base02004a518: cinema_pose ShiftR pin; preview_pack two text pins; row_wiring ShiftD pin; old onBack2D test API; gpu_pose D3_TITLE_tex; surface_anchor old output pin; axes_gpu killed on base and candidate, incomplete"; st_quit || true; if st_wait_gone 30; then for owner_kind in ordinary native; do owner_rc=0; owner_arg=""; [ "$owner_kind" != native ] || owner_arg="--native"; owner_out=$(GOR_STEP_LIMIT=90 /usr/bin/python3 "$hn_root/tools/gor_step.py" "owner action $owner_kind" /usr/bin/python3 "$hn_root/tools/owner_action_acceptance.py" "$st_root" $owner_arg 2>&1) || owner_rc=$?; printf '%s\n' "$owner_out" | while IFS= read -r line; do st_note "$line"; done; st_note "3D-OWNER-ACTION leg=$owner_kind rc=$owner_rc"; if [ "$owner_rc" = 2 ]; then store_not_run=true; elif [ "$owner_rc" != 0 ]; then st_fail "owner-action-$owner_kind" "applied-state acceptance failed; see receipts"; fi; done; else st_note "NOT_RUN owner-actions prior interactive process still running"; store_not_run=true; fi
    fi
    if [ "$selftest_mode" != full ]; then st_skip 3D-kabul "calistirilmadi (lifecycle-only mode)"; st_skip store-acceptance "not run in lifecycle-only mode"; st_skip owner-actions "not run in lifecycle-only mode"; fi
    if [ "$st_prebuilt" = 1 ]; then st_quit || true; st_wait_gone 30 || st_fail gate-stop-tested-app "tested app (exact path) did not quit"; else
    st_quit || true; if st_wait_gone 30; then st_note "RELAUNCH prior_exact_path_processes=gone requested_epoch=$(date +%s)"; open -g -n "$app" --args --gor-background-start 2>/dev/null || st_fail t1-relaunch-open "explicit app launch failed"; else st_fail t1-relaunch-fresh "prior exact-path process did not quit"; fi
    if st_wait_running 60; then for fresh_pid in $(/usr/bin/python3 "$hn_root/tools/axes_acceptance.py" --list-interactive "$bin"); do st_note "RELAUNCH pid=$fresh_pid started=$(ps -p "$fresh_pid" -o lstart=) $(tr '\n' ' ' < "$app/Contents/Resources/build-id.txt")"; done; echo "gor left running."; else st_fail t1-relaunch-stay "app not running after final relaunch"; fi
    fi
    ran_names=$(for n in ${pass_names[@]+"${pass_names[@]}"}; do printf "PASS %s; " "$n"; done)$(for n in ${fail_names[@]+"${fail_names[@]}"}; do printf "FAIL %s; " "$n"; done)
    failed_names=$(for n in ${fail_names[@]+"${fail_names[@]}"}; do printf "%s " "$n"; done)
    # A count is not a name. On the owner's 2026-12-14 run the line said not_run=3 and nothing said
    # which three, so the three cases a reader needed were the three the line did not print.
    local skip_detail="$skips" sn
    if [ "$skips" -gt 0 ]; then
        skip_detail="$skips ("
        for sn in ${skip_names[@]+"${skip_names[@]}"}; do skip_detail="$skip_detail$sn, "; done
        skip_detail="${skip_detail%, })"
    fi
    if [ $((pass+fail)) -eq 0 ]; then st_note "SELFTEST RAN 0: no check reached PASS or FAIL in this mode"
    else st_note "SELFTEST RAN $((pass+fail)): ${ran_names%; }"; fi
    if [ "$fail" -eq 0 ] && [ "$store_not_run" = true ]; then st_note "SELFTEST PARTIAL $pass passed; store-acceptance NOT_RUN; not_run=$skip_detail"; elif [ "$fail" -eq 0 ]; then
        st_note "SELFTEST PASS $pass/$((pass+fail)) $(( $(date +%s) - t0 ))s not_run=$skip_detail"
    else
        st_note "SELFTEST FAIL $pass/$((pass+fail)) $(( $(date +%s) - t0 ))s failed=${failed_names% } not_run=$skip_detail"
    fi
    [ "$fail" -eq 0 ]
}

# Result recording never calls the selftest in an if/|| context: doing so
# would disable errexit throughout its body. A bare failing call reaches EXIT.
update_stage=build
update_result_attempted=false
update_results_fresh=false
update_compile_detail=""
update_t0=0
update_timer_scope="full invocation"
update_against=""
# Runs a shell function in its own subshell with errexit genuinely ON (never under ||, if or !, which would disable it),
# bounded by a watchdog. The caller reads the exit status from $1 (a file), so no || / if context is needed.
gor_bounded_run() {
    local rcfile="$1" limit="$2" pid wd rc; shift 2
    rm -f "$rcfile.timeout"
    # Job control gives the run its own process group. On timeout the watchdog records the descendant PID list BEFORE signalling (children
    # reparent once their parent dies), sends TERM to group + list, waits 5 s, then KILLs group + list. The caller waits for that to finish.
    set -m
    ( set -e; "$@" ) &
    pid=$!
    ( sleep "$limit"; echo "bounded run exceeded ${limit}s; terminating process group $pid" >&2; : > "$rcfile.timeout"
      list=$(gor_tree_pids "$pid"); gor_signal_list TERM "$pid" $list; sleep 5; gor_signal_list KILL "$pid" $list ) >/dev/null 2>&1 &
    wd=$!
    set +m
    set +e; wait "$pid"; rc=$?; set -e
    if [ -e "$rcfile.timeout" ]; then wait "$wd" 2>/dev/null || true   # let the TERM-then-KILL sweep finish
    else kill -- "-$wd" 2>/dev/null || kill "$wd" 2>/dev/null; wait "$wd" 2>/dev/null || true; fi
    printf '%s\n' "$rc" > "$rcfile"
    return 0
}
# Root pid plus every descendant found through ppid links.
gor_tree_pids() {
    /bin/ps -axo pid=,ppid= | /usr/bin/awk -v r="$1" '{pp[$1]=$2} END{q[r]=1; ch=1; while(ch){ch=0; for(k in pp) if(!(k in q) && (pp[k] in q)){q[k]=1; ch=1}} for(k in q) print k}'
}
# gor_signal_list SIG ROOT PID...: signals the root's process group, then each listed pid.
gor_signal_list() {
    local sig="$1" root="$2" p; shift 2
    kill -"$sig" -- "-$root" 2>/dev/null || true
    for p in "$@"; do kill -"$sig" "$p" 2>/dev/null || true; done
}

# 199dn item 1, selftest half: candidate STAGED app vs retained installed app, BEFORE the swap.
# Exact-path launch/stop only, sequential, each run in a subshell so GOR_SELFTEST/exit never leak.
# Prebuilt mode never rebuilds or swaps; the post-install full selftest still runs every leg.
gor_update_preswap_gate() {
    local ev gate base_root old_sha base_id cand_id rc_b=0 rc_c=0 crc=0 inst_bin cand_bin
    gate="$project_root/tools/candidate_gate.py"
    ev=$(cat "$project_root/.gor-gate-evidence/current" 2>/dev/null) || ev=""
    [ -f "$gate" ] && [ -d "$ev" ] || { echo 'swap gate: gate tool or evidence dir missing; refusing swap (no fail-open)' >&2; exit 1; }
    [ -d "$installed_app" ] || { echo 'swap gate: no installed app to compare against: baseline UNKNOWN; refusing swap' >&2; exit 1; }
    old_sha=$(cat "$ev/installed.sha" 2>/dev/null) || exit 1
    base_root="$ev/base/archive/gor"
    [ -d "$base_root" ] || { echo 'swap gate: pinned baseline source missing; refusing swap' >&2; exit 1; }
    # vendor payload is shared and untracked in the sidecar: link it, same product identity
    if [ ! -e "$base_root/Resources/vendor" ]; then mkdir -p "$base_root/Resources" && ln -s "$project_root/Resources/vendor" "$base_root/Resources/vendor" || exit 1; fi
    inst_bin="$installed_app/Contents/MacOS/$app_name"; cand_bin="$stage_app/Contents/MacOS/$app_name"
    base_id=$(cat "$installed_app/Contents/Resources/build-id.txt" 2>/dev/null | tr '\n' ' ')
    cand_id=$(cat "$stage_app/Contents/Resources/build-id.txt" 2>/dev/null | tr '\n' ' ')
    printf 'baseline app=%s build-id=%s source=%s\ncandidate app=%s build-id=%s source=%s\n' "$installed_app" "$base_id" "$old_sha" "$stage_app" "$cand_id" "$project_root" | tee "$ev/selftest-contexts.txt"
    { echo "harness root (SAME for baseline and candidate; tested sources differ): $project_root"; ( cd "$project_root" && /usr/bin/shasum -a 256 gor-selftest.sh tools/store_acceptance.py tools/owner_action_acceptance.py tools/axes_acceptance.py tools/gor_step.py tools/candidate_gate.py 2>&1 ); } | tee -a "$ev/selftest-contexts.txt"
    [ -n "$cand_id" ] || { echo 'swap gate: candidate app has no build-id evidence; refusing swap' >&2; exit 1; }
    stop_running_gor || { echo 'swap gate: could not stop the running app; apps unchanged' >&2; exit 1; }
    gor_update_progress "swap gate: selftest-full on installed baseline (exact path, prebuilt)"
    GOR_ST_PREBUILT=1 GOR_ST_HARNESS="$project_root" GOR_ST_ROOT="$base_root" GOR_ST_APP="$installed_app" GOR_ST_BIN="$inst_bin" GOR_ST_RESULTS="$ev/base-selftest.txt" GOR_ST_BUILDLOG="$ev/base-selftest-build.log" \
        gor_bounded_run "$ev/base-selftest.rc" 3600 gor_selftest full
    rc_b=$(cat "$ev/base-selftest.rc" 2>/dev/null || echo 99)
    gor_update_progress "swap gate: selftest-full on staged candidate (exact path, prebuilt)"
    GOR_ST_PREBUILT=1 GOR_ST_HARNESS="$project_root" GOR_ST_ROOT="$project_root" GOR_ST_APP="$stage_app" GOR_ST_BIN="$cand_bin" GOR_ST_RESULTS="$ev/cand-selftest.txt" GOR_ST_BUILDLOG="$ev/cand-selftest-build.log" \
        gor_bounded_run "$ev/cand-selftest.rc" 3600 gor_selftest full
    rc_c=$(cat "$ev/cand-selftest.rc" 2>/dev/null || echo 99)
    /usr/bin/python3 "$gate" selftest-parse "$ev/base-selftest.txt" "$ev/base-selftest.json" --rc "$rc_b"
    /usr/bin/python3 "$gate" selftest-parse "$ev/cand-selftest.txt" "$ev/cand-selftest.json" --rc "$rc_c"
    /usr/bin/python3 "$gate" compare "$ev/base-selftest.json" "$ev/cand-selftest.json" > "$ev/selftest-compare.txt"; crc=$?
    cat "$ev/selftest-compare.txt"
    case "$crc" in 0) echo PASS ;; 3) echo UNKNOWN ;; *) echo FAIL ;; esac > "$ev/selftest_compare.status"
    echo "swap gate: baseline selftest rc=$rc_b candidate selftest rc=$rc_c compare rc=$crc (only 0 installs; any deferred/unknown leg blocks the swap)"
    if [ "$crc" != 0 ]; then
        stop_running_gor || true
        open -g -n "$installed_app" --args --gor-no-activate 2>/dev/null || true   # restore the old app; candidate was never renamed into the installed location
        echo "swap gate: candidate not green; installed app left in place and relaunched. Source was already installed: undo with  bash build.sh --rollback . Evidence: $ev" >&2
        exit 1
    fi
}

# P30: 60 s fixture play through gorav (tools/p30_run.py + p30_fixture_60s*.py, derived from carrier66 a466cbaf).
# Without the runner no metric is invented: p30.json stays absent and the capture says NOT_RUN.
gor_update_p30() {
    local ev; ev=$(cat "$project_root/.gor-gate-evidence/current" 2>/dev/null) || return 0
    [ -d "$ev" ] || return 0
    if [ -f "$project_root/tools/p30_run.py" ]; then
        stop_running_gor || { echo "P30 NOT_RUN: could not stop the running app (exact-path stop)" | tee "$ev/p30.log"; return 0; }
        GOR_STEP_LIMIT=300 /usr/bin/python3 "$project_root/tools/gor_step.py" "p30 60s gorav" /usr/bin/python3 "$project_root/tools/p30_run.py" --seconds 60 --app "$app_bundle/Contents/MacOS/$app_name" --out "$ev/p30.json" >"$ev/p30.log" 2>&1 || true
    else
        echo "P30 NOT_RUN: tools/p30_run.py absent (no durable 60 s fixture/runner delivered yet)" | tee "$ev/p30.log"
    fi
}

# Tools-only measurement. It never stops, installs or modifies the working app.
gor_update_frame_spike() {
    local ev; ev=$(cat "$project_root/.gor-gate-evidence/current" 2>/dev/null) || return 0
    [ -d "$ev" ] || return 0
    gor_update_progress "frame spike: 60s grain clip, 48 steps, six slow x265 encodes; evidence $ev/frame-spike"
    /usr/bin/python3 - "$project_root" "$ev/frame-spike" <<'GOR_FRAME_SPIKE'
import hashlib, importlib.util, json, os, pathlib, platform, shutil, subprocess, sys, time, traceback, uuid
root, base_out = map(pathlib.Path, sys.argv[1:])
revision='c687e3b041bc3911a517ec16f4ac33cce8f1f673dc6e5ed486b8fa859f97648b'
state_dir=root/'.gor-frame-spike-attempts';state_dir.mkdir(exist_ok=True)
marker=state_dir/(revision+'.json')
def atomic_json(path,data):
    temp=path.with_name(path.name+'.'+uuid.uuid4().hex+'.pending')
    with temp.open('x') as f:json.dump(data,f,indent=2);f.flush();os.fsync(f.fileno())
    os.replace(temp,path)
if marker.exists():
    try:previous=json.loads(marker.read_text())
    except Exception as error:
        print('FRAME_SPIKE FAILED marker unreadable, preserved at '+str(marker)+': '+repr(error)+'; no automatic retry',flush=True)
        raise SystemExit(1)
    retry=os.environ.get('GOR_FRAME_SPIKE_RETRY')==revision
    if not retry or previous.get('complete'):
        print('FRAME_SPIKE no new attempt: '+json.dumps(previous)+'. Explicit failed/incomplete retry: GOR_FRAME_SPIKE_RETRY='+revision+' bash build.sh --update',flush=True)
        raise SystemExit(0)
base_out.mkdir(parents=True,exist_ok=True)
out=base_out/(time.strftime('%Y%m%d-%H%M%S')+'-'+uuid.uuid4().hex)
out.mkdir(exist_ok=False)
prior_state={'complete':False,'status':'STARTED','attempt':str(out),'harness_sha256':revision,'delivery':(root/'.gor-delivery.json').read_text() if (root/'.gor-delivery.json').is_file() else 'see current gate source evidence'}
atomic_json(marker,prior_state)

def sha(p):
    h=hashlib.sha256()
    with open(p,'rb') as f:
        for b in iter(lambda:f.read(1048576),b''):h.update(b)
    return h.hexdigest()
record={'status':'NOT_RUN','measurement_only':True,'native_product_qualification':False}
try:
    if not hasattr(pathlib.Path,'is_relative_to'):raise RuntimeError('Python >=3.9 required; no substitute installed')
    if platform.system()!='Darwin':raise RuntimeError('Mac measurement requires Darwin')
    source=root/'tools/mac_frame_spike'
    reviewed={'mac_frame_spike.py':'c687e3b041bc3911a517ec16f4ac33cce8f1f673dc6e5ed486b8fa859f97648b','test_mac_frame_spike.py':'073c00fac0e9b00de7a35c4c291dba02eb0d30f05b95abb960d9dd6be4fc988c','receipt.schema.json':'6849ce6bcb7dd78088e92152c652bdb57a6fdde4bb44aded7c259039274bef66'}
    for p,h in reviewed.items():
        if sha(source/p)!=h:raise RuntimeError('reviewed source hash mismatch: '+p)
    dist=(root/'Resources/vendor/mpv').resolve(strict=True); mpv=(dist/'bin/mpv').resolve(strict=True)
    if not mpv.is_relative_to(dist) or not os.access(mpv,os.X_OK):raise RuntimeError('mpv must be executable inside shipped distribution')
    if not (dist/'mpv.conf').is_file():raise RuntimeError('shipped mpv.conf missing')
    for p in ['photon.lua','photon-common.lua','photon-grain.lua','photon-hud.lua','autoload.lua']:
        q=dist/'scripts'/p
        if q.is_symlink() or not q.is_file():raise RuntimeError('required current script missing/nonregular: '+p)
    spec=importlib.util.spec_from_file_location('measurement',source/'mac_frame_spike.py');m=importlib.util.module_from_spec(spec);spec.loader.exec_module(m)
    inventory=m.find_libmpv(str(mpv),str(dist),[])
    if inventory['mpv_inside_dist_root'] is not True:raise RuntimeError('mpv_inside_dist_root must be true')
    ffmpeg=next((pathlib.Path(p) for p in ['/opt/homebrew/bin/ffmpeg','/usr/local/bin/ffmpeg'] if pathlib.Path(p).is_file()),None)
    if ffmpeg is None:raise RuntimeError('Homebrew ffmpeg 8.0.1 missing; nothing downloaded')
    ffmpeg=ffmpeg.resolve(strict=True)
    if '/Cellar/ffmpeg/' not in str(ffmpeg) and '/Cellar/ffmpeg@' not in str(ffmpeg):raise RuntimeError('ffmpeg is not a Homebrew Cellar binary')
    ver=subprocess.check_output([str(ffmpeg),'-version'],text=True).splitlines()[0]
    if not ver.startswith('ffmpeg version 8.0.1 '):raise RuntimeError('requires explicit Homebrew ffmpeg 8.0.1: '+ver)
    free=shutil.disk_usage(out).free
    # Space check only, never a reduced clip, resource throttle, changed preset or shortened sweep.
    storage={'width':1280,'height':720,'source_frames':60*24,'retained_encode_files':7,'bytes_per_yuv420p10_frame':1280*720*3,'capture_frames':48,'capture_bytes_per_frame':1280*720*8,'capture_variants':4,'headroom_fraction':0.25}
    required=int((storage['source_frames']*storage['retained_encode_files']*storage['bytes_per_yuv420p10_frame']+storage['capture_frames']*storage['capture_bytes_per_frame']*storage['capture_variants'])*1.25)
    record['storage_estimate']=storage
    record.update(mpv=str(mpv),dist_root=str(dist),config_dir=str(dist),inventory=inventory,config_manifest=m.tree_manifest(str(dist)),reviewed_sources=reviewed,ffmpeg=str(ffmpeg),ffmpeg_sha256=sha(ffmpeg),ffmpeg_version=ver,free_bytes=free,required_free_bytes=required)
    if free<required:raise RuntimeError('insufficient conservative uncompressed-equivalent storage estimate plus 25 percent headroom; no reduced run')
    runout=out/'run'
    argv=[sys.executable,str(source/'mac_frame_spike.py'),'--mpv',str(mpv),'--dist-root',str(dist),'--config-dir',str(dist),'--ffmpeg',str(ffmpeg),'--out',str(runout),'--size','1280x720','--clip-secs','60','--fps-frames','48','--crfs','12,14,16,18,20,22','--x265-preset','slow']
    record.update(argv=argv,status='RUNNING',started=time.strftime('%Y-%m-%dT%H:%M:%S%z'))
    (out/'hook.json').write_text(json.dumps(record,indent=2)+'\n')
    print('Frame spike running. Full log: '+str(out/'measurement.log')+'; no overall deadline or shortened sweep.',flush=True)
    with (out/'measurement.log').open('w') as log:record['rc']=subprocess.call(argv,stdout=log,stderr=subprocess.STDOUT)
    record['status']='FINISHED' if record['rc']==0 else 'FAILED'
    receipt=runout/'receipt.json'
    if receipt.is_file():
        data=json.loads(receipt.read_text());record['stages']=data.get('stages');record['scope']=data.get('scope');record['actual']=data.get('actual')
        print('Frame spike receipt (request labels are not success; inspect stages and raw failures):\n'+receipt.read_text(),flush=True)
except Exception as e:
    record.update(status='FAILED',detail=repr(e));traceback.print_exc()
finally:
    record['finished']=time.strftime('%Y-%m-%dT%H:%M:%S%z');(out/'hook.json').write_text(json.dumps(record,indent=2)+'\n')
    stages=record.get('stages') or {};prior_state.update(status=record['status'],complete=record['status']=='FINISHED' and bool(stages) and all(v.get('complete') for v in stages.values()),result=str(out/'hook.json'))
    atomic_json(marker,prior_state)
    print('FRAME_SPIKE '+json.dumps(record,default=str),flush=True)
    print('Frame spike evidence retained at '+str(out)+'. No frame-N, renderer-equivalence, HDR/EDR or product qualification claim.',flush=True)
GOR_FRAME_SPIKE
    return 0  # Measurement failure is evidence, never grounds for swapping a broken app.
}

gor_update_capture_compose() {  # writes the one capture file with the summary line on top; never deletes evidence
    local ev; ev=$(cat "$project_root/.gor-gate-evidence/current" 2>/dev/null) || return 0
    [ -d "$ev" ] || return 0
    /usr/bin/python3 "$project_root/tools/candidate_gate.py" assemble "$ev" "$project_root/.gor-selftest-last.txt" "${GOR_BUILD_SH_SHA256_AT_START:-?}" "$ev/capture.txt" >/dev/null 2>&1 || true
    if [ -f "$ev/capture.txt" ]; then
        if [ -f "$ev/frame-spike-console.log" ]; then
            cp -p "$ev/capture.txt" "$ev/capture-before-spike.txt" || return 0
            { cat "$ev/capture-before-spike.txt"; printf '\nFRAME SPIKE MEASUREMENT (no product qualification)\n'; cat "$ev/frame-spike-console.log"; } > "$ev/capture-with-spike.txt" && mv "$ev/capture-with-spike.txt" "$ev/capture.txt"
            update_capture_file="$ev/capture.txt"
        else update_capture_file="$ev/capture.txt"; fi
    fi
}

# Block dia-20261207-1545 C: build.sh releases the build lock before the post-install steps (selftest children take it themselves), so the
# helpers that demand "the caller owns the build lock" always refused. Same reacquire as the restore path: mkdir + pid, only when the lock is
# not already ours; if another build owns it, refuse (return 1) and the caller skips its step, as before.
gor_reacquire_build_lock() {
    if [ "$(cat "$build_lock/pid" 2>/dev/null)" = "$$" ]; then return 0; fi
    mkdir "$build_lock" 2>/dev/null || return 1
    printf '%s\n' "$$" > "$build_lock/pid" || return 1
    return 0
}
# First update after this fix only LISTS what the retirement and the cleanup would delete or move (path and bytes) and removes nothing; it
# leaves the marker; the next update acts. Marker: $HOME/.gor-update-listed-v1.
gor_listonly_marker="$HOME/.gor-update-listed-v1"
gor_listonly_mode() { [ ! -e "$gor_listonly_marker" ]; }
gor_sc_finish() {  # $1 = install_ok (1|0), $2 = why a kept sidecar is kept. Sidecarless phase 2: retire exact sidecar only if bound+ACKed; always remove own temp.
    [ "${GOR_SIDECARLESS:-}" = 1 ] || return 0
    local sc_mod="${GOR_SIDECARLESS_MODULE:-$project_root/tools/gor_sidecarless_update.py}" tok=""
    gor_reacquire_build_lock || { echo 'update: sidecar retirement skipped (another build owns the lock); sidecar kept' >&2; GOR_SIDECARLESS=; return 0; }
    if gor_listonly_mode; then export GOR_UPDATE_LIST_ONLY=1; else unset GOR_UPDATE_LIST_ONLY; fi
    # The token retires the sidecar only for a delivery whose receipt gate passed; a failed check leaves the
    # flag unset (build.sh, continuation) and the sidecar is kept.
    [ "${GOR_SC_CONT_OK:-}" = 1 ] && tok="$GOR_SC_TOKEN"
    /usr/bin/python3 "$sc_mod" finish --project "$project_root" --owner-pid "$$" --install-ok "$1" --result-queued "${GOR_SC_RESULT_QUEUED:-0}" --skip-reason "${2:-}" --token "$tok" || { echo 'update: sidecar retirement not done (kept); see message above' >&2; _gor_update_finding sidecar_retirement 'the sidecar was not retired; it is kept'; }
    GOR_SIDECARLESS=
}

# ── dia-20261206-1925: post-launch watch. The selftest above is lifecycle-only and "gor left running" says nothing about a crash that
#    comes a second later (owner crash 19:05:53, pid 19883, camera path). After the relaunch, watch the new process for 60 s and look for a
#    gor crash report newer than the update start. If the pid dies or a report appears: restore the previous app through the same path as
#    --rollback (source restored from the pre-update backup, normal build, relaunch) and print one ROLLBACK line. No owner step.
#    The watch window includes a camera start: the app opens the camera by itself when it was on in the last session.
#    GOR_POST_LAUNCH_WATCH=0 turns it off (test hook only).
gor_post_launch_watch() {
    [ "${GOR_POST_LAUNCH_WATCH:-0}" = 1 ] || { echo "post-launch watch: not run (the update path is fetch, install, open; bash build.sh --update --watch turns it on)"; return 0; }
    local reports="${GOR_DIAG_REPORTS_DIR:-$HOME/Library/Logs/DiagnosticReports}" marker app_exe n=0 seen=0 crash="" why="" report_new zipf rc=0 prev_id
    app_exe="$installed_app/Contents/MacOS/$app_name"
    marker="$(mktemp "$GOR_TMP_ROOT/launch-marker.XXXXXX")" || { echo "post-launch watch: NOT_RUN (no marker file)"; return 0; }
    touch -t "$(date -r "${update_t0:-$(date +%s)}" +%Y%m%d%H%M.%S 2>/dev/null)" "$marker" 2>/dev/null || true
    echo "post-launch watch: 60 s on $app_exe, crash reports in $reports newer than the update start"
    while [ "$n" -lt 60 ]; do
        report_new="$(find "$reports" -maxdepth 1 -name 'gor-*.ips' -newer "$marker" 2>/dev/null | sort | tail -1)"
        if [ -n "$report_new" ]; then crash="$report_new"; why="crash report"; break; fi
        if pgrep -f "$app_exe" >/dev/null 2>&1; then seen=1
        elif [ "$seen" = 1 ] || [ "$n" -ge 10 ]; then
            sleep 5   # a crash report is written a moment after the process dies
            report_new="$(find "$reports" -maxdepth 1 -name 'gor-*.ips' -newer "$marker" 2>/dev/null | sort | tail -1)"
            crash="${report_new:-none}"; why="pid died"; break
        fi
        sleep 1; n=$((n+1))
    done
    if [ -z "$crash" ]; then rm -f "$marker"; echo "post-launch watch: OK, process alive for 60 s, no crash report"; return 0; fi
    rm -f "$marker"
    # No crash report and the process was alive for 20 s or more: the owner quit it or it exited cleanly. That is not a crash; never replace the install for it
    # (2026-12-07 14:30 the old rule rolled back on "pid died (none)" after about 40 s).
    if [ "$crash" = none ] && [ "$n" -ge 20 ]; then
        echo "post-launch watch: WARN process ended after about ${n}s with no crash report (closed by the owner or a clean exit); no rollback, the new build stays installed"
        return 0
    fi
    if [ "$crash" != none ]; then
        cp "$crash" "/tmp/$(basename "$crash")" 2>/dev/null || true
        zipf="$(ls -1t /tmp/*-gor-log.zip 2>/dev/null | head -1)"
        if [ -n "$zipf" ]; then zip -q -j "$zipf" "$crash" 2>/dev/null || true; fi
    fi
    echo "post-launch watch: $why ($crash); restoring the previous app (same path as --rollback)"
    stop_running_gor || true
    # 1) Instant path: put this run's own previous app back (kept by move at install; own-run identity checks inside). No source needed, no build.
    if [ "${update_swap_completed:-false}" = true ]; then
        update_stage=watch
        if gor_update_restore_current_swap && [ "${update_swap_completed:-false}" = false ]; then
            prev_id="$(tr '\n' ' ' < "$installed_app/Contents/Resources/build-id.txt" 2>/dev/null)"
            echo "ROLLBACK post-launch ${why} ($crash) -> previous app restored by move, build ${prev_id:-unknown}; the crashed build is kept in .gor-stage; source files stay at the new version (the next update replaces them); start gor normally"
            return 0
        fi
        echo "post-launch watch: instant app restore not possible ($update_restore_detail); trying the source rollback" >&2
    fi
    # 2) Source rollback of this run's backup (newest timestamped backup that has changes.txt).
    ( env -u GOR_SELFTEST bash "$project_root/build.sh" --rollback ) || rc=$?
    prev_id="$(tr '\n' ' ' < "$installed_app/Contents/Resources/build-id.txt" 2>/dev/null)"
    if [ "$rc" = 0 ]; then
        echo "ROLLBACK post-launch ${why} ($crash) -> previous build ${prev_id:-unknown}"
    else
        echo "ROLLBACK FAILED rc=$rc after post-launch ${why} ($crash); the installed app was not changed by the failed rollback and is intact (the new build that passed the selftest); do not run --rollback; report this line" >&2
    fi
    return 0
}

# GOR_INSTALL_RECEIPT_BEGIN
# Owner instruction 2026-12-11 15:10: after every update the repository itself says which build is
# installed, so nobody has to send a log. One file per delivery on refs/heads/install-receipts, built
# with plumbing inside the repository that already carries the credential: no worktree is touched and
# no secret is written anywhere. A receipt that cannot be published is kept on disk, the install goes
# on, and the next update retries the kept ones and says how many it published.
gor_install_receipt() {
    local receipts="$HOME/Downloads/gor-install-receipts"
    local published="$receipts/published"
    local res="$installed_app/Contents/Resources" repo file name shown out why kept=0 ok=0
    local build=unknown delivery=unknown tree=unknown verification= reason= match=no
    local qualification="${architecture_qualification:-INCOMPLETE}"
    if ! mkdir -p "$receipts" "$published" 2>/dev/null; then
        echo "install-receipt: not published (no receipt directory); nothing kept"
        return 0
    fi
    if [ -f "$res/build-id.txt" ] && [ ! -L "$res/build-id.txt" ]; then
        while IFS='=' read -r key value; do
            case "$key" in
                commit) build="$value" ;;
                tree) tree="$value" ;;
                delivery) delivery="$value" ;;
            esac
        done < "$res/build-id.txt"
    fi
    verification=$(/usr/bin/python3 -c 'import json,sys;print(json.load(open(sys.argv[1])).get("verification") or "")' "$res/gor-build-provenance.json" 2>/dev/null || :)
    reason=$(/usr/bin/python3 -c 'import json,re,sys;print(re.sub(r"\W+","_",json.load(open(sys.argv[1])).get("reason") or "unknown")[:60])' "$res/gor-build-provenance.json" 2>/dev/null || :)
    [ "$verification" = delivered-tree-installed-bytes ] && match=yes
    [[ "$delivery" =~ ^[0-9a-f]{40}$ ]] || delivery=unknown
    [[ "$tree" =~ ^[0-9a-f]{40}$ ]] || tree=unknown
    [[ "$build" =~ ^[0-9a-f]{64}$ ]] || build=unknown
    if [ "$delivery" = unknown ] && [ "$build" = unknown ]; then
        echo "install-receipt: not published (the installed bundle carries no identity); nothing kept"
        return 0
    fi
    if [ "$delivery" != unknown ]; then name="${delivery:0:12}"; else name="${build:0:12}"; fi
    file="$receipts/$name.txt"; shown="~/Downloads/gor-install-receipts/$name.txt"
    {
        printf 'delivery=%s\n' "$delivery"
        printf 'tree=%s\n' "$tree"
        printf 'build=%s\n' "$build"
        printf 'tree_matches_delivery=%s\n' "$match"
        [ "$match" = yes ] || printf 'tree_match_reason=%s\n' "${reason:-unknown}"
        printf 'installed_at=%s\n' "$(date -u +%Y-%m-%dT%H:%M:%SZ)"
        printf 'update_against=%s\n' "${update_against:-unknown}"
        printf 'build_sh_sha256=%s\n' "${GOR_BUILD_SH_SHA256_AT_START:-unknown}"
        printf 'qualification=%s\n' "$qualification"
    } > "$file" 2>/dev/null || { echo "install-receipt: not published (receipt not writable); nothing kept"; return 0; }
    repo=""
    if [ "${GOR_SIDECARLESS:-}" = 1 ]; then repo="${GOR_CAPTURE_QUARANTINE:-}"; else repo="$(gor_sidecar)"; fi
    [ -n "$repo" ] && [ -d "$repo/.git" ] || repo=""
    if [ -z "$repo" ]; then
        echo "install-receipt: not published (no git repository with origin); kept at $shown for the next run"
        return 0
    fi
    if out=$(/usr/bin/python3 "$project_root/tools/install_receipt.py" --repo "$repo" --file "$file" 2>&1); then
        set -- $out
        mv -f "$file" "$published/$name.txt" 2>/dev/null || true
        echo "install-receipt: published install-receipts/$name.txt -> refs/heads/install-receipts (commit ${2:0:12})"
    else
        why="${out#RECEIPT_KEPT }"; why="${why%%$'\n'*}"
        echo "install-receipt: not published (${why:-unknown reason}); kept at $shown for the next run"
        return 0
    fi
    for file in "$receipts"/*.txt; do
        [ -f "$file" ] || continue
        kept=$((kept + 1))
        if out=$(/usr/bin/python3 "$project_root/tools/install_receipt.py" --repo "$repo" --file "$file" 2>&1); then
            mv -f "$file" "$published/$(basename "$file")" 2>/dev/null || true
            ok=$((ok + 1))
        fi
    done
    [ "$kept" -eq 0 ] || echo "install-receipt: retried $kept kept receipt(s), published $ok"
    return 0
}
# GOR_INSTALL_RECEIPT_END

gor_update_finish() {
    update_stage=selftest
    if [ "${GOR_UPDATE_SELFTEST:-0}" = 1 ]; then
        gor_update_mark "selftest full (--selftest-full)"
        gor_selftest full
    else
        gor_update_mark "selftest not run (the install path carries no test chain; bash build.sh --update --selftest-full runs it)"
    fi
    update_stage=watch
    if [ "${GOR_POST_LAUNCH_WATCH:-0}" = 1 ]; then
        gor_update_mark "post-launch watch (--watch)"
        gor_post_launch_watch
    else
        gor_update_mark "post-launch watch not run (bash build.sh --update --watch turns it on)"
    fi
    update_stage=result
    gor_update_mark "result capture and push"
    _gor_open_log="$HOME/Downloads/gor-install-receipts/update-open-$(date -u +%Y%m%dT%H%M%SZ).log"
    mkdir -p "$HOME/Downloads/gor-install-receipts" 2>/dev/null || true
    gor_install_receipt
    # Block 2468 G3 (architect 02:40): one verdict line, and only this line claims a result. The app is open by
    # now (the build that opens it ran in the installed build.sh), so opened= says what a person can see.
    local _v_sha _v_full _v_exe _v_opened _v_arch _v_tests _v_exe_re _v_try
    _v_full=$(git -C "$(gor_sidecar)" rev-parse HEAD 2>/dev/null || echo unknown)
    _v_sha=$(git -C "$(gor_sidecar)" rev-parse --short HEAD 2>/dev/null || echo unknown)
    _v_exe=$(shasum -a 256 "$installed_app/Contents/MacOS/$app_name" 2>/dev/null | cut -c1-8)
    _v_exe_re=$(printf '%s' "$installed_app/Contents/MacOS/$app_name" | sed 's/[][\.^$*+?(){}|]/\\&/g')
    # Block 2468 G3 (owner 03:33): the update ends by opening the installed build. If a gor is already running,
    # it is stopped through the same mpv-0 path the selftest uses, so what opens is this delivery and not the
    # previous one. opened=yes only when the launch command returned 0 and the process appeared within 5 s.
    _v_opened=no
    if pgrep -f "^$_v_exe_re" >/dev/null 2>&1; then
        /usr/bin/python3 "$project_root/tools/axes_acceptance.py" --stop-interactive "$installed_app/Contents/MacOS/$app_name" >/dev/null 2>&1 || true
        for _v_try in 1 2 3 4 5 6 7 8 9 10; do pgrep -f "^$_v_exe_re" >/dev/null 2>&1 || break; sleep 1; done
        if pgrep -f "^$_v_exe_re" >/dev/null 2>&1; then
            echo "update: a gor process is still running after the stop request; not opening a second instance"
            _v_opened=yes
        fi
    fi
    if [ "$_v_opened" = no ]; then
        if open -n "$installed_app" >>"${_gor_open_log:-/dev/null}" 2>&1; then
            for _v_try in 1 2 3 4 5; do
                if pgrep -f "^$_v_exe_re" >/dev/null 2>&1; then _v_opened=yes; break; fi
                sleep 1
            done
        else
            echo "update: opening the installed build failed (open returned non-zero)"
        fi
    fi
    _v_arch=${architecture_status:-NOT_RUN}
    [ "$_v_arch" = NOT_RUN ] && _v_arch='not run'
    _v_tests="CI receipt $(awk -F'\t' -v s="$_v_full" '$1==s{print $2}' "$project_root/architecture/ci-receipts.tsv" 2>/dev/null | tail -1)"
    [ "$_v_tests" = "CI receipt " ] && _v_tests='CI receipt unknown'
    # Block 2470 J5 (architect 02:55): a provider that could not be built never refuses the install - it costs the export
    # encoders and nothing else - but the verdict line says so, with the reason the driver recorded.
    _v_export=""
    _v_pstate="$HOME/Library/Application Support/gor/provider/provider-state"
    if [ -r "$_v_pstate" ] && [ "$(cut -d' ' -f1 "$_v_pstate" 2>/dev/null)" = failed ]; then
        _v_export=" export x264/x265 unavailable (provider build failed: $(cut -d' ' -f3- "$_v_pstate" 2>/dev/null | head -1))"
    fi
    gor_record_installed "$_v_sha" "${_v_exe:-unknown}" "${branch:-unknown}"   # install succeeded: record it in the repo
    gor_update_verdict "UPDATE installed=${_v_sha} exe=${_v_exe:-unknown} opened=${_v_opened}  (tests: ${_v_tests}; arch: ${_v_arch})${_v_export}"
    if [ "${GOR_UPDATE_CAPTURE:-0}" = 1 ]; then
        gor_update_result_commit 0 || true
        _gor_sc_owned=1; gor_sc_finish 1
    else
        # Block 2468 G2: the result push does not hold the terminal. It runs in its own process, in the same
        # order, with its output in a log; a credential prompt lands in that log and never on the prompt.
        _gor_capture_log="$HOME/Downloads/gor-install-receipts/result-push-$(date -u +%Y%m%dT%H%M%SZ).log"
        mkdir -p "$HOME/Downloads/gor-install-receipts" 2>/dev/null || true
        _gor_sc_owned=1; ( GIT_TERMINAL_PROMPT=0 GIT_ASKPASS=/usr/bin/true SSH_ASKPASS=/usr/bin/true \
            gor_update_result_commit 0 || true; gor_sc_finish 1 ) >>"$_gor_capture_log" 2>&1 &
        disown "$!" 2>/dev/null || true
        echo "update: result push runs in the background (log: $_gor_capture_log); bash build.sh --update --capture waits for it"
    fi
    gor_update_summary
    echo "update total ($update_timer_scope, including result push): $(( $(date +%s) - update_t0 ))s"
    [ -z "${GOR_UPDATE_STAGES:-}" ] || rm -f "$GOR_UPDATE_STAGES" 2>/dev/null
    exit 0
}

gor_update_result_commit() {
    local rc="$1" sync_dir branch build_sha ts msg elapsed detail=""
    update_result_attempted=true  # exactly one attempt, even if commit fails
    sync_dir="$(gor_sidecar)"; branch="$(gor_sidecar_branch)"
    if [ "${GOR_SIDECARLESS:-}" != 1 ]; then
    [ -d "$sync_dir/.git" ] || { echo "update: result not recorded (no sidecar)" >&2; return 1; }
    gor_st_wait_source_lock || { echo "update: result not recorded (source lock held)" >&2; return 1; }
    [ "$(git -C "$sync_dir" symbolic-ref --quiet --short HEAD)" = "$branch" ] || { echo "update: result not recorded (wrong sidecar branch)" >&2; return 1; }
    git -C "$sync_dir" diff --cached --quiet || { echo "update: result not recorded (staged changes present)" >&2; return 1; }
    else [ -d "${GOR_CAPTURE_QUARANTINE:-/nonexistent}/.git" ] || { echo "update: result not recorded (no own capture repo)" >&2; return 1; }; fi
    build_sha="$GOR_BUILD_SH_SHA256_AT_START"
    ts=$(date +%y%m%d-%H%M%S) || return 1
    elapsed=$(( $(date +%s) - update_t0 ))
    if [ "$update_results_fresh" = true ]; then
        detail=$(cat "$project_root/.gor-selftest-last.txt") || return 1
    fi
    # Minimal update does not consume a stale baseline/spike capture.
    if [ -n "${update_capture_file:-}" ]; then detail="$(cat "$update_capture_file")"$'\n'"$detail"; fi   # summary line on top, raw logs embedded
    for ud in "${update_compile_detail:-}" "${update_restore_detail:-}"; do [ -n "$ud" ] && detail="$detail"$'\n'"$ud"; done
    if [ "$rc" -ne 0 ]; then
        detail="$detail
FAIL update-$update_stage: rc=$rc after ${elapsed}s"
    fi
    # Block183 delivery eligibility is independent of feature/harness failures.
    if [ "$update_results_fresh" = true ]; then
        local delivery_gate
        delivery_gate=$(/usr/bin/python3 - "$project_root/.gor-selftest-last.txt" <<'GOR_DELIVERY_GATE'
import re,sys
from pathlib import Path
lines=Path(sys.argv[1]).read_text().splitlines()
def passed(prefix):return any(l.startswith('PASS '+prefix) for l in lines)
checks={'t1':passed('t1-build-launch'),'l1':passed('l1 '),'l2':passed('l2 '),'l3':passed('l3-normal-1x '),
        'l4':all(passed('l4-'+n+' ') for n in ['l1','l2','l3-normal-1x'])}
print(('PASS' if all(checks.values()) else 'FAIL')+' delivery-gate183 '+','.join(k+'='+('PASS' if v else 'MISSING/FAIL') for k,v in checks.items())+'; other verdicts remain open')
GOR_DELIVERY_GATE
        ) || delivery_gate='FAIL delivery-gate183 unreadable verdicts'
        detail="$detail
$delivery_gate"
    fi
    # Two fixed read-only script pins accompany every fresh selftest result.
    if [ "$update_results_fresh" = true ]; then
        local script_pins
        script_pins=$(/usr/bin/python3 - "$project_root" <<'GOR_SCRIPT_PINS'
import hashlib,sys
from pathlib import Path
p=Path(sys.argv[1])
for name in ['photon.lua','photon-grain.lua']:
    item=p/'Resources/vendor/mpv/scripts'/name
    try:
        if not item.is_file():value='ABSENT'
        elif item.stat().st_size>2*1024*1024:value='UNREAD oversized'
        else:value='sha256:'+hashlib.sha256(item.read_bytes()).hexdigest()
    except OSError as error:value='UNREAD '+type(error).__name__
    print('READONLY vendor/mpv/scripts/'+name+' '+value)
GOR_SCRIPT_PINS
        ) || script_pins='READONLY script pins unavailable'
        detail="$detail
$script_pins"
    fi
    # Always capture live-caption startup/audio evidence, including failed/no-toggle states.
    # Read only, bounded, appended to this immutable update capture; never truncates app logs.
    if [ "${GOR_UPDATE_FEATURE_EVIDENCE:-0}" = 1 ]; then
    local caption_evidence
    caption_evidence=$(GOR_STEP_LIMIT=180 /usr/bin/python3 "$project_root/tools/gor_step.py" "live-caption evidence" /usr/bin/python3 "$project_root/Tests/LiveCaptionStartup/capture.py" "$project_root" 2>&1) || caption_evidence='live-caption evidence unavailable (capture helper failed)'
    detail="$detail
$caption_evidence"
    local subtitle_evidence
    subtitle_evidence=$(GOR_STEP_LIMIT=180 /usr/bin/python3 "$project_root/tools/gor_step.py" "subtitle evidence" /usr/bin/python3 "$project_root/Tests/LiveCaptionStartup/subtitle-capture.py" "$project_root" 2>&1) || subtitle_evidence='subtitle probe unavailable'; [ "$update_results_fresh" = true ] && [ -z "${GOR_SKIP_3D_CHECK:-}" ] && [ -f "$project_root/tools/update_3d_check.py" ] && subtitle_evidence="$subtitle_evidence"$'\n'"$(GOR_STEP_LIMIT=180 /usr/bin/python3 "$project_root/tools/gor_step.py" "start background 3D check" /usr/bin/python3 "$project_root/tools/update_3d_check.py" "$project_root" --background 2>&1 || :)"; [ -f "$project_root/tools/gor_state_dump.py" ] && subtitle_evidence="$subtitle_evidence"$'\n'"$(GOR_STEP_LIMIT=90 /usr/bin/python3 "$project_root/tools/gor_step.py" "gor state dump" /usr/bin/python3 "$project_root/tools/gor_state_dump.py" "$project_root" 2>&1 || echo 'gor state dump unavailable')"  # 3D work is detached; this capture records launch status, result arrives later in the log; the state dump rides every update
    detail="$detail
$subtitle_evidence"
    else
        detail="$detail"$'\n'"3D kabul: calistirilmadi; feature probes explicit only"
    fi
    if [ -f "$project_root/tools/owner_action_capture_grep.py" ]; then
        # The routing grep reads the two diagnostic logs, so it looks where they actually are: the fixed
        # /tmp names first, then the per-account paths the direct-log resolver falls back to. A log that
        # is absent, or that belongs to another account, is not a finding, so nothing is printed for it.
        # The old "NOT_RUN routing_grep_unavailable" line appeared on every run with no /tmp log, which is
        # noise in the owner capture and says nothing about the update.
        local routing_logs="" routing_candidate
        for routing_candidate in /tmp/gor_diag.log "${TMPDIR:-/tmp}/gor_diag.log" /tmp/gor_direct.log "${TMPDIR:-/tmp}/gor_direct.$(id -u).log" "$project_root/.gor-logs/gor_direct.log"; do
            if [ -r "$routing_candidate" ]; then routing_logs="$routing_logs $routing_candidate"; fi
        done
        if [ -n "$routing_logs" ]; then
            routing_out=$(/usr/bin/python3 "$project_root/tools/owner_action_capture_grep.py" $routing_logs 2>&1) || routing_out="NOT_RUN routing_grep_failed: $(printf '%s' "$routing_out" | tail -1)"
            detail="$detail"$'\n'"$routing_out"
        fi
    fi
    # Failure custody travels in the same empty result commit. Never require
    # a second owner paste for the local-only dependency/startup evidence.
    if [ "$rc" -ne 0 ] && [ "$update_results_fresh" = true ]; then
        local diagnostics
        diagnostics=$(/usr/bin/python3 - "$project_root/.gor-selftest-build.log" <<'GOR_FAILURE_DIAGNOSTICS'
import os,re,sys
from pathlib import Path
p=Path(sys.argv[1])
try:
    with p.open('rb') as f:
        f.seek(max(0,p.stat().st_size-32768));data=f.read(32768)
    text=data.decode('utf-8','replace')
    text=re.sub(r'\x1b\[[0-?]*[ -/]*[@-~]','',text)
    text=''.join(c for c in text if c in '\n\t' or ord(c)>=32)
    text=text.replace(os.path.expanduser('~'),'~')
    text='\n'.join(text.splitlines()[-128:])
    print('BEGIN bounded failure diagnostics (last 32KiB / 128 lines)')
    print(text)
    print('END bounded failure diagnostics')
except OSError as e:
    print('Failure diagnostics unavailable: '+type(e).__name__)
GOR_FAILURE_DIAGNOSTICS
        ) || diagnostics='Failure diagnostics capture failed'
        detail="$detail
$diagnostics"
    fi
    if [ -f "$project_root/.gor-vendor-audit-last.txt" ]; then
        detail="$detail
BEGIN complete vendor audit
$(cat "$project_root/.gor-vendor-audit-last.txt")
END complete vendor audit"
    fi
    # Read-only, bounded contract discovery. No sidecar policy changes or artifact staging.
    local sync_gate_diagnostics
    sync_gate_diagnostics=$(/usr/bin/python3 - "$sync_dir/sync.sh" <<'GOR_SYNC_GATE_DIAGNOSTICS'
import hashlib,json,re,sys
from pathlib import Path
try:
    p=Path(sys.argv[1])
    if p.is_symlink() or not p.is_file() or p.stat().st_size>256*1024:raise ValueError('helper not bounded regular file')
    data=p.read_bytes();text=data.decode('utf-8');lines=text.splitlines()
    print('SYNC_GATE sha256='+hashlib.sha256(data).hexdigest()+' bytes='+str(len(data)))
    # Only literal path/type gate rules, never auth/config/environment/helper commands.
    relevant=re.compile(r'allowlist|allowed_paths|allowed_ext|binary|\.png|archive/gor|Resources/|Sources/')
    forbidden=re.compile(r'credential|password|passwd|secret|token|authorization|cookie|auth|ASKPASS|helper|https?://|/Users/|/home/|\benv\b',re.I)
    secret=re.compile(r'github_pat_|gh[pousr]_[A-Za-z0-9]|AKIA[0-9A-Z]{16}|-----BEGIN|[A-Za-z0-9_+/=-]{48,}')
    selected=[]
    for n,line in enumerate(lines,1):
        if relevant.search(line) and not forbidden.search(line) and not secret.search(line) and len(line)<=240:
            selected.append((n,line))
    selected=selected[:24]
    payload='\n'.join('SYNC_GATE_RULE '+str(n)+' '+json.dumps(line,ensure_ascii=True) for n,line in selected)
    if secret.search(payload) or len(payload)>8192:raise ValueError('selected payload secret scan refused')
    print(payload if payload else 'SYNC_GATE_RULE unavailable: no safely selectable literal rules')
    print('SYNC_GATE contract remains unverified until reviewer inspects rules; no artifact staged')
except Exception as e:print('SYNC_GATE unavailable: '+type(e).__name__+'; no helper source disclosed')
GOR_SYNC_GATE_DIAGNOSTICS
    ) || sync_gate_diagnostics='SYNC_GATE unavailable: diagnostic failed'
    detail="$detail
$sync_gate_diagnostics"
    detail="$detail"$'\n'"ARCHITECTURE assessment=${architecture_status:-NOT_RUN} rc=${architecture_rc:-2}; qualification=${architecture_qualification:-INCOMPLETE}; compiler/lifecycle verdicts above are separate"
    if [ -f "$project_root/.gor-architecture-status.json" ]; then
        detail="$detail"$'\n'"ARCHITECTURE_STATUS $(cat "$project_root/.gor-architecture-status.json")"
    fi
    msg="gor-update $ts rc=$rc qualification=${architecture_qualification:-INCOMPLETE} architecture=${architecture_status:-NOT_RUN}
against: $update_against ($branch)
build.sh: sha256:$build_sha
$detail
update elapsed ($update_timer_scope, through result capture before push): ${elapsed}s"
    local capture_repo="${GOR_CAPTURE_QUARANTINE:-$sync_dir}"
    local queue="$capture_repo/.git/gor-capture-pending" capture_file
    if [ "${GOR_SIDECARLESS:-}" = 1 ]; then
        # Sidecarless: durable enqueue (fsync file+dir, no overwrite) in the gor project queue BEFORE any remote work,
        # then send+ACK-verify from an immutable snapshot (same helper semantics as the update drain). Never shell > file.
        local sc_mod="${GOR_SIDECARLESS_MODULE:-$project_root/tools/gor_sidecarless_update.py}"
        GOR_SC_RESULT_QUEUED=0   # never inherit a stale proof from the environment
        { printf '%s\n' "$msg"; /usr/bin/python3 "$project_root/tools/gor_step.py" --history; } | /usr/bin/python3 "$sc_mod" enqueue --project "$project_root" --stamp "$ts" >/dev/null \
            || { echo 'capture NOT durably queued' >&2; return 1; }
        GOR_SC_RESULT_QUEUED=1   # set only after fsync'd enqueue succeeded; finish retires the sidecar only with this proof
        /usr/bin/python3 "$sc_mod" drain --project "$project_root" || { echo 'capture retained locally for next update' >&2; return 1; }
    else
    mkdir -p "$queue"
    capture_file="$queue/$ts.txt"
    [ ! -e "$capture_file" ] || { echo 'capture timestamp collision; existing file preserved' >&2; return 1; }
    { printf '%s\n' "$msg"; /usr/bin/python3 "$project_root/tools/gor_step.py" --history; } > "$capture_file"
    /usr/bin/python3 "$project_root/tools/gor_step.py" "capture upload" /usr/bin/python3 "$project_root/gor-capture-channel.py" --repo "$capture_repo" send --file "$capture_file" || { echo 'capture retained locally for next update' >&2; return 1; }
    fi

}

# GOR_UPDATE_RESTORE_BEGIN
# Restore only the app swapped by this update. No source rollback or deletion.
gor_app_identity() {
    /usr/bin/python3 - "$1" <<'GOR_APP_ID'
import os,stat,sys
p=sys.argv[1]
s=os.lstat(p)
if not stat.S_ISDIR(s.st_mode):raise SystemExit(1)
print(str(s.st_dev)+':'+str(s.st_ino))
GOR_APP_ID
}

# G: "installed app unchanged" is only true when this run changed nothing in the project tree.
gor_tree_change_truth() {
    local j="$project_root/.gor-tree-changes" n=0
    if [ -f "$j" ] && [ ! -L "$j" ]; then n=$(awk -F'\t' '{s+=$2} END{print s+0}' "$j" 2>/dev/null); fi
    case "$n" in ''|*[!0-9]*) n=0 ;; esac
    if [ "$n" -eq 0 ]; then
        printf 'update red at %s: no completed own-run swap; installed app unchanged' "$update_stage"
    else
        printf 'update red at %s: no completed own-run swap; project tree changed: %s paths; rolled back: %s' \
            "$update_stage" "$n" "${1:-no}"
    fi
}

gor_update_restore_current_swap() {
    update_restore_detail=$(gor_tree_change_truth no)
    if [ "${update_swap_completed:-false}" != true ] && [ -z "${update_pending_old_identity:-}" ]; then return 0; fi
    local marker="$stage_dir/.swap-done" backup="$stage_dir/gor.app.last"
    local failed="$stage_dir/gor.app.failed-update-$update_swap_token" actual
    # Selftest releases the build lock. Reacquire it before checking or moving
    # anything; another build may have replaced either app while tests ran.
    if [ "$(cat "$build_lock/pid" 2>/dev/null)" != "$$" ]; then
        if ! mkdir "$build_lock" 2>/dev/null; then
            update_restore_detail="update red: restore refused; another build owns the lock; apps preserved"
            return 1
        fi
        printf '%s\n' "$$" > "$build_lock/pid" || return 1
    fi
    if [ "${update_swap_completed:-false}" != true ]; then
        local pending="$stage_dir/gor.app.last.tmp" live
        # TERM can also arrive after tmp was promoted to last but before the
        # completion flag. Select only the inode armed by this invocation.
        if [ ! -e "$pending" ] && [ ! -L "$pending" ] &&
           [ -n "${update_pending_old_identity:-}" ] &&
           [ "$(gor_app_identity "$backup" 2>/dev/null)" = "$update_pending_old_identity" ]; then pending="$backup"; fi
        update_restore_detail="update red: interrupted swap restore refused; app paths preserved"
        [ -n "${update_pending_old_identity:-}" ] &&
        [ "$(gor_app_identity "$pending" 2>/dev/null)" = "$update_pending_old_identity" ] || return 1
        # Advisory process inspection only. Never stop playback from this trap.
        live=$(gor_pids --recovery-strict) || return 1
        [ -z "$live" ] || { update_restore_detail="update red: interrupted restore deferred; app is running; paths preserved"; return 1; }
        if [ -e "$installed_app" ] || [ -L "$installed_app" ]; then
            [ -n "${update_pending_candidate_identity:-}" ] &&
            [ "$(gor_app_identity "$installed_app" 2>/dev/null)" = "$update_pending_candidate_identity" ] &&
            [ ! -e "$failed" ] && [ ! -L "$failed" ] || return 1
            # Only this exact own-run candidate may be parked, never overwritten.
            mv "$installed_app" "$failed" || return 1
        fi
        [ ! -e "$installed_app" ] && [ ! -L "$installed_app" ] &&
        [ "$(gor_app_identity "$pending" 2>/dev/null)" = "$update_pending_old_identity" ] || return 1
        mv "$pending" "$installed_app" || return 1
        update_pending_old_identity=""
        update_restore_detail="update red: restored exact previous app after interrupted swap; candidate preserved"
        return 0
    fi
    if [ -L "$marker" ] || [ ! -f "$marker" ] ||
       [ "$(cat "$marker")" != "$update_swap_token" ] ||
       [ -z "${update_backup_identity:-}" ] ||
       [ -z "${update_candidate_identity:-}" ] ||
       [ "$(gor_app_identity "$backup" 2>/dev/null)" != "$update_backup_identity" ] ||
       [ "$(gor_app_identity "$installed_app" 2>/dev/null)" != "$update_candidate_identity" ] ||
       [ -e "$failed" ] || [ -L "$failed" ]; then
        update_restore_detail="update red: restore refused; own-run app/backup/marker changed or park path occupied; apps preserved"
        return 1
    fi
    if ! stop_running_gor; then
        update_restore_detail="update red: restore refused; current app did not stop; apps preserved"
        return 1
    fi
    # Recheck after waiting for the process to stop, before the first rename.
    [ "$(cat "$marker")" = "$update_swap_token" ] &&
    [ "$(gor_app_identity "$backup" 2>/dev/null)" = "$update_backup_identity" ] &&
    [ "$(gor_app_identity "$installed_app" 2>/dev/null)" = "$update_candidate_identity" ] || return 1
    if ! mv "$installed_app" "$failed"; then
        update_restore_detail="update red: could not park failed candidate; apps preserved"
        return 1
    fi
    # Never allow mv to nest the old app inside a newly appeared destination.
    if [ -e "$installed_app" ] || [ -L "$installed_app" ] || ! mv "$backup" "$installed_app"; then
        update_restore_detail="update red: backup restore rename failed; previous app remains at $backup; candidate retained at $failed"
        return 1
    fi
    update_swap_completed=false
    update_restore_detail="update red: restored this run's previous app; failed candidate retained at $failed; source and swap marker preserved"
    return 0
}
# C: undo the source install of THIS run when the build that follows it fails. The plan is proved in
# full before anything is touched: every backup copy against the sha the install recorded, and every
# installed file this run added against the sha it wrote. Any doubt refuses and names the path; on
# doubt nothing is deleted or overwritten. One line reports the outcome.
install_rollback_detail=""
install_rollback_backup=""
gor_install_rollback_unswapped() {
    local pointer="$project_root/.gor-last-install" rb rel kind old new cur restored=0 removed=0
    local interrupted=false interrupted_pid="" interrupted_started=""
    # C2 (owner 2026-12-11): a run that stopped between files has no INSTALL-COMPLETE by construction, so
    # the stamp cannot be its proof. --interrupted reads the in-progress marker instead and names the same
    # backup directory; every backup copy and every added file is still proved against the journal below
    # before anything is touched, so a tampered backup refuses exactly as it does on the completed path.
    if [ "${1:-}" = --interrupted ]; then
        interrupted=true
        pointer="$project_root/.gor-install-in-progress"
    fi
    install_rollback_detail=""
    if [ ! -f "$pointer" ] || [ -L "$pointer" ]; then
        if [ "$interrupted" = true ]; then
            install_rollback_detail="no interrupted install found: nothing to restore"
        else
            install_rollback_detail="no source rollback needed: no completed install from this run"
        fi
        return 0
    fi
    if [ "$interrupted" = true ]; then
        interrupted_pid=$(sed -n 's/^pid=//p' "$pointer" | head -1)
        interrupted_started=$(sed -n 's/^started=//p' "$pointer" | head -1)
        # A marker whose run is still alive is not stale. A live build.sh holds the build lock and keeps
        # its marker until its own overlay finishes, so this is either a second run or a recycled pid:
        # refuse and touch nothing rather than reverting under a running install.
        if [ -n "$interrupted_pid" ] && [ "$interrupted_pid" != "$$" ] && kill -0 "$interrupted_pid" 2>/dev/null; then
            case "$(/bin/ps -p "$interrupted_pid" -o command= 2>/dev/null)" in
                *build.sh*)
                    install_rollback_detail="interrupted install: run $interrupted_pid (started ${interrupted_started:-unknown}) is still running; nothing restored, nothing installed"
                    return 1 ;;
            esac
        fi
    fi
    rb=$(head -1 "$pointer")
    case "$rb" in
        "$backups_dir"/*) ;;
        *) install_rollback_detail="source rollback refused: pointer names a path outside the backup root: $rb"; return 1 ;;
    esac
    if [ ! -f "$rb/sha256.txt" ] || { [ "$interrupted" = false ] && [ ! -f "$rb/INSTALL-COMPLETE" ]; }; then
        install_rollback_detail="source rollback refused: backup $rb is incomplete; the tree is left as it is"
        return 1
    fi
    while IFS=$'\t' read -r kind rel old new; do
        [ -n "${rel:-}" ] || continue
        case "$kind" in
            changed|deleted)
                if [ ! -f "$rb/$rel" ]; then
                    install_rollback_detail="source rollback refused: backup copy missing for $rel"
                    return 1
                fi
                cur=$(shasum -a 256 "$rb/$rel" | awk '{print $1}')
                if [ "$cur" != "$old" ]; then
                    install_rollback_detail="source rollback refused: backup copy of $rel changed since the install"
                    return 1
                fi ;;
            added)
                [ -f "$project_root/$rel" ] || continue
                cur=$(shasum -a 256 "$project_root/$rel" | awk '{print $1}')
                if [ "$cur" != "$new" ]; then
                    install_rollback_detail="source rollback refused: $rel changed after the install; not removing it"
                    return 1
                fi ;;
            *) install_rollback_detail="source rollback refused: unreadable journal row ($kind)"; return 1 ;;
        esac
    done < "$rb/sha256.txt"
    while IFS=$'\t' read -r kind rel old new; do
        [ -n "${rel:-}" ] || continue
        case "$kind" in
            changed|deleted)
                mkdir -p "$project_root/$(dirname "$rel")"
                cp -p "$rb/$rel" "$project_root/$rel.tmp" && mv "$project_root/$rel.tmp" "$project_root/$rel" || {
                    install_rollback_detail="source rollback incomplete: could not restore $rel from $rb"; return 1; }
                cur=$(shasum -a 256 "$project_root/$rel" | awk '{print $1}')
                if [ "$cur" != "$old" ]; then
                    install_rollback_detail="source rollback incomplete: restored $rel does not match the backup"
                    return 1
                fi
                restored=$((restored+1)) ;;
            added)
                if [ -f "$project_root/$rel" ]; then
                    rm -f "$project_root/$rel" || { install_rollback_detail="source rollback incomplete: could not remove $rel"; return 1; }
                    removed=$((removed+1))
                fi ;;
        esac
    done < "$rb/sha256.txt"
    if [ -f "$rb/.gor-installed-files.previous" ]; then
        cp -p "$rb/.gor-installed-files.previous" "$project_root/.gor-installed-files.txt.tmp" &&
            mv "$project_root/.gor-installed-files.txt.tmp" "$project_root/.gor-installed-files.txt" || {
            install_rollback_detail="source rollback incomplete: the delivered list was not restored"; return 1; }
    else
        rm -f "$project_root/.gor-installed-files.txt"
    fi
    rm -f "$rb/INSTALL-COMPLETE" "$pointer"
    install_rollback_backup="$rb"
    local run_note=""
    [ "$interrupted" = false ] || run_note="; run ${interrupted_pid:-unknown} started ${interrupted_started:-unknown} never stamped"
    install_rollback_detail="install rolled back: $((restored+removed)) paths restored from $rb (app not swapped)$run_note"
    return 0
}
# GOR_UPDATE_RESTORE_END

# 199ec cleanup: after a successful update, move the obsolete script backups and the four old root records into a backup outside
# gor (gor-bbu), exact paths only, under this build's lock. The new docs/ readers are installed by then. Any failure prints a line
# and the update result stays as it is; the printed command undoes a completed move.
gor_update_cleanup() {
    local cleanup_tool="$project_root/tools/gor_cleanup.py" plan_file out
    [ -f "$cleanup_tool" ] || return 0
    [ -f "$project_root/docs/ARCHITECTURE.md" ] && [ -f "$project_root/docs/HANDOFF.md" ] && [ -f "$project_root/docs/MEMORY.md" ] && [ -f "$project_root/docs/VENDOR.md" ] || { echo "cleanup: new docs/ records not installed; skipped" >&2; return 0; }
    gor_reacquire_build_lock || { echo "cleanup: another build owns the lock; skipped" >&2; return 0; }
    local list_flag=""; if gor_listonly_mode; then list_flag="--list-only"; fi
    plan_file=$(mktemp "$GOR_TMP_ROOT/cleanup-plan.XXXXXXXX") || { echo "cleanup: no temp file; skipped" >&2; return 0; }
    out="$plan_file.out"
    # Direct child of this shell (no command substitution): the helper checks that its parent PID owns the build lock.
    if /usr/bin/python3 "$cleanup_tool" plan --root "$project_root" > "$plan_file" 2>/dev/null \
        && /usr/bin/python3 "$cleanup_tool" apply --root "$project_root" --plan "$plan_file" --backup-parent "$HOME/Downloads/gor-bbu" --docs-readers-ready --build-owner-pid "$$" $list_flag > "$out" 2>&1; then
        echo "cleanup: done. $(tr '\n' ' ' < "$out")"
        if [ -n "$list_flag" ]; then
            echo "cleanup: LIST ONLY (first update after the lock fix): nothing was moved or deleted; the next update acts"
            : > "$gor_listonly_marker" 2>/dev/null || true
        fi
    else
        echo "cleanup: skipped or failed ($(tr '\n' ' ' < "$out" 2>/dev/null | cut -c1-300)); update result unchanged" >&2
    fi
    rm -f "$plan_file" "$out"
    return 0
}

gor_update_exit_trap() {
    local rc="$1"
    trap - EXIT
    # Bare-call failures retain errexit and arrive here with their real status.
    # A selftest abort includes only lines written after this run's truncation.
    if [ "$rc" -ne 0 ] && [ "$update_stage" != result ]; then
        gor_update_restore_current_swap || true
        local app_detail="$update_restore_detail"
        gor_install_rollback_unswapped || true
        case "${install_rollback_detail:-}" in
            "install rolled back:"*) echo "$(gor_tree_change_truth "yes (${install_rollback_backup:-})")" ;;
            *) echo "$(gor_tree_change_truth no)" ;;
        esac
        case "$app_detail" in "update red at "*) ;; *) echo "$app_detail" ;; esac
        [ -z "${install_rollback_detail:-}" ] || echo "$install_rollback_detail"
    fi
    if [ "$rc" -ne 0 ] && [ "$update_result_attempted" != true ]; then
        gor_update_result_commit "$rc" || true
    fi
    # The retirement belongs to whoever knows the result capture was queued, so the success path above calls
    # gor_sc_finish 1 itself and claims it here with _gor_sc_owned. This trap used to call gor_sc_finish 0 on
    # every exit, rc=0 included: it ran first, took the state file, and a good install was recorded as a failed
    # one (owner run 2026-12-15 22:59: UPDATE installed=d75d3c4 opened=yes, retirement SKIPPED "install did not
    # succeed"). install_ok=0 is the honest value only for a red exit and for the kept-current-build exit.
    # A red exit AFTER the app was swapped installed fine; it is reported with its own reason, so the record no
    # longer says "install did not succeed" beside a published install receipt (owner run 2026-12-19 01:50).
    if [ "$rc" -ne 0 ] || [ "${_gor_sc_owned:-0}" != 1 ]; then
        if [ "$rc" -ne 0 ] && [ "${update_swap_completed:-false}" = true ]; then
            gor_sc_finish 0 "the install succeeded (the app was swapped); the run stopped afterwards at stage '${update_stage:-unknown}' with exit $rc, so the sidecar is kept" || true
        else
            gor_sc_finish 0 || true
        fi
    fi
    if [ "$rc" -eq 0 ]; then rm -f "$project_root/.gor-last-install" "$project_root/.gor-tree-changes" 2>/dev/null || true; gor_update_cleanup || true; fi
    if [ "$rc" -ne 0 ]; then gor_update_summary; echo "update total ($update_timer_scope, including result push): $(( $(date +%s) - update_t0 ))s"; fi
    if declare -F cleanup_build_run >/dev/null; then
        cleanup_build_run || true
    else
        gor_release_build_lock || true
        gor_cleanup_snapshot || true
    fi
    exit "$rc"
}

# 63c8f6282 follow-up: the retire rule inside gor_install_tree only runs when
# the RUNNING build.sh already carries it, so the update that delivered the
# rule could never apply it (the old build.sh installs the overlay, then
# re-execs the new build.sh only for --update-build, which compiled the stale
# duplicate - owner capture 261115-134541, rc=1). Close the bootstrap gap:
# retire relocated sources again before the build phase compiles Sources.
# Same fail-closed contract as the install-tree rule: exact sha match of the
# pre-relocation byte stream or stop untouched; the file is parked in a
# timestamped backup, never deleted outright. Old tree shape (no Viewport
# directory) means there is nothing to retire.
gor_retire_relocated_sources() {
    local rel="Sources/gor/GorFit.swift" expected=53752e4797fc2d252e0e813665b775d385c7aa960aa50209214b37f197ca3e65 actual park
    [ -e "$project_root/$rel" ] || return 0
    [ -f "$project_root/Sources/gor/Picture/Viewport.swift" ] || return 0
    grep -q '^enum GorVideoFit {' "$project_root/Sources/gor/Picture/Viewport.swift" 2>/dev/null || return 0
    grep -q '^struct GorCropFilter' "$project_root/Sources/gor/Picture/Viewport.swift" 2>/dev/null || return 0
    [ -f "$project_root/$rel" ] && [ ! -L "$project_root/$rel" ] || { echo "viewport relocation: unexpected local file $rel" >&2; exit 1; }
    actual=$(shasum -a 256 "$project_root/$rel") || exit 1
    actual=${actual%% *}
    [ "$actual" = "$expected" ] || { echo "viewport relocation: local edits in $rel; nothing changed" >&2; exit 1; }
    park="$backups_dir/$(date +%y%m%d-%H%M%S)-viewport-retire"
    [ -e "$park" ] && { echo "viewport relocation: backup dir exists: $park - stopping, nothing moved" >&2; exit 1; }
    mkdir -p "$park/$(dirname "$rel")" || exit 1
    mv "$project_root/$rel" "$park/$rel" || { echo "viewport relocation: could not park $rel" >&2; exit 1; }
    echo "viewport relocation: retired stale $rel to $park (sha-verified pre-move copy)"
}

# Bootstrap gap for retire.tsv (owner run 2026-12-11 02:42, tree 81bf8c71 = ae42b84601): the
# retire walk lives inside gor_install_tree, which runs from the build.sh that is ALREADY
# installed. The update that first delivers the rule therefore installs it and never executes it:
# the old installer writes the overlay, then re-execs the new build.sh only for --update-build,
# and that continuation installs no tree. Same gap, same shape as the 63c8f6282 follow-up above,
# so the new build.sh applies retire.tsv itself here, after the overlay is in place and before
# anything compiles Sources. Nothing is deleted: each path is parked in a timestamped backup
# folder. A path the installed delivery still carries, a symlink, a directory, or an absent path
# is left alone and reported in the state file with the reason.
gor_retire_named_on_disk() {
    local project="$1" delivery_commit="${2:-unknown}"
    local retire="$1/architecture/retire.tsv" delivery="$1/architecture/delivery.tsv"
    local rel reason commit park parked=() dir dir_files df
    local r_removed=0 r_carried=0 r_absent=0 r_skipped=0
    if [ ! -f "$retire" ] || [ -L "$retire" ]; then
        gor_retire_summary_line post-install 0 0 0 0 "no retire.tsv in the installed delivery"
        return 0
    fi
    if [ ! -f "$delivery" ]; then
        echo "retire.tsv: no installed delivery record beside it; nothing retired" >&2
        gor_retire_summary_line post-install 0 0 0 0 "no delivery record beside retire.tsv"
        return 1
    fi
    park="$backups_dir/$(date +%y%m%d-%H%M%S)-retire-tsv"
    gor_install_state_begin post-install "$delivery_commit"
    while IFS=$'\t' read -r rel reason commit || [ -n "$rel" ]; do
        [ -n "$rel" ] || continue
        [ "$rel" = path ] && continue
        case "$rel" in '#'*) continue ;; esac
        case "$rel" in /*|*..*|*'*'*|*'?'*) continue ;; esac
        if [ -z "$reason" ] || [ -z "$commit" ]; then
            r_skipped=$((r_skipped + 1)); gor_install_state_path skipped "$rel" "retire.tsv row carries no reason and commit"; continue
        fi
        if awk -F'\t' -v p="$rel" '$1==p {found=1} END{exit found?0:1}' "$delivery"; then
            r_carried=$((r_carried + 1)); gor_install_state_path carried "$rel" "the installed delivery still carries it"; continue
        fi
        if [ -L "$project/$rel" ]; then
            r_skipped=$((r_skipped + 1)); gor_install_state_path skipped "$rel" "a symlink is never retired"; continue
        fi
        case "$rel" in
            */)
                # The same directory row the install-tree walk accepts, here on the post-install
                # walk - the one the owner's 2026-12-12 log shows. Without this branch the four
                # Tests/ rows came out "skipped: a directory is never retired" and removed stayed 0.
                # The row expands to the files actually on disk, refuses when the installed delivery
                # still carries anything under it, and parks every file so --rollback restores each.
                dir="${rel%/}"
                case "$dir" in /*|*..*|*'*'*|*'?'*) continue ;; esac
                if [ -L "$project/$dir" ]; then
                    r_skipped=$((r_skipped + 1)); gor_install_state_path skipped "$rel" "a symlink is never retired"; continue
                fi
                if [ ! -d "$project/$dir" ]; then
                    r_absent=$((r_absent + 1)); gor_install_state_path absent "$rel" "not present under the project root"; continue
                fi
                if awk -F'\t' -v p="$dir/" 'index($1,p)==1 {found=1} END{exit found?0:1}' "$delivery"; then
                    r_carried=$((r_carried + 1)); gor_install_state_path carried "$rel" "the installed delivery still carries a file under it"; continue
                fi
                dir_files=0
                while IFS= read -r df; do
                    [ -n "$df" ] || continue
                    case "$df" in */__pycache__/*) continue ;; esac
                    [ -f "$project/$df" ] && [ ! -L "$project/$df" ] || continue
                    mkdir -p "$park/$(dirname "$df")" || return 1
                    if ! mv "$project/$df" "$park/$df"; then
                        echo "retire.tsv: could not park $df" >&2
                        gor_retire_summary_line post-install "$r_removed" "$r_carried" "$r_absent" "$r_skipped" "stopped: could not park $df"
                        return 1
                    fi
                    parked+=("$df")
                    dir_files=$((dir_files + 1))
                    r_removed=$((r_removed + 1))
                    gor_install_state_path removed "$df" "$reason ($commit); parked in $park"
                    echo "      retired by the retire.tsv rule (after the overlay, before the build): $df ($reason); parked in $park"
                done < <( cd "$project" && find "$dir" -type f 2>/dev/null | LC_ALL=C sort )
                [ "$dir_files" -gt 0 ] || { r_absent=$((r_absent + 1)); gor_install_state_path absent "$rel" "no file under it on this tree"; }
                continue
                ;;
        esac
        if [ -d "$project/$rel" ]; then
            r_skipped=$((r_skipped + 1)); gor_install_state_path skipped "$rel" "a directory is never retired; its files are named one by one"; continue
        fi
        if [ ! -f "$project/$rel" ]; then
            r_absent=$((r_absent + 1)); gor_install_state_path absent "$rel" "not present under the project root"; continue
        fi
        mkdir -p "$park/$(dirname "$rel")" || return 1
        if ! mv "$project/$rel" "$park/$rel"; then
            echo "retire.tsv: could not park $rel" >&2
            gor_retire_summary_line post-install "$r_removed" "$r_carried" "$r_absent" "$r_skipped" "stopped: could not park $rel"
            return 1
        fi
        parked+=("$rel")
        r_removed=$((r_removed + 1))
        gor_install_state_path removed "$rel" "$reason ($commit); parked in $park"
        echo "      retired by the retire.tsv rule (after the overlay, before the build): $rel ($reason); parked in $park"
    done < "$retire"
    gor_install_state_end
    if [ ${#parked[@]} -gt 0 ]; then
        while IFS=$'\t' read -r verb dir why; do
            [ "$verb" = dir ] || continue
            echo "      retired by the retire.tsv rule (after the overlay): $dir/ ($why)"
        done < <(gor_retire_empty_dirs "$project" ${parked[@]+"${parked[@]}"})
    fi
    gor_retire_summary_line post-install "$r_removed" "$r_carried" "$r_absent" "$r_skipped"
    return 0
}

# ── paths: the app name, derived once ────────────────────────────────────────
# --compile-only is dispatched above every install step, so the app name must exist before
# the compile-only block runs; the install path below reads this same variable. One
# derivation, two readers.
app_name="gor"

# ── owner block dia-20261211-1415 item B: --compile-only ─────────────────────
# Compiles the app and EVERY test target (Tests/ included, which is the B1 gap), runs the suite,
# opens the built app from the work folder once, and prints exactly one result line. It installs
# nothing, retires nothing, rolls nothing back, needs no sudo and writes only inside the work folder
# (.build); every detail goes to .build/gor-compile-only.log, never to stdout.
gor_compile_only() {
    local work="$project_root/.build" log build_rc=0 test_rc=0 launch=not-run app pid alive=no i=0 n=0 launch_rc=0 secs=0
    local test_bound="${GOR_COMPILE_ONLY_TEST_LIMIT:-2400}" stopped_fields= suites= still= last_case=
    local test_skip="${GOR_COMPILE_ONLY_SKIP_SUITES:-}" skip_args=
    # 2400 s, not 900: at 900 seven suites (ExportAsSeenChecks, ExportJobRunnerChecks,
    # ExportRunConstructionChecks, ExportTransferRuleTests, OwnedPlayerSocketChecks,
    # PhotonDistanceModelNativeTests, PhotonFontResourceTests) were still running when the bound hit, and a
    # report read them as failed. The bound is a default and a bound, not a verdict: at 900 it measured the
    # clock, not the suite. Callers that want another number set GOR_COMPILE_ONLY_TEST_LIMIT.
    case "$test_bound" in ''|*[!0-9]*) test_bound=2400 ;; esac
    log="$work/gor-compile-only.log"
    app="$work/debug/$app_name"
    mkdir -p "$work" 2>/dev/null || { echo 'compile-only: FAIL build=no-work-folder tests=not-run launch=not-run'; return 1; }
    { echo "compile-only $(date -u +%Y-%m-%dT%H:%M:%SZ)"; echo "project root: $project_root"; } > "$log" 2>/dev/null || {
        echo 'compile-only: FAIL build=no-work-log tests=not-run launch=not-run'; return 1; }
    # The product name is derived once, above this block; an empty value here means that
    # assignment was moved or removed, and SwiftPM would be handed a product named ''.
    if [ -z "$app_name" ]; then
        echo 'compile-only: FAIL build=no-app-name tests=not-run launch=not-run' >> "$log" 2>&1
        echo 'compile-only: FAIL build=no-app-name tests=not-run launch=not-run'
        return 1
    fi
    # SwiftPM refuses `--product` together with `--build-tests` ("mutually exclusive"), so the two halves run
    # as two sequential invocations against the same scratch path, with the same log and the same compiler
    # flags: the app product first, then every test target. Either one failing is this mode failing, and both
    # feed the single result line below. Neither half is optional: the contract is app + all test targets + tests.
    /usr/bin/python3 "$project_root/tools/build-with-gorav-provider.py" --package-path "$project_root" \
        --scratch-path "$work" -c debug --product "$app_name" \
        -Xswiftc -continue-building-after-errors >> "$log" 2>&1 || build_rc=$?
    if [ "$build_rc" -eq 0 ]; then
        /usr/bin/python3 "$project_root/tools/build-with-gorav-provider.py" --package-path "$project_root" \
            --scratch-path "$work" -c debug --build-tests \
            -Xswiftc -continue-building-after-errors >> "$log" 2>&1 || build_rc=$?
    fi
    if [ "$build_rc" -ne 0 ]; then
        echo 'compile-only: FAIL build=red tests=not-run launch=not-run log='"$log"
        return 1
    fi
    # A receipt is compile evidence, not test evidence. With GOR_COMPILE_ONLY_SKIP_SUITE=1 the app and
    # every test target are still built (that is the gap this mode exists to close), the suite is not
    # run, and the flow goes straight to the bundle selftest. The suite has its own workflow
    # (.github/workflows/gor-full-tests.yml), which runs only when the runner is idle and never blocks
    # a receipt. Only a caller that asks for this gets it; every other caller still runs the suite.
    if [ "${GOR_COMPILE_ONLY_SKIP_SUITE:-}" = "1" ]; then
        echo "compile-only: suite built, not run (GOR_COMPILE_ONLY_SKIP_SUITE=1)" >> "$log" 2>&1
    else
    # The suite is bounded, not killed silently: the whole suite still runs with the same flags, the tree's
    # own watchdog (gor_step.py, which SIGTERMs the process group and then SIGKILLs it) stops it at the
    # bound, and the bound is a third outcome of its own. Nothing here changes what the compiler builds.
    # GOR_STEP_TTY points the watchdog's own lines at the log: a runner has no tty, so they would be lost.
    # Exclusions are the caller's to state and this script's to apply. A case that cannot pass
    # unstaged would otherwise keep the suite red forever, and a step that waits for green would
    # then never run at all: the gate and the precondition would be the same condition. The name
    # here is the same class the dedicated staged step filters in, so no case is lost or counted
    # twice. A toolchain without --skip is a loud failure, never a suite that quietly runs them.
    if [ -n "$test_skip" ]; then
        if ! swift test --help 2>&1 | grep -q -- '--skip'; then
            echo 'compile-only: FAIL build=green tests=not-run launch=not-run (this swift test has no --skip; cannot exclude '"$test_skip"')' >> "$log" 2>&1
            echo 'compile-only: FAIL build=green tests=not-run launch=not-run (this swift test has no --skip; cannot exclude '"$test_skip"')'
            return 1
        fi
        skip_args="--skip $test_skip"
        echo "compile-only: suite excludes: $test_skip" >> "$log" 2>&1
    fi
    GOR_STEP_TTY="$log" GOR_STEP_LIMIT="$test_bound" /usr/bin/python3 "$project_root/tools/gor_step.py" "compile-only tests" \
        swift test --package-path "$project_root" --scratch-path "$work" --skip-build $skip_args >> "$log" 2>&1 || test_rc=$?
    if [ "$test_rc" -eq 124 ]; then
        # Which suites ran, and which one was still running when the bound hit: read from the suite's own
        # XCTest lines, so the line names the case a person has to look at.
        stopped_fields=$(/usr/bin/python3 - "$log" <<'PY_TEST_STOPPED'
import re, sys
from pathlib import Path
try:
    text = Path(sys.argv[1]).read_text(errors='replace')
except OSError:
    text = ''
started, done, case = [], set(), ''
for line in text.splitlines():
    m = re.match(r"Test Suite '([^']*)' started at", line)
    if m and m.group(1) != 'All tests' and not m.group(1).endswith('.xctest'):
        started.append(m.group(1))
    m = re.match(r"Test Suite '([^']*)' (?:passed|failed) at", line)
    if m:
        done.add(m.group(1))
    m = re.match(r"Test Case '-\[([^\]]*)\]'", line)
    if m:
        case = m.group(1)
open_suites = [name for name in started if name not in done]
print('%d|%s|%s' % (len(set(started)), open_suites[-1] if open_suites else 'none', case or 'none'))
PY_TEST_STOPPED
        ) || stopped_fields='0|none|none'
        suites=${stopped_fields%%|*}
        stopped_fields=${stopped_fields#*|}
        still=${stopped_fields%%|*}
        last_case=${stopped_fields#*|}
        # Two lines, and the second one is the point: a suite that was still running when the bound hit has
        # not run to a verdict, so it is TIMEOUT and never "failed". Whoever reads the receipt has to be able
        # to tell a bound from a defect without opening the log.
        echo "compile-only: TIMEOUT ${still} (still running when the ${test_bound}s bound hit; no verdict either way - raise GOR_COMPILE_ONLY_TEST_LIMIT to finish it)"
        echo "compile-only: BOUNDED build=green tests=not-finished launch=not-run (suite stopped at the ${test_bound}s bound, not failed: ${suites} suites started, still running at the bound: ${still}, last case: ${last_case}) log=$log"
        echo "compile-only: next: python3 tools/suite-verdicts.py --limit 2400 ${still}  (one verdict and one duration per suite, with TIMEOUT kept apart from FAIL)"
        return 3
    fi
    if [ "$test_rc" -ne 0 ]; then
        echo 'compile-only: FAIL build=green tests=red launch=not-run log='"$log"
        return 1
    fi
    fi
    if [ ! -x "$app" ]; then
        echo 'compile-only: FAIL build=green tests=green launch=missing log='"$log"
        return 1
    fi
    # The selftest surface is the bundle (identity, Info.plist, bundle resources), not a bare executable.
    # The bundle is assembled here inside the work folder: nothing is installed, nothing is swapped, the
    # installed app is not touched. vendor/ and fonts/ stay outside the app as they do in the real stage,
    # linked the same way the selftest baseline links them.
    local bundle="$work/gor-compile-only/$app_name.app" bundled=no
    rm -rf "$work/gor-compile-only"
    if mkdir -p "$bundle/Contents/MacOS" "$bundle/Contents/Resources" 2>/dev/null &&
       cp -p "$app" "$bundle/Contents/MacOS/$app_name" 2>/dev/null; then
        if command -v rsync >/dev/null 2>&1; then
            rsync -a --exclude vendor --exclude fonts "$project_root/Resources/" "$bundle/Contents/Resources/" >> "$log" 2>&1 || true
        else
            # Never a blind ditto here: Resources/vendor is the multi-gigabyte payload and it stays outside
            # the app, as it does in the real stage. Without rsync the bundle carries identity, plist and the
            # binary, and the log says the resource copy was skipped.
            echo "compile-only: rsync absent; bundle Resources not copied (vendor/fonts stay outside the app)" >> "$log"
        fi
        [ -d "$project_root/Resources/vendor" ] && ln -sfn "$project_root/Resources/vendor" "$bundle/Contents/Resources/vendor"
        [ -d "$project_root/Resources/fonts" ] && ln -sfn "$project_root/Resources/fonts" "$bundle/Contents/Resources/fonts"
        cat > "$bundle/Contents/Info.plist" <<PLISTEOF
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
    <key>CFBundleExecutable</key><string>$app_name</string>
    <key>CFBundleIdentifier</key><string>$bundle_id</string>
    <key>CFBundleName</key><string>$app_name</string>
    <key>CFBundlePackageType</key><string>APPL</string>
    <key>CFBundleShortVersionString</key><string>1.4</string>
    <key>LSUIElement</key><true/>
</dict>
</plist>
PLISTEOF
        # Ad-hoc only: the install path's MacDev identity is never used here.
        codesign --force --sign - "$bundle" >> "$log" 2>&1 || echo "compile-only: ad-hoc signing skipped (bundle stays unsigned)" >> "$log"
        bundled=yes
        echo "launch: bundle $bundle (ad-hoc signed or unsigned, assembled in the work folder)" >> "$log"
    else
        echo "launch: binary $app (no bundle could be assembled in the work folder)" >> "$log"
    fi
    # The app is opened once and watched for a fixed window, then torn down with deadlines. Nothing
    # in this block waits without a bound. A GUI app that ignores SIGTERM made the old
    # `wait "$pid"` block forever, so this step never finished and no receipt was ever tagged:
    # run 48862834362 sat in this step from 19:55Z with its log ending at the GORPermission lines.
    if [ "$bundled" = yes ]; then
        "$bundle/Contents/MacOS/$app_name" </dev/null >> "$log" 2>&1 &
    else
        "$app" </dev/null >> "$log" 2>&1 &
    fi
    pid=$!
    # One bounded window: 40 ticks of 0.25 s. It ends the moment the process is gone (early exit)
    # and otherwise runs its full length, so a start-then-crash inside the window is still seen.
    while [ "$i" -lt 40 ]; do
        i=$((i + 1))
        kill -0 "$pid" 2>/dev/null || { alive=no; break; }
        alive=yes
        sleep 0.25
    done
    # Still "alive" from the last tick but gone now: it exited inside the window, so it is an early
    # exit and its status is worth keeping, not a launch.
    [ "$alive" = yes ] && ! kill -0 "$pid" 2>/dev/null && alive=no
    if [ "$alive" = yes ]; then
        secs=$(printf '%d.%02d' $((i * 25 / 100)) $((i * 25 % 100)))
        # Bounded teardown: SIGTERM, up to 5 s, then SIGKILL, up to 5 s, then stop waiting for it.
        # The child's status is not this mode's verdict, so it must not decide it: `wait` is called
        # only once the process is gone, and a killed child's 143 is swallowed instead of aborting
        # the mode under set -e before the one result line.
        kill -TERM "$pid" 2>/dev/null || true
        n=0
        while [ "$n" -lt 20 ] && kill -0 "$pid" 2>/dev/null; do n=$((n + 1)); sleep 0.25; done
        if kill -0 "$pid" 2>/dev/null; then
            kill -KILL "$pid" 2>/dev/null || true
            n=0
            while [ "$n" -lt 20 ] && kill -0 "$pid" 2>/dev/null; do n=$((n + 1)); sleep 0.25; done
        fi
        if kill -0 "$pid" 2>/dev/null; then
            echo "launch: alive after ${secs}s, still alive 10 s after SIGKILL (pid $pid, not waited on)" >> "$log"
        else
            echo "launch: alive after ${secs}s, terminated" >> "$log"
            wait "$pid" 2>/dev/null || true
        fi
        launch=opened
    else
        # It exited on its own inside the window: its status is the one line worth keeping.
        wait "$pid" 2>/dev/null || launch_rc=$?
        echo "launch: exited rc=$launch_rc" >> "$log"
        echo 'compile-only: FAIL build=green tests=green launch=exited-early log='"$log"
        return 1
    fi
    if [ "${GOR_COMPILE_ONLY_SKIP_SUITE:-}" = "1" ]; then
        echo "compile-only: PASS build=green tests=built-not-run launch=$launch"
    else
        echo "compile-only: PASS build=green tests=green launch=$launch"
    fi
    return 0
}

# block 176c dispatch: --update syncs + installs + re-execs; --update-build is
# the continuation inside the freshly installed build.sh (build lock inherited
# across the exec: same PID). Runs before the normal build flow.
case "${1:-}" in
    # Owner 2026-12-15 02:59: the args ride with the call. Inside a function "$@" is the function's own list, so the
    # option loop's `shift` (gor_update_run:1194) hit an empty list, returned 1, and `set -e` ended the run before
    # the first step: the owner's log said only "stopped before installing — before the first step (exit 1)".
    --update) gor_update_run "$@" ;;    # re-execs or exits; never falls through
    --update-build)
        [ -z "${GOR_SELFTEST:-}" ] || { echo "--update inside the selftest is not allowed" >&2; exit 1; }
        # Owner 2026-12-14 23:53: a build that fails after the swap comes back to the previous tree and app by
        # itself, so no update can leave a half-updated install. One line either way.
        trap 'rc=$?; if [ "$rc" -ne 0 ] && [ "${update_swap_completed:-false}" = true ]; then
                 update_stage=rollback
                 if gor_update_restore_current_swap; then
                     echo "update: rolled back — the build after the swap failed (exit $rc); the previous tree and app are back"
                 else
                     echo "update: rolled back — automatic restore could not finish (${update_restore_detail:-unknown}); run: bash build.sh --rollback"
                 fi
              fi; gor_release_build_lock; gor_cleanup_snapshot; exit "$rc"' EXIT; /usr/bin/python3 "$project_root/tools/update_playing_guard.py" "$project_root" "$(id -u)" || exit $?; ( /usr/bin/python3 "$project_root/tools/gor_step.py" --beat $$ "$project_root" </dev/null >/dev/null 2>&1 & )
        update_mode=true
        # Ticker hygiene: drop the previous run's selftest build log now so the live ticker never shows stale lines as this update's progress (the selftest truncates it again at its own start; the results file is kept for the HISTORICAL carry-over).
        : > "$project_root/.gor-selftest-build.log" 2>/dev/null || true
        # Delivery receipt gate: an older runner installs and re-execs without recording the delivery. The
        # continuation records it, verified against the fetched tip. A failure is reported and the update still
        # continues (check only, like the other update checks); the flag below then stays unset, so no
        # continuation token is issued for bytes this gate could not verify.
        GOR_SC_CONT_OK=
        if /usr/bin/python3 "$project_root/tools/gor_provenance.py" ensure-delivery "$(gor_sidecar)" "$project_root" "$(gor_sidecar_branch)"; then
            GOR_SC_CONT_OK=1   # the delivery receipt was recorded or verified against the fetched tip
        else
            echo 'update provenance: delivery receipt missing or unverifiable (check only; continuing; undo with: bash build.sh --rollback)' >&2
            _gor_update_finding delivery_receipt 'the delivery receipt is missing or could not be verified against the fetched tip'
        fi
        gor_update_mark "continuation: preflight, backup, inventory, build, DMG"
        update_t0=${GOR_UPDATE_T0:-$(date +%s)}
        if [ -z "${GOR_UPDATE_T0:-}" ]; then
            # Upgrade from an older runner: all snapshot/re-execs keep this
            # PID. ps etime recovers invocation age without a second run.
            local_age=$(/bin/ps -p $$ -o etime=) || local_age=""
            elapsed_age=$(/usr/bin/python3 - "$local_age" <<'GOR_INVOCATION_AGE'
import re,sys
s=sys.argv[1].strip()
m=re.fullmatch(r'(?:(\d+)-)?(?:(\d+):)?(\d+):(\d+)',s)
if not m:raise SystemExit(1)
d,h,mi,se=[int(v or 0) for v in m.groups()]
print(d*86400+h*3600+mi*60+se)
GOR_INVOCATION_AGE
            ) || elapsed_age=""
            if [ -n "$elapsed_age" ]; then
                update_t0=$(( $(date +%s) - elapsed_age ))
                update_timer_scope="full invocation, ps elapsed seconds"
            else
                update_timer_scope="installed continuation only; preinstall unmeasured"
            fi
        fi
        arch_rc=0
        ( gor_install_architecture_assets "$(gor_sidecar)/archive/gor" ) || arch_rc=$?
        if [ "$arch_rc" = 2 ]; then
            # The bootstrap's staged gate refused its own bytes: stop the run here, before the
            # fixtures step, the retirement steps and the build, with nothing written.
            echo 'update integrity: architecture bootstrap refused its staged gate; install stopped, nothing changed' >&2
            gor_release_build_lock
            gor_cleanup_snapshot
            exit 1
        elif [ "$arch_rc" != 0 ]; then
            echo 'update integrity: architecture release incomplete (check only; continuing)' >&2
            _gor_update_finding architecture_release 'the architecture release install failed, so the installed architecture assets are stale'
        fi
        # Bootstrap old -> new installer: only missing/changed fixtures cause a backed-up add/change.
        fixture_rb="$project_root/.gor-backups/$(date +%y%m%d-%H%M%S)-fixtures-update-$$"
        gor_install_selftest_fixtures "$(gor_sidecar)/archive/gor" "$fixture_rb"
        # Bootstrap gap close: an installer older than 63c8f6282 delivered the
        # Viewport relocation without retiring the stale source; park it now,
        # before the build compiles Sources (fail-closed, sha-verified).
        gor_retire_relocated_sources
        # 190a R1: only the installed update continuation registers, once per update.
        # The helper is idempotent; scope/network failures never block gor's update.
        ( set +x; /usr/bin/python3 "$project_root/Tests/Runner/runner.py" install ) || :
        update_against=$(git -C "$(gor_sidecar)" rev-parse HEAD)
        # Retire the paths this delivery dropped, on the very run that delivers the rule: the
        # installer that wrote this overlay was the previous build.sh, which cannot carry it.
        if ! gor_retire_named_on_disk "$project_root" "$update_against"; then
            echo 'update: retire.tsv could not be applied; nothing else was changed' >&2
            gor_release_build_lock || true
            gor_cleanup_snapshot || true
            exit 1
        fi
        trap 'gor_update_exit_trap "$?"' EXIT
        open_app=false   # this invocation installs and re-execs; the continuation builds and opens (gor_update_finish)
        shift ;;
esac

# Exactly one writer owns gor_build.log. Both printed output and unfiltered
# compiler records enter its FIFO; nobody else opens the destination file.
separate_log_dir=""
separate_log_pid=""
exec 4>&1
if [ "$separate_build_log" = true ]; then
    separate_log_dir=$(mktemp -d "$GOR_TMP_ROOT/build-capture.XXXXXX")
    mkfifo "$separate_log_dir/input"
    tee "${TMPDIR:-/tmp}/gor_build.log" < "$separate_log_dir/input" >/dev/null &
    separate_log_pid=$!
    exec 5>"$separate_log_dir/input"
    exec > >(tee /dev/fd/5 >&4) 2>&1
else
    [ "$compile_only" = true ] || rm -f "${TMPDIR:-/tmp}/gor_build.log"
fi

# 174 item 2: while/shift parser; --fast-dev/--distribution removed, --rollback added.
# 176 item 3 adds --verified/--unverified/--rollback verified; 176c adds
# --no-build (source-only runs) and --selftest.
rollback_ts=""
skip_build=false
publish_artifact=false  # --publish-artifact: after a successful install, publish these bytes to the store
while [ "$#" -gt 0 ]; do
    case "$1" in
        --no-log-timestamp) log_timestamp=false ;;
        --no-log-cpu-info) log_cpu_info=false ;;
        --log-timestamp) log_timestamp=true ;;
        --log-cpu-info) log_cpu_info=true ;;
        --no-launch) open_app=false ;;
        --compile-only) compile_only=true ;;
        --product-artifact) product_artifact=true ;;   # CI: build and sign the bundle, then stop before install/launch
        --publish-artifact) publish_artifact=true ;;   # local producer: publish the installed bytes under this tree's commit
        --clean)     clean_build=true ;;
        --dmg)       create_dmg=true ;;
        --no-sign)   signing_enabled=false ;;
        --warnings)  show_warnings=true ;;
        --whisper)   build_whisper=true ;;
        --rollback)
            shift
            if [ "$#" -gt 0 ] && [ "${1#--}" = "$1" ]; then rollback_ts="$1"; shift; fi
            if [ "$rollback_ts" = "verified" ]; then gor_rollback_verified; else gor_rollback "$rollback_ts"; fi
            break ;;
        --verified)
            gor_mark_verified
            exit $? ;;
        --unverified)
            gor_print_unverified
            exit $? ;;
        --no-build)
            skip_build=true ;;
        --selftest)
            gor_selftest lifetime
            exit $? ;;
        --selftest-full)
            gor_selftest full
            exit $? ;;
        --log)
            shift
            if [ "$#" -eq 0 ]; then echo "--log needs a mode" >&2; exit 2; fi
            log_mode="$1" ;;
        *) echo "unknown build option: $1" >&2; exit 2 ;;
    esac
    shift
done
case "$log_mode" in
    off|direct|filter|stream|broad|full) ;;
    *) echo "unknown log mode: $log_mode" >&2; exit 2 ;;
esac

case "$exit_log_zip" in true|false) ;; *) echo 'exit_log_zip must be true or false' >&2; exit 2;; esac

# --compile-only stops here, above every install, retire and rollback step below.
if [ "$compile_only" = true ]; then
    gor_compile_only
    exit $?
fi

# First upgrade is installed by the previous overlay-only build.sh. It cannot
# retire old logger filenames itself, so the NEW script performs the same
# hash-checked backup-first consolidation before any Swift compilation/swap.
if [ -f "$project_root/Sources/gor/Diag.swift" ] &&
   { [ -e "$project_root/Sources/gor/ThreadCpuDiag.swift" ] || [ -e "$project_root/Sources/gor/MainThreadDiag.swift" ]; }; then
    diag_transition=$(mktemp -d "$GOR_TMP_ROOT/diag-consolidate.XXXXXXXX") || exit 1
    mkdir -p "$diag_transition/Sources/gor" || exit 1
    cp -p "$project_root/Sources/gor/Diag.swift" "$diag_transition/Sources/gor/Diag.swift" || exit 1
    gor_install_tree "$diag_transition" "diag-consolidation"
    rm -rf "$diag_transition" # only this run's private temporary overlay.
fi

# Domain consolidation must also run after an older updater's source overlay.
# The helper accepts only the approved hash-pinned inputs and exact replacements.
# It preserves a complete pre-update rollback, with a normal --rollback pointer.
if [ -f "$project_root/Tests/Structure/migrate.py" ]; then /usr/bin/python3 "$project_root/Tests/Structure/migrate.py" "$project_root" "$backups_dir" "$HOME/Downloads/gor-bbu" || { echo 'update: overlay retirement step reported a problem (check only; continuing)' >&2; _gor_update_finding migrate 'the domain-consolidation step reported a problem'; }; fi
# Explicit absorbed-file inventory, validated and moved before any compiler runs.
if [ -f "$project_root/Tests/Structure/retire-overlay.py" ]; then /usr/bin/python3 "$project_root/Tests/Structure/retire-overlay.py" "$project_root" "$backups_dir" "$HOME/Downloads/gor-bbu" || { echo 'update: overlay retirement step reported a problem (check only; continuing)' >&2; _gor_update_finding retire_overlay 'the absorbed-file inventory step reported a problem'; }; fi
if [ -f "$project_root/Sources/gor/ThreeDAxesAcceptance.swift" ]; then axes_rb="$backups_dir/$(date +%y%m%d-%H%M%S)-axes-retire"; [ ! -e "$axes_rb" ] || { echo "exists: $axes_rb - stopping, nothing moved" >&2; exit 1; }; mkdir -p "$axes_rb/Sources/gor" || exit 1
    cp -p "$project_root/Sources/gor/ThreeDAxesAcceptance.swift" "$axes_rb/Sources/gor/ThreeDAxesAcceptance.swift" && printf 'deleted\tSources/gor/ThreeDAxesAcceptance.swift\n' > "$axes_rb/changes.txt" && rm -f "$project_root/Sources/gor/ThreeDAxesAcceptance.swift" || { echo "191b axes retirement failed; stale file left in place; build refused" >&2; exit 1; }
    echo "191b: retired stale Sources/gor/ThreeDAxesAcceptance.swift (replaced by the store acceptance; overlay installs never delete); backup=$axes_rb"; fi

# Retirements can empty additional source parents after the overlay step.
/usr/bin/python3 "$project_root/tools/gor_provenance.py" prune-empty-sources "$project_root" || { echo 'update: overlay retirement step reported a problem (check only; continuing)' >&2; _gor_update_finding prune_empty_sources 'a retirement left an empty source directory the prune step could not remove'; }

if [ "$skip_build" = true ]; then
    echo "no-build: source operations done; skipping the build."
    exit 0
fi

# ── paths ─────────────────────────────────────────────────────────────────────
bundle_id="com.gokcebalkan.gor"
# project_root is already fixed and locked before any shared side effects.
icon_source="$project_root/Resources/icon/_icon.png"

build_dir="$project_root/.build"
debug_bin=""  # Resolved from SwiftPM after a successful product build.
# block 174 item 5: the app is built into .gor-stage; the installed app is
# not touched until the swap. vendor and fonts stay outside the app.
app_bundle="$project_root/$app_name.app"
stage_dir="$project_root/.gor-stage"
stage_app="$stage_dir/gor.app"
dest="$stage_app/Contents/MacOS"
res="$stage_app/Contents/Resources"
# Read by the signing block on both paths: the compile path copies it into the bundle, the artifact path
# signs the verified bundle with it. Set here so a skipped bundle step cannot leave it empty.
entitlements_path="$project_root/Resources/gor.entitlements"
icon_cache="$build_dir/AppIcon.icns"
# BB6: whisper-live links against whisper.cpp, and this tree carries only examples/whisper-live (two files),
# so the source used to be whatever whisper.cpp checkout the machine had - two Macs could link different
# versions with no record of either. Pinned 2026-12-20: whisper.cpp v1.9.6, tarball sha256 7ab15dc8...
# Measured on that tarball with this tree's main.cpp: configure succeeds and `cmake --build --target
# whisper-live` produces the binary (one real fix needed in main.cpp: #include <cmath>, added the same day).
whisper_pin_version="v1.9.6"
whisper_pin_sha256="7ab15dc88022d2425ad94dcffd8abbf1b6d7018089b4e48d6b40780738e0b445"
whisper_pin_url="https://github.com/ggml-org/whisper.cpp/archive/refs/tags/$whisper_pin_version.tar.gz"
whisper_pin_root="$project_root/.gor-whisper"
whisper_src_dir="$whisper_pin_root/whisper.cpp-${whisper_pin_version#v}"
if [ ! -f "$whisper_src_dir/CMakeLists.txt" ]; then
    mkdir -p "$whisper_pin_root"
    whisper_tar="$whisper_pin_root/whisper-$whisper_pin_version.tar.gz"
    if [ ! -f "$whisper_tar" ]; then
        curl -fsSL --retry 3 --retry-delay 2 --connect-timeout 20 "$whisper_pin_url" -o "$whisper_tar.part" \
            || { echo "whisper.cpp download failed: $whisper_pin_url" >&2; exit 1; }
        mv "$whisper_tar.part" "$whisper_tar"
    fi
    echo "$whisper_pin_sha256  $whisper_tar" | shasum -a 256 -c - >/dev/null \
        || { echo "whisper.cpp tarball sha256 mismatch: $whisper_tar is not $whisper_pin_version" >&2; exit 1; }
    tar -xzf "$whisper_tar" -C "$whisper_pin_root"
fi
# Our example rides inside the pinned tree. whisper.cpp adds examples/stream only under if(WHISPER_SDL2), and
# whisper-live needs no SDL2, so its subdirectory line goes outside that guard - inside it, the target simply
# does not exist and `cmake --build --target whisper-live` fails with "No rule to make target".
rm -rf "$whisper_src_dir/examples/whisper-live"
cp -R "$project_root/whisper-cpp-src/examples/whisper-live" "$whisper_src_dir/examples/"
if ! grep -q 'add_subdirectory(whisper-live)' "$whisper_src_dir/examples/CMakeLists.txt"; then
    sed -i '' '/add_subdirectory(deprecation-warning)/i\
    add_subdirectory(whisper-live)
' "$whisper_src_dir/examples/CMakeLists.txt"
fi

total_steps=8
if [ "$build_whisper" = true ]; then
    total_steps=9
fi
step=0
next_step() { step=$((step + 1)); printf "[%d/%d] " $step $total_steps; }

# ── STAGE timing (owner 2026-12-17) ──────────────────────────────────────────
# The install printed one total and nothing else, so a 449 s run could not be attributed without asking
# the owner to read timestamps out of a log that carries none. One line per stage, and the sum is printed
# next to the total so the two can be compared: a stage that is missing shows up as a gap, not as silence.
GOR_STAGE_SUM=0
stage_end() {
    [ -n "${GOR_STAGE_T0:-}" ] || return 0
    local secs=$(( $(date +%s) - GOR_STAGE_T0 ))
    GOR_STAGE_SUM=$(( GOR_STAGE_SUM + secs ))
    echo "STAGE ${GOR_STAGE_NAME} secs=${secs}"
    GOR_STAGE_T0=""
}
stage_begin() { stage_end; GOR_STAGE_NAME="$1"; GOR_STAGE_T0=$(date +%s); }

gor_phase_marks=()
gor_mark() { local now; now=$(date +%s); gor_phase_marks+=("$1=$now"); printf '[GOR-t] %s %s\n' "$1" "$now"; }
gor_mark preflight-start
gor_pids() {  # Exact executable argv, never all applications named gor.
    local out p args all strict="${1:-}"
    out=$(pgrep -u "$build_uid" -x "$app_name" 2>/dev/null) || {
        local rc=$?; [ "$rc" -eq 1 ] && return 0
        echo "cannot enumerate gor processes" >&2; return "$rc"
    }
    for p in $out; do
        if ! args=$(ps -ww -p "$p" -o command=); then
            if [ "$strict" = --recovery-strict ]; then
                # Read-only independent PID enumeration distinguishes a vanished
                # process from a command-inspection error. Unknown stays unknown.
                all=$(pgrep -u "$build_uid" -f '^' 2>/dev/null) || {
                    local probe_rc=$?
                    [ "$probe_rc" -eq 1 ] || return "$probe_rc"
                    all=""
                }
                if printf '%s\n' "$all" | grep -qx "$p"; then
                    echo "cannot inspect gor PID $p; recovery refused" >&2
                    return 2
                fi
            fi
            continue
        fi
        case "$args" in *" --selftest3d"*|*" --gor-model-load-probe"*|*" --gor-prepare-worker"*) continue ;; "$app_bundle/Contents/MacOS/$app_name"|"$app_bundle/Contents/MacOS/$app_name "*) printf '%s\n' "$p" ;; esac
    done
}

# 174 items 3+11: TERM, wait, KILL, wait; still running -> refuse the swap.
stop_running_gor() {
    local pids attempt
    pids=$(gor_pids)
    [ -n "$pids" ] || return 0
    echo "      stopping gor PID(s): $pids"
    echo "[GOR-signal] sender=build.sh sender_pid=$$ target_pids=$pids signal=SIGTERM reason=replace_ui_bundle"; kill -TERM $pids 2>/dev/null || true
    for ((attempt = 0; attempt < 50; attempt++)); do
        pids=$(gor_pids); [ -n "$pids" ] || return 0
        sleep 0.2
    done
    echo "      gor did not exit after SIGTERM; sending SIGKILL to: $pids"
    kill -KILL $pids 2>/dev/null || true
    for ((attempt = 0; attempt < 10; attempt++)); do
        pids=$(gor_pids); [ -n "$pids" ] || return 0
        sleep 0.2
    done
    echo "      gor is still running; refusing bundle replacement/launch" >&2
    return 1
}

# ── vendor leaf signing in place (174 item 9): only leaves changed vs mirror ─
gor_sign_vendor_leaves() {
    # 174d: a leaf counts as changed only if it is in sb_changed/sb_added - the
    # mirror diff already read the tree; no second cmp here.
    local vendor="$project_root/Resources/vendor" rel leaf changed=0 verified=0 signed=0
    while IFS= read -r rel; do
        case "$rel" in
            */mpv|mpv|*/ffmpeg|ffmpeg|*/gifsicle|gifsicle|*/mus2|mus2|*/node|node|*/chrome-headless-shell|chrome-headless-shell|*/whisper-live|whisper-live|*/yt-dlp|yt-dlp|*.dylib) ;;
            *) continue ;;
        esac
        leaf="$vendor/$rel"
        changed=$((changed+1))
        if codesign --verify --strict "$leaf" 2>/dev/null; then
            verified=$((verified+1)); continue
        fi
        case "$rel" in
            */node|node) codesign --force --sign - --preserve-metadata=entitlements,flags "$leaf" || { echo "vendor leaf sign failed: $rel" >&2; return 1; } ;;
            *)           codesign --force --sign - "$leaf" || { echo "vendor leaf sign failed: $rel" >&2; return 1; } ;;
        esac
        signed=$((signed+1))
        echo "      vendor leaf signed ad-hoc: $rel"
    done < <( printf '%s\n' "${sb_changed[@]}" "${sb_added[@]}" | sed -n 's|^Resources/vendor/||p' | sort )
    echo "      vendor leaves: $changed changed since last good build, $verified already valid, $signed re-signed in place"
}

# ── 174b 2(d): report node's LC_RPATH lines; STOP only outside vendor/node ───
gor_rpath_norm() {  # string-normalize . and .. (no disk access)
    printf '%s' "$1" | awk -F/ '{out=""; for(i=1;i<=NF;i++){ if($i==".."){sub(/\/[^\/]*$/,"",out)} else if($i!="."&&$i!=""){out=out"/"$i} }; print out}'
}
gor_node_rpath_check() {
    local node line base anchor norm dep found d bad=0
    node=$(find "$project_root/Resources/vendor/node" -maxdepth 2 -name node -type f 2>/dev/null | head -1)
    [ -f "$node" ] || { echo "node rpath check: node binary missing under vendor/node" >&2; return 1; }
    base=$(dirname "$node"); anchor="$project_root/Resources/vendor/node"
    rpath_dirs=()
    while IFS= read -r line; do
        echo "      node LC_RPATH: $line"
        case "$line" in
            @loader_path|@executable_path)   norm="$base" ;;
            @loader_path/*|@executable_path/*) norm=$(gor_rpath_norm "$base/${line#@*_path/}") ;;
            /*)                              norm=$(gor_rpath_norm "$line") ;;
            *)                               norm="" ;;
        esac
        case "$norm" in
            "$anchor"|"$anchor"/*) rpath_dirs+=("$norm") ;;
            *) echo "      STOP (d): LC_RPATH outside vendor/node: $line" >&2; bad=1 ;;
        esac
    done < <(otool -l "$node" | grep -A2 LC_RPATH | grep 'path ' | sed 's/^[[:space:]]*path //; s/ (offset.*$//')
    [ "$bad" -eq 0 ] || return 1
    # resolved proof: every @rpath dependency must exist in an accepted dir
    while IFS= read -r dep; do
        found=0
        for d in "${rpath_dirs[@]}"; do [ -f "$d/$dep" ] && { found=1; break; }; done
        [ "$found" -eq 1 ] || { echo "STOP (d): node dependency $dep not found under the vendor/node rpaths" >&2; return 1; }
    done < <(otool -L "$node" | sed -n 's/^[[:space:]]*@rpath\/\([^ ]*\) (.*$/\1/p')
    echo "      node rpath: every LC_RPATH inside vendor/node"
}

# 176d: capability is a pre-install gate for every plain/update build.
# A missing/unsupported vendor must never replace the working installed app.
gor_require_mpv_lifeline() {
    local mpv_options
    [ -x "$project_root/Resources/vendor/mpv/bin/mpv" ] || {
        echo "lifeline: vendor mpv unavailable; app swap refused" >&2; return 1;
    }
    mpv_options=$("$project_root/Resources/vendor/mpv/bin/mpv" --list-options) || {
        echo "lifeline: vendor option check failed; app swap refused" >&2; return 1;
    }
    grep -Eq '^[[:space:]]*--input-ipc-client([[:space:]]|$)' <<< "$mpv_options" || {
        echo "lifeline: input-ipc-client unsupported; app swap refused" >&2; return 1;
    }
}

# ── the swap (block 174 item 11): small app only, no vendor ──────────────────
stage_dir="$project_root/.gor-stage"
stage_app="$stage_dir/gor.app"
installed_app="$project_root/gor.app"
update_swap_completed=false
update_swap_token="${update_t0:-0}-$$"
update_backup_identity=""
update_candidate_identity=""

gor_swap_install() {
    [ ! -L "$stage_dir/.swap-done" ] || { echo "swap: symlink marker refused; apps unchanged" >&2; exit 1; }
    gor_require_mpv_lifeline || exit 1
    local first_run=false ts backup_from_this_swap=false
    gor_backup_gate    # fail closed: no verified backup for this run, no install
    stop_running_gor   # called only here - a failed build never closes the app
    # Sealed-app detection is by CONTENT (a real vendor dir, not a symlink),
    # so an undo-restored sealed app is moved aside again. The aside name is
    # recorded so undo can name it exactly (no wildcards).
    if [ -e "$installed_app/Contents/Resources/vendor" ] && [ ! -L "$installed_app/Contents/Resources/vendor" ]; then
        ts=$(date +%y%m%d-%H%M%S)
        [ ! -e "$project_root/gor.app.instinct-$ts" ] || { echo "swap: aside name collision: gor.app.instinct-$ts" >&2; exit 1; }
        mv "$installed_app" "$project_root/gor.app.instinct-$ts" || { echo "swap: could not move the sealed gor.app aside" >&2; exit 1; }
        printf '%s\n' "$ts" > "$stage_dir/.first-aside"
        first_run=true
        echo "      first run: sealed gor.app moved to gor.app.instinct-$ts (left in place; owner decides)"
        echo "      gor.app.previous left exactly where it is. nothing deleted."
    fi
    # installed -> .gor-stage/gor.app.last (replacing the previous one)
    if [ -e "$installed_app" ]; then
        rm -rf "$stage_dir/gor.app.last.tmp"
        # Arm before rename: TERM can arrive after mv succeeds but before the
        # following shell assignment. Inode bindings prove this run owns both.
        if [ "${update_mode:-false}" = true ]; then
            update_pending_old_identity=$(gor_app_identity "$installed_app") || exit 1
            update_pending_candidate_identity=$(gor_app_identity "$stage_app") || exit 1
        fi
        mv "$installed_app" "$stage_dir/gor.app.last.tmp" || { echo "swap: could not move installed app aside" >&2; exit 1; }
    fi
    # stage -> installed; on failure move the old app back
    if ! mv "$stage_app" "$installed_app"; then
        # v10.1 (peer finding F-A): EVERY manual instruction on this branch
        # names real paths and stays SAFE - or says plainly that no previous
        # app exists. Two traps removed: the fixed gor.app.last.tmp path was
        # wrong on a first sealed run (that slot is empty there; the backup
        # is gor.app.instinct-$ts), and any printed "mv backup target" while
        # the target still exists would NEST under BSD mv - so the park
        # failure/collision paths print paths + stop, never a blind mv.
        # A failed mv can leave a PARTIAL destination; never nest a restore
        # into it - park it aside first. 174c: one seconds-timestamp name;
        # a collision stops loudly, no retry loop.
        local restore_src=""
        if [ -e "$stage_dir/gor.app.last.tmp" ]; then
            restore_src="$stage_dir/gor.app.last.tmp"
        elif [ "$first_run" = true ] && [ -e "$project_root/gor.app.instinct-$ts" ]; then
            restore_src="$project_root/gor.app.instinct-$ts"
        fi
        if [ -n "$restore_src" ]; then
            echo "swap: install failed; moving the previous app back" >&2
        else
            echo "swap: install failed; no previous app exists - nothing to restore" >&2
        fi
        if [ -e "$installed_app" ]; then
            local p_aside="$stage_dir/gor.app.partial-$(date +%y%m%d-%H%M%S)"
            if [ -e "$p_aside" ]; then
                echo "exists: $p_aside — stopping; the partial install is at $installed_app" >&2
                if [ -n "$restore_src" ]; then
                    echo "      the previous app is safe at $restore_src - a verified non-destructive restore is needed (a plain mv would nest it inside the partial; do not move anything by hand without verifying both paths)" >&2
                else
                    echo "      no previous app exists - nothing to restore" >&2
                fi
                exit 1
            fi
            if ! mv "$installed_app" "$p_aside"; then
                echo "swap: cannot clear a partial install — stopping; the partial install is still at $installed_app" >&2
                if [ -n "$restore_src" ]; then
                    echo "      the previous app is safe at $restore_src - a verified non-destructive restore is needed (a plain mv would nest it inside the partial; do not move anything by hand without verifying both paths)" >&2
                else
                    echo "      no previous app exists - nothing to restore" >&2
                fi
                exit 1
            fi
            echo "      partial install parked at $p_aside (not deleted)" >&2
        fi
        if [ -e "$stage_dir/gor.app.last.tmp" ]; then
            mv "$stage_dir/gor.app.last.tmp" "$installed_app" || { echo "swap: restore failed; restore by hand: mv '$stage_dir/gor.app.last.tmp' '$installed_app'" >&2; exit 1; }
        elif [ "$first_run" = true ] && [ -e "$project_root/gor.app.instinct-$ts" ]; then
            mv "$project_root/gor.app.instinct-$ts" "$installed_app" || { echo "swap: restore failed; restore by hand: mv '$project_root/gor.app.instinct-$ts' '$installed_app'" >&2; exit 1; }
            rm -f "$stage_dir/.first-aside"
        fi
        exit 1
    fi
    if [ -e "$stage_dir/gor.app.last.tmp" ]; then
        rm -rf "$stage_dir/gor.app.last"
        mv "$stage_dir/gor.app.last.tmp" "$stage_dir/gor.app.last"
        backup_from_this_swap=true
    fi
    # Ordinary builds invalidate a prior update marker too. The update keeps
    # in-memory ownership plus inode bindings; a stale marker alone grants nothing.
    if [ "${update_mode:-false}" = true ]; then
        printf '%s\n' "$update_swap_token" > "$stage_dir/.swap-done" || exit 1
        update_candidate_identity=$(gor_app_identity "$installed_app") || exit 1
        update_backup_identity=$(gor_app_identity "$stage_dir/gor.app.last" 2>/dev/null) || update_backup_identity=""
        # A sealed first-run aside is not gor.app.last. Never restore an unrelated
        # older last slot as though it came from this swap.
        if [ "$backup_from_this_swap" != true ]; then update_backup_identity=""; fi
        update_swap_completed=true
        update_pending_old_identity=""
    else
        printf 'ordinary:%s\n' "$$" > "$stage_dir/.swap-done" || exit 1
    fi
    if [ "$first_run" = true ]; then
        ls -ld "$project_root/gor.app.previous" "$project_root"/gor.app.instinct-* 2>/dev/null || true
    fi
}

gor_vendor_gate() {
    /usr/bin/python3 - "$project_root" "${1:-}" <<'GOR_VENDOR_GATE'
# Embedded 176g build preflight. Never execute on any platform but Darwin.
import os,sys,json,subprocess,tempfile,shutil,re,time,hashlib
from pathlib import Path
root=Path(sys.argv[1]);vendor=root/'Resources/vendor';cachepath=root/'.gor-vendor-gate.json'
full='--full' in sys.argv
if sys.platform!='darwin':raise SystemExit('176g requires native macOS tools')
report=[];edits={};extra={};pending={}
(root/'.gor-vendor-audit-last.txt').write_text('')
def fail_evidence(kind,error,tb):
    text='176g GATE FAIL '+str(error)
    print(text,file=sys.stderr)
    try:
        with (root/'.gor-vendor-audit-last.txt').open('a') as f:f.write(text+'\n')
    except OSError:pass
    sys.__excepthook__(kind,error,tb)
sys.excepthook=fail_evidence
def run(args):
    p=subprocess.run(list(map(str,args)),capture_output=True,text=True,timeout=20)
    if p.returncode:raise RuntimeError('command failed: '+str(args[0])+' '+p.stderr[-2048:])
    return p.stdout
def note(s):
    report.append(s);print(s,flush=True)
    with (root/'.gor-vendor-audit-last.txt').open('a') as f:f.write(s+'\n')
def tree_files(base):
    # Follow directory links once by physical identity, including frameworks.
    # Paths stay in vendor namespace for @loader_path and exact audit records.
    seen_dirs=set();seen_files=set();out=[]
    for directory,dirs,names in os.walk(base,followlinks=True):
        current=Path(directory);st=current.stat();key=(st.st_dev,st.st_ino)
        if key in seen_dirs:dirs[:]=[];continue
        seen_dirs.add(key)
        dirs[:]=sorted(dirs)
        for name in sorted(names):
            item=current/name
            if not item.is_file():continue
            st=item.stat();key=(st.st_dev,st.st_ino)
            if key in seen_files:continue
            seen_files.add(key);out.append(item)
    return sorted(out)
def macho(p):return 'Mach-O' in run(['/usr/bin/file','-b',p])
def deps(p):
    # dylib install ID is not a load dependency. -L lists it first, so
    # remove only the exact ID reported independently by -D.
    identity=run(['/usr/bin/otool','-D',p]).splitlines()[1:]
    ids={q.strip() for q in identity if q.strip()}
    return [l.strip().split(' (compatibility version',1)[0] for l in run(['/usr/bin/otool','-L',p]).splitlines()[1:] if l[:1].isspace() and l.strip().split(' (compatibility version',1)[0] not in ids]
def rpaths(p):
    lines=run(['/usr/bin/otool','-l',p]).splitlines();out=[]
    for i,l in enumerate(lines):
        if l.strip()=='cmd LC_RPATH':
            for q in lines[i+1:i+5]:
                m=re.match(r'\s*path (.+) \(offset \d+\)',q)
                if m:out.append(m.group(1));break
    return out
def system(edge):return edge.startswith(('/System/Library/','/usr/lib/'))
def expanded(edge,p):return edge.replace('@loader_path',str(p.parent)).replace('@executable_path',str(p.parent))
def effective_exists(p):return str(p) in pending or str(p) in extra or p.exists()
ROOT_RESOLVED=root.resolve()
# A path the closure walk may read: inside the project root, or under the Homebrew prefix the mpv
# policy names explicitly. Anything else is external and is recorded by name instead of followed. A
# vendored binary can carry an absolute LC_RPATH from the machine that built it (whisper-live carries
# its cmake build directory), and on macOS stat succeeds on such a path while the read is denied by
# TCC, so "it exists" is not permission: the decision comes from the path, and no tool is ever
# spawned on a path outside this tree (e2e 48904310777 died there, otool reporting Operation not
# permitted on the owner's home).
def traversable(p):
    try:q=Path(os.path.normpath(p)).resolve()
    except (OSError,RuntimeError):return False
    return q.is_relative_to(ROOT_RESOLVED) or q.is_relative_to(Path('/opt/homebrew'))
def validate(p,edges,rp):
    for edge in edges:
        if system(edge):continue
        if edge.startswith('/opt/homebrew/Cellar/'):raise RuntimeError('vendor gate: '+str(p.relative_to(vendor))+' forbidden edge '+edge)
        if edge.startswith('@rpath/'):
            paths=[Path(expanded(r,p))/edge[len('@rpath/'):] for r in rp if not r.startswith('@rpath')]
        elif edge.startswith(('@loader_path/','@executable_path/','/')):paths=[Path(expanded(edge,p))]
        else:raise RuntimeError('vendor gate: '+str(p.relative_to(vendor))+' unsupported edge '+edge)
        if not paths or not any(effective_exists(q) for q in paths):raise RuntimeError('vendor gate: '+str(p.relative_to(vendor))+' unresolved edge '+edge)
try:
    old={} if full else json.loads(cachepath.read_text())
except (OSError,ValueError):old={}
ROOTS=['mpv/bin/mpv','ffmpeg/bin/ffmpeg','node/node','gifsicle/bin/gifsicle','yt-dlp','chromium/chrome-headless-shell-mac-arm64/chrome-headless-shell','whisper/whisper-live','mus2/mus2']
def closure_records(inventory):
    closure=set();errors=[];external=[];seen=set()
    def read(p):
        if str(p) in inventory:return inventory[str(p)]
        actual=pending.get(str(p),p)
        if not isinstance(actual,Path):actual=p
        if not actual.is_file():return None
        return deps(actual),rpaths(actual)
    def walk(p,executable,inherited):
        p=Path(os.path.normpath(p));key=(str(p),str(executable))
        if key in seen:return
        if not traversable(p):
            external.append('closure external path '+str(p));return
        seen.add(key);closure.add(str(p))
        record=read(p)
        if record is None:errors.append('closure missing file '+str(p));return
        edges,ownrp=record
        def expand(value):return value.replace('@loader_path',str(p.parent)).replace('@executable_path',str(executable.parent))
        search=list(dict.fromkeys([expand(q) for q in ownrp]+list(inherited)))
        for edge in edges:
            if system(edge):continue
            if edge.startswith('@rpath/'):
                choices=[Path(q)/edge[len('@rpath/'):] for q in search if not q.startswith('@')]
            elif edge.startswith(('@loader_path/','@executable_path/','/')):choices=[Path(expand(edge))]
            else:choices=[]
            selected=next((q for q in choices if traversable(q) and effective_exists(q)),None)
            outside_choices=[q for q in choices if not traversable(q)]
            # For repair planning only, traverse verified same-loader sibling
            # as well; final closure still reports the original broken edge.
            missing_original=selected is None
            if selected is None and edge.startswith('/opt/homebrew/'):
                sibling=p.parent/Path(edge).name
                if sibling.is_file() and macho(sibling):selected=sibling
            if selected is None and outside_choices:
                # The edge resolves only outside this tree: a path recorded on the machine that built
                # the binary, not a payload file. Record it and stop; it is neither a broken edge nor
                # something this tree can verify, and it must never be handed to otool.
                external.append('closure external edge '+str(p)+' '+edge+' -> '+str(outside_choices[0]));continue
            # 178 narrows the gate to broken dependencies. A Homebrew-owned
            # library may reference its existing versioned sibling. Never
            # mutate it or reject that resolved edge as vendor packaging.
            if p.is_relative_to(vendor) and edge.startswith('/opt/homebrew/Cellar/'):
                errors.append('closure forbidden vendor Cellar edge '+str(p)+' '+edge)
            if missing_original:errors.append('closure unresolved edge '+str(p)+' '+edge)
            if selected is None:continue
            walk(selected,executable,search)
    for rel in ROOTS:
        p=vendor/rel
        actual=pending.get(str(p),p)
        if not isinstance(actual,Path):actual=p
        if not actual.is_file():
            # A missing root is the shape of a tree that lost the file (retired, or never installed).
            # Name it as missing, with where it was looked for, so the log carries the whole
            # diagnosis in one line instead of "not executable" on an absent file.
            errors.append('closure root missing file '+str(p)+' (looked for '+str(actual)+')')
        elif not os.access(actual,os.X_OK):
            errors.append('closure root not executable '+str(p)+' (mode '+oct(actual.stat().st_mode & 0o777)+')')
        walk(p,p,[])
    return closure,errors,external
ffbin=vendor/'ffmpeg/bin';ff=ffbin/'ffmpeg'
# Complete read-only inventory first. Do not stop at the first bad edge and
# make the owner discover the next file on another run.
files=tree_files(vendor);inventory={};audit_errors=[]
for p in files:
    st=p.stat();rel=str(p.relative_to(vendor));rec=old.get(rel)
    if rec and rec.get('stat')==[st.st_size,st.st_mtime_ns]:
        if rec.get('not_macho'):continue
        edges,rp=rec['deps'],rec['rpaths']
    else:
        if not macho(p):continue
        edges,rp=deps(p),rpaths(p)
    inventory[str(p)]=(edges,rp)
    note('176g INVENTORY '+rel+' '+json.dumps(edges))
    for edge in edges:
        try:validate(p,[edge],rp)
        except RuntimeError as error:audit_errors.append(str(error))
hard_closure,closure_errors,before_external=closure_records(inventory)
for path in sorted(hard_closure):note('178 HARD CLOSURE '+path)
for edge in before_external:note('178 EXTERNAL EDGE '+edge)
note('178 EXTERNAL EDGES %d of %d walked paths: an edge that resolves outside the project root and Homebrew is recorded by name, never followed, and never a payload failure'%(len(before_external),len(hard_closure)))
for error in closure_errors:note('178 BEFORE CLOSURE ISSUE '+error)
# Non-closure issues are warnings only, emitted once per file below.
# The actual Mac named a historical ffmpeg-family directory under mpv/bin.
# Retain and repair it too, never omit it from the all-vendor gate. Only
# directories physically carrying libavcodec + libavutil qualify as ffmpeg.
ffdirs={ffbin}
for p in files:
    if p.name.startswith('libavcodec.') and any(q.name.startswith('libavutil.') for q in p.parent.iterdir()):ffdirs.add(p.parent)
for p in files:
    if str(p) not in hard_closure or p.parent not in ffdirs or str(p) not in inventory:continue
    edges=inventory[str(p)][0]
    note('176g ffmpeg BEFORE '+str(p.relative_to(vendor))+' '+json.dumps(edges))
    for edge in edges:
        cellar=edge.startswith('/opt/homebrew/Cellar/')
        broken_opt=edge.startswith('/opt/homebrew/opt/') and not Path(edge).exists()
        if not cellar and not broken_opt:continue
        if p.is_symlink():raise RuntimeError('ffmpeg repair symlink requires verified canonical layout: '+str(p))
        target=p.parent/Path(edge).name
        if broken_opt:
            if not target.is_file() or not macho(target):
                raise RuntimeError('missing stable edge without verified exact bundled Mach-O sibling: '+str(p)+' '+edge)
            edits.setdefault(str(p),{})[edge]='@loader_path/'+target.name
            continue
        parts=Path(edge).parts
        if len(parts)<7:raise RuntimeError('unrecognized Cellar edge '+edge)
        if not target.exists():
            if p.parent!=ffbin:
                raise RuntimeError('historical ffmpeg-family edge lacks SAME-directory exact ABI sibling; no cross-directory/current-version borrowing: '+str(p)+' '+edge)
            stable=Path('/opt/homebrew/opt')/parts[4]/Path(*parts[6:])
            if not stable.is_file():raise RuntimeError('missing bundled and current stable dependency: '+str(target)+' / '+str(stable))
            if str(target) in extra and extra[str(target)]!=str(stable):raise RuntimeError('conflicting dependency destination '+str(target))
            extra[str(target)]=str(stable)
        elif not target.is_file() or not macho(target):raise RuntimeError('bundled dependency is not exact Mach-O sibling: '+str(target))
        edits.setdefault(str(p),{})[edge]='@loader_path/'+target.name
# Recursively inspect newly copied leaves; no unresolved absolute Cellar edge escapes.
queue=list(extra)
for target in queue:
    source=Path(extra[target]);p=Path(target)
    if not macho(source):raise RuntimeError('not Mach-O dependency '+str(source))
    for edge in deps(source):
        if edge.startswith('/opt/homebrew/opt/') and not Path(edge).exists():
            other=p.parent/Path(edge).name
            if not other.is_file() or not macho(other):
                raise RuntimeError('missing imported stable edge without exact bundled Mach-O sibling: '+str(p)+' '+edge)
            edits.setdefault(target,{})[edge]='@loader_path/'+other.name
        if edge.startswith('/opt/homebrew/Cellar/'):
            parts=Path(edge).parts;other=p.parent/Path(edge).name
            if not other.exists() and str(other) not in extra:
                stable=Path('/opt/homebrew/opt')/parts[4]/Path(*parts[6:])
                if not stable.is_file():raise RuntimeError('missing transitive stable dependency '+str(stable))
                extra[str(other)]=str(stable);queue.append(str(other))
            edits.setdefault(target,{})[edge]='@loader_path/'+other.name
# Preserve 174/174a mpv hardening in addition to the expanded generic gate.
mpv=vendor/'mpv/bin/mpv'
placebo='/opt/homebrew/opt/libplacebo/lib/libplacebo.360.dylib'
vulkan='/opt/homebrew/opt/vulkan-loader/lib/libvulkan.1.dylib'
if not mpv.is_file() or not Path(placebo).is_file() or not Path(vulkan).is_file():
    raise RuntimeError('mpv policy: required mpv/Homebrew libplacebo/Vulkan file missing')
mpv_edges=deps(mpv)
if mpv_edges.count(placebo)!=1 or mpv_edges.count(vulkan)!=1:
    raise RuntimeError('mpv policy: expected exactly one stable Homebrew libplacebo and Vulkan edge')
for edge in mpv_edges:
    if ('p162b-deps' in edge or '@loader_path/../lib/' in edge or
        (('libplacebo' in edge or 'libvulkan' in edge) and edge not in [placebo,vulkan])):
        raise RuntimeError('mpv policy: forbidden bundled/unexpected edge '+edge)
placebo_edges=deps(Path(placebo))
if placebo_edges.count(vulkan)!=1 or any('libvulkan' in edge and edge!=vulkan for edge in placebo_edges):
    raise RuntimeError('mpv policy: Homebrew libplacebo must use the single expected Vulkan loader')
note('176g mpv policy OK stable Homebrew libplacebo/Vulkan edges, bundled alternatives refused')
# Stage only changed leaves and the ffmpeg executable, not the vendor tree.
with tempfile.TemporaryDirectory(prefix='gor-176g-vendor.') as td:
    stage=Path(td);stagebin=stage/ffbin.relative_to(vendor);stagebin.mkdir(parents=True)
    changed=set(edits)|set(extra)
    staged={}
    total=sum(Path(extra.get(p,p)).stat().st_size for p in changed)
    if ff.exists() and str(ff) not in changed:total+=ff.stat().st_size
    if shutil.disk_usage(stage).free<total*2+64*1024*1024:raise RuntimeError('insufficient staging/backup space for measured repair bytes')
    # A flat ffmpeg bin is the authorized dependency repair boundary. Refuse
    # collisions rather than flattening a different layout by guess.
    for p in sorted(changed):
        if Path(p).parent not in ffdirs:raise RuntimeError('repair outside verified ffmpeg-family directory: '+p)
        dest=stage/Path(p).relative_to(vendor);dest.parent.mkdir(parents=True,exist_ok=True)
        if dest.exists():raise RuntimeError('duplicate staged dependency destination '+str(dest))
        shutil.copyfile(extra.get(p,p),dest);shutil.copymode(extra.get(p,p),dest);staged[p]=dest;pending[p]=dest
        for oldedge,newedge in edits.get(p,{}).items():
            run(['/usr/bin/install_name_tool','-change',oldedge,newedge,dest])
            note('176g FIX '+str(Path(p).relative_to(vendor))+' '+oldedge+' -> '+newedge)
        if p in extra or dest.suffix=='.dylib':run(['/usr/bin/install_name_tool','-id','@loader_path/'+dest.name,dest])
    # Full audit on first run. Later unchanged size+mtime files reuse last-good
    # parsed load commands, but EVERY edge still resolves on disk each run.
    files=tree_files(vendor)
    files+= [Path(p) for p in extra if not Path(p).exists()]
    final_inventory={};records={}
    for p in files:
        rel=str(p.relative_to(vendor));actual=staged.get(str(p),p)
        st=actual.stat();stamp=[st.st_size,st.st_mtime_ns]
        rec=old.get(rel)
        if str(p) in staged or not rec or rec.get('stat')!=stamp:
            if not macho(actual):records[rel]={'stat':stamp,'not_macho':True};continue
            rec={'stat':stamp,'deps':deps(actual),'rpaths':rpaths(actual)}
        records[rel]=rec
        if not rec.get('not_macho'):final_inventory[str(p)]=(rec['deps'],rec['rpaths'])
    final_closure,final_errors,final_external=closure_records(final_inventory)
    for p in files:
        rel=str(p.relative_to(vendor));rec=records.get(rel)
        if not rec or rec.get('not_macho'):continue
        if str(p) in final_closure:
            note('178 HARD OK '+rel+' '+json.dumps(rec['deps']))
        else:
            note('178 WARNING outside spawned dependency closure: '+rel+'; retained unchanged')
    for error in final_errors:note('178 HARD FAIL '+error)
    for edge in final_external:note('178 EXTERNAL EDGE '+edge)
    note('178 EXTERNAL EDGES final %d of %d walked paths'%(len(final_external),len(final_closure)))
    if final_errors:raise RuntimeError('spawned dependency closure refused '+str(len(final_errors))+' broken/forbidden edges; complete issues listed above')
    pending.update(records)
    # Validate the repaired ffmpeg executable before publishing source leaves.
    if changed:
        for directory in ffdirs:
            staged_dir=stage/directory.relative_to(vendor);staged_dir.mkdir(parents=True,exist_ok=True)
            for p in directory.iterdir():
                if not (staged_dir/p.name).exists():
                    if p==ff:shutil.copy2(p,staged_dir/p.name)
                    else:(staged_dir/p.name).symlink_to(p)
        for p in staged.values():run(['/usr/bin/codesign','--force','--sign','-',p])
        run(['/usr/bin/codesign','--force','--sign','-',stagebin/'ffmpeg'])
        version=run([stagebin/'ffmpeg','-version']);note('176g ffmpeg staged version '+version.splitlines()[0])
        # Only after whole-vendor validation and standalone proof: preserve all
        # old changed leaves in the source backup, then atomically publish.
        backup=root/'.gor-backups'/(time.strftime('%y%m%d-%H%M%S')+'-'+str(os.getpid())+'-176g-vendor')
        backup.mkdir(parents=True,exist_ok=False);changes=[]
        for p in sorted(changed):
            dst=Path(p);rel=dst.relative_to(root);saved=backup/rel
            if dst.exists():saved.parent.mkdir(parents=True,exist_ok=True);shutil.copy2(dst,saved);changes.append('changed\t'+str(rel))
            else:changes.append('added\t'+str(rel))
        (backup/'changes.txt').write_text('\n'.join(changes)+'\n')
        published=[]
        try:
            for p in sorted(changed):
                dst=Path(p);tmp=dst.with_name(dst.name+'.176g-tmp')
                if tmp.exists():raise RuntimeError('stale repair temp exists '+str(tmp))
                shutil.copy2(staged[p],tmp);os.replace(tmp,dst);published.append(dst)
            version=run([ff,'-version']);note('176g ffmpeg PROOF '+version.splitlines()[0])
        except Exception:
            # Roll back only leaves published by this repair, old bytes safe.
            for dst in reversed(published):
                saved=backup/dst.relative_to(root)
                if saved.exists():shutil.copy2(saved,dst)
                else:dst.unlink()
            raise
        note('176g source backup '+str(backup))
    else:
        version=run([ff,'-version']);note('176g ffmpeg PROOF '+version.splitlines()[0])
    # Do not promote cache until the build's normal last-good mirror promotion.
    records={k:v for k,v in pending.items() if isinstance(v,dict)}
    for rel,rec in records.items():
        st=(vendor/rel).stat();rec['stat']=[st.st_size,st.st_mtime_ns]
    (root/'.gor-vendor-gate.pending.json').write_text(json.dumps(records,sort_keys=True))
    (root/'.gor-vendor-audit-last.txt').write_text('\n'.join(report)+'\n')
    note('176g AUDIT '+('FULL' if not old else 'incremental')+' Mach-O='+str(sum(not v.get('not_macho') for v in records.values()))+' repaired-leaves='+str(len(changed))+' external='+str(len(final_external)))

GOR_VENDOR_GATE
}

# Identity record. Write-only; call ONLY before codesign of the staged bundle.
gor_write_build_id() {
    local brew_ref='/opt/homebrew/opt/libplacebo/lib/libplacebo.360.dylib'
    printf 'serial=%s\nbuild_sh_sha256=%s\nmpv_libplacebo=%s\n' "$GOR_BUILD_SH_SERIAL" "$GOR_BUILD_SH_SHA256_AT_START" "$brew_ref" > "$res/.gor-build-sh-id" || return 1
}

# The updater stages a Google-signed Chromium tree outside source. 174: vendor
# is a symlink; the stage is VALIDATED here and promoted only after a good swap.
chromium_stage="$build_dir/chromium-update"
chromium_stage_active=false
if [ -d "$chromium_stage" ]; then
    staged_rel="$(cat "$chromium_stage/binary-relative-path.txt")"
    case "$staged_rel" in
        chrome-headless-shell|*/chrome-headless-shell) ;;
        *) echo "invalid chromium stage path" >&2; exit 1 ;;
    esac
    case "$staged_rel" in ../*|*/../*|/*) echo "invalid chromium stage path" >&2; exit 1 ;; esac
    staged_dir="$(dirname "$staged_rel")"
    staged_binary="$chromium_stage/payload/$staged_rel"
    test -f "$staged_binary" || { echo "incomplete chromium stage" >&2; exit 1; }
    # Only replace the tree containing the existing browser, never guess a path.
    test -f "$project_root/Resources/vendor/chromium/$staged_rel" || { echo "chromium bundled path differs from stage" >&2; exit 1; }
    staged_version="$(cat "$chromium_stage/version.txt")"
    actual_version="$("$staged_binary" --version 2>/dev/null)"
    case "$actual_version" in
        *"$staged_version") ;;
        *) echo "staged chromium version mismatch" >&2; exit 1 ;;
    esac
    if [ "$staged_dir" = . ]; then
        echo "root-level chromium stage unsupported" >&2
        exit 1
    fi
    chromium_stage_active=true
    echo "      chromium stage validated: $staged_version (promoted to source after a successful swap)"
fi

# BB6 (block 2487 Q2): the vendor and toolchain description is checked before the vendor gate, on every
# build, so it cannot rot silently. tools/doctor prints one line per row of architecture/vendor-manifest.tsv
# (tier b) and architecture/toolchain.tsv (tier c); every row lands in .gor-doctor-last.txt and one summary
# line lands in this log. Doctor does NOT refuse this build: a tree check never refuses the install
# (owner 2026-12-14 23:53, build.sh:1303), and the vendor gate below is still the gate that refuses.
# Not refusing is deliberate and time-boxed: until the clean-machine drill (BUILD_AND_INSTALL.md section 8) has
# run once, doctor prints and never decides (acting architect, 2026-12-15 22:58); after that, making it refuse
# is a separate decision, not a tidy-up.
if [ -f "$project_root/tools/doctor" ]; then
    _doctor_out=$(mktemp "${GOR_TMP_ROOT:-${TMPDIR:-/tmp}}/gor-doctor.XXXXXX") || _doctor_out=/dev/null
    _doctor_rc=0
    /usr/bin/python3 "$project_root/tools/doctor" --root "$project_root" >"$_doctor_out" 2>&1 || _doctor_rc=$?
    cp -p "$_doctor_out" "$project_root/.gor-doctor-last.txt" 2>/dev/null || true
    _doctor_sum=$(sed -n 's/^doctor: rows=/rows=/p' "$_doctor_out" | tail -1)
    echo "      doctor: ${_doctor_sum:-no summary line} (exit $_doctor_rc; every row in .gor-doctor-last.txt)"
    if [ "$_doctor_rc" -ne 0 ]; then
        { grep -E '^(MISMATCH|MISSING) ' "$_doctor_out" | head -8 | sed 's/^/      doctor /' >&2; } || true
    fi
    rm -f "$_doctor_out"
else
    echo "      doctor: tools/doctor is not in this tree; the vendor and toolchain description was not checked"
fi

# 176g: validate/stage/repair vendor before cleaning, compiling, or app swap.
# A gate failure preserves vendor/app bytes; full inventory stays in project.
# Block dia-20261207-1545 D(c): skip the whole gate (tree inventory, closure audit) when its inputs are byte-for-byte what the last passing
# gate saw: every vendor file's path, size and mtime, build.sh itself (the gate's code), and no staged chromium. Key written only after a pass.
gor_vendor_gate_key_file="$project_root/.gor-vendor-gate.key"
gor_vendor_gate_key=$({ find "$project_root/Resources/vendor" -type f -exec stat -f '%N %z %m' {} + 2>/dev/null | LC_ALL=C sort; shasum -a 256 "$project_root/build.sh"; } | shasum -a 256 | cut -d' ' -f1)
if [ "$chromium_stage_active" != true ] && [ -n "$gor_vendor_gate_key" ] && [ "$(cat "$gor_vendor_gate_key_file" 2>/dev/null)" = "$gor_vendor_gate_key" ]; then
    echo "      skipped vendor gate (chromium/ffmpeg inventory): inputs unchanged"
else
    gor_vendor_gate || exit 1
    if [ "$chromium_stage_active" != true ] && [ -n "$gor_vendor_gate_key" ]; then printf '%s\n' "$gor_vendor_gate_key" > "$gor_vendor_gate_key_file" 2>/dev/null || true; fi
fi

# ── cleaning (block 174 item 3: the running app is NOT stopped here) ─────────
next_step; echo "cleaning..."
build_uid=$(id -u)
# Block dia-20261207-1545 D(a): .build is cleaned only when Package.swift, the Swift toolchain or a vendor lock changed since the last build
# (key stored in .build/.gor-clean-key; no stored key means record it, never a first-time clean). An explicit --clean still cleans.
# BB6 (block 2487, the owner's "a changed vendor output must invalidate the app build"): the two built vendor
# outputs and the manifest that names their expected bytes are part of this key, so a rebuilt mus2 or
# whisper-live cannot stay a silent cache hit.
# Owner 2026-12-19: an update must not start cold. Packages/gorav/source-lock.json is OUT of the key on
# purpose: it moves with every gorav vendor delivery, and a moved pin is a source change that SwiftPM's
# own dependency graph already rebuilds exactly - putting it here threw away the whole cache, so every
# gorav file recompiled because one pin line moved. The key keeps what really changes the build plan:
# Package.swift, the toolchain, the provider lock (compile flags) and the two built vendor outputs.
gor_clean_key() { { cat "$project_root/Package.swift"; /usr/bin/swift --version 2>&1 || swift --version 2>&1; cat "$project_root/ffmpeg-provider.lock" 2>/dev/null; cat "$project_root/architecture/vendor-manifest.tsv" 2>/dev/null; for _b in Resources/vendor/mus2/mus2 Resources/vendor/whisper/whisper-live; do shasum -a 256 "$project_root/$_b" 2>/dev/null; done; } | shasum -a 256 | cut -d' ' -f1; }
gor_clean_key_file="$project_root/.build/.gor-clean-key"
gor_clean_key_now=$(gor_clean_key)
gor_clean_key_old=$(cat "$gor_clean_key_file" 2>/dev/null || true)
# The build cache state is printed before anything decides about it, so a cold build can never again be
# argued about from the outside: present/absent, key match, and the size it already holds.
_bc_size=absent
if [ -d "$project_root/.build" ]; then _bc_size=$(du -sh "$project_root/.build" 2>/dev/null | awk '{print $1}' || true); fi
_bc_key=absent
[ -n "$gor_clean_key_old" ] && _bc_key=$([ "$gor_clean_key_old" = "$gor_clean_key_now" ] && echo match || echo changed)
echo "build cache: scratch=$project_root/.build state=$_bc_size clean-key=$_bc_key"
if [ -n "$gor_clean_key_old" ] && [ "$gor_clean_key_old" != "$gor_clean_key_now" ] && [ -d "$project_root/.build" ]; then
    echo "      clean: Package.swift, toolchain or vendor lock changed since the last build"
    clean_build=true
fi
if [ "$clean_build" = true ]; then
    rm -rf "$project_root/.build"
fi
mkdir -p "$project_root/.build" 2>/dev/null && printf '%s\n' "$gor_clean_key_now" > "$gor_clean_key_file" 2>/dev/null || true
# Only the stage app is reset at start; the installed app is untouched.
rm -rf "$stage_app"

# Compile before installing capture; failure is explicit, never silently raw.
# ── gor-log-writer build cache (174 cache direction; prep r1) ─────────────────
# Provenance: PERFORMANCE CACHE, NOT a security boundary. A cache-internal
# failure NEVER fails the build and NEVER weakens an existing gate; every
# failure logs a reason and falls back to the plain path. Growth UNBOUNDED
# (one dir per distinct key); cleanup is owner-only; no entry is ever deleted
# or replaced (the only removal anywhere is rmdir of this run's own empty .pub-* scratch). Exclusive publication: mkdir <keydir> is the atomic claim; no
# dir-over-dir mv (no nesting); hit contract needs payload AND meta, so a
# partial publish always validates false and is neither used nor modified.
gor_cache_root="$project_root/.gor-cache/gor-log-writer"

gor_cache_key() { # $1 = materialized main.swift (written once, read once here)
    local src="$1"
    {
      printf 'src=%s\n' "$(shasum -a 256 "$src" | awk '{print $1}')"
      printf 'swiftc_path=%s\n' "$(xcrun -f swiftc 2>/dev/null || echo unresolved)"
      printf 'swiftc_ver=%s\n' "$(xcrun swiftc --version 2>&1 || echo unresolved)"
      printf 'sdk_path=%s\n' "$(xcrun --sdk macosx --show-sdk-path 2>/dev/null || echo unresolved)"
      printf 'sdk_ver=%s\n' "$(xcrun --sdk macosx --show-sdk-version 2>/dev/null || echo unresolved)"
      printf 'developer_dir=%s\n' "${DEVELOPER_DIR-unset}"
      printf 'sdkroot=%s\n' "${SDKROOT-unset}"
      printf 'deployment_target=%s\n' "${MACOSX_DEPLOYMENT_TARGET-unset}"
      printf 'xcode_select=%s\n' "$(xcode-select -p 2>/dev/null || echo unresolved)"
      printf 'arch=%s\n' "$(uname -m)"
      printf 'argv=%s\n' 'xcrun swiftc <src> -o <out>'
      printf 'sign=%s\n' 'codesign --force --sign -'
    } | shasum -a 256 | awk '{print $1}'
}

gor_cache_parent_ok() { # every level, before any mkdir; symlink/perms guarded
    local d
    for d in "$project_root/.gor-cache" "$gor_cache_root"; do
        if [ -L "$d" ]; then echo "[GOR] log writer cache: parent symlink $d" >&2; return 1; fi
        if [ -e "$d" ]; then
            [ -d "$d" ] || { echo "[GOR] log writer cache: parent not a dir $d" >&2; return 1; }
        else
            mkdir "$d" 2>/dev/null || { echo "[GOR] log writer cache: mkdir failed $d" >&2; return 1; }
            { [ -d "$d" ] && [ ! -L "$d" ]; } || { echo "[GOR] log writer cache: post-mkdir invalid $d" >&2; return 1; }
        fi
        [ $(( 0$(stat -f %Lp "$d") & 022 )) -eq 0 ] || { echo "[GOR] log writer cache: permissive parent $d" >&2; return 1; }
    done
}

gor_cache_contained() { # $1 = file; literal byte prefix, no case folding
    local rp_base rp_f
    rp_base=$(cd "$gor_cache_root" 2>/dev/null && pwd -P) || return 1
    rp_f=$(cd "$(dirname "$1")" 2>/dev/null && pwd -P)/$(basename "$1") || return 1
    case "$rp_f" in "$rp_base"/*) return 0 ;; *) return 1 ;; esac
}

gor_cache_hit_valid() { # $1 = keydir, $2 = key; prints miss reason or nothing
    local bin="$1/gor-log-writer" meta="$1/meta"
    { [ -f "$bin" ] && [ ! -L "$bin" ]; } || { echo 'no-entry'; return 1; }
    { [ -f "$meta" ] && [ ! -L "$meta" ] && grep -q "^key=$2\$" "$meta"; } || { echo 'meta'; return 1; }
    [ "$(stat -f %u "$bin")" = "$EUID" ] || { echo 'owner'; return 1; }
    [ $(( 0$(stat -f %Lp "$bin") & 022 )) -eq 0 ] || { echo 'perms'; return 1; }
    gor_cache_contained "$bin" || { echo 'containment'; return 1; }
    codesign --verify --strict "$bin" 2>/dev/null || { echo 'codesign'; return 1; }
    return 0
}

gor_cache_publish() { # $1 = keydir (absent), $2 = built binary, $3 = key
    local pub
    mkdir "$1" 2>/dev/null || return 1   # exclusive claim; an existing dir is never ours
    pub=$(mktemp -d "$gor_cache_root/.pub-XXXXXX") || return 1   # same volume: atomic mv
    cp "$2" "$pub/gor-log-writer" 2>/dev/null || return 1
    codesign --verify --strict "$pub/gor-log-writer" 2>/dev/null || return 1
    mv "$pub/gor-log-writer" "$1/gor-log-writer" 2>/dev/null || return 1
    printf 'key=%s\npublished=%s\n' "$3" "$(date +%s)" > "$1/meta" 2>/dev/null || return 1
    rmdir "$pub" 2>/dev/null || true   # scratch created by THIS run; retained cache entries are never deleted
}

gor_mark writer-start
log_writer_dir=$(mktemp -d "$GOR_TMP_ROOT/log-writer.XXXXXX")
log_writer="$log_writer_dir/gor-log-writer"
log_writer_enabled=false
# Writer source is embedded here on purpose: it has top-level code, so it must
# never sit as a .swift file inside Sources/gor (SwiftPM would reject it).
cat > "$log_writer_dir/main.swift" <<'GOR_LOG_WRITER_EOF'
// Standalone line writer shared by build.sh and the app. No privileged tools.
import Foundation
import Darwin
import IOKit

private let args = CommandLine.arguments
private func value(_ key: String, _ fallback: String) -> String {
    guard let i = args.firstIndex(of: key), i + 1 < args.count else { return fallback }
    return args[i + 1]
}
private let timestampEnabled = value("--timestamp", "true") == "true"
private let cpuEnabled = value("--cpu-info", "true") == "true"
private let echoEnabled = !args.contains("--quiet")
private let destination = value("--output", "/tmp/gor_direct.log")
private let output = open(destination, O_RDWR | O_CREAT | O_APPEND | O_NOFOLLOW, 0o600)
guard output >= 0 else { exit(1) }
private let sampleLock = NSLock()
private var sampledAt: UInt64 = 0
private var cpuPercent: Double?
private var cpuTemperature: Double?
private var previousTicks: [UInt32]?
private let hostPort = mach_host_self()
private let clock = ISO8601DateFormatter()
clock.formatOptions = [.withInternetDateTime, .withFractionalSeconds]

// Private HID API is optional. Missing symbols/sensors never become zero C.
private final class CPUThermometer {
    typealias Create = @convention(c) (CFAllocator?) -> Unmanaged<CFTypeRef>?
    typealias Match = @convention(c) (CFTypeRef, CFDictionary) -> Int32
    typealias Services = @convention(c) (CFTypeRef) -> Unmanaged<CFArray>?
    typealias Property = @convention(c) (CFTypeRef, CFString) -> Unmanaged<CFTypeRef>?
    typealias Event = @convention(c) (CFTypeRef, Int64, Int32, Int64) -> Unmanaged<CFTypeRef>?
    typealias FloatValue = @convention(c) (CFTypeRef, Int32) -> Double
    var lastMax = 0.0; private let library = dlopen("/System/Library/Frameworks/IOKit.framework/IOKit", RTLD_LAZY)
    private func symbol<T>(_ name: String, _ type: T.Type) -> T? {
        guard let library, let address = dlsym(library, name) else { return nil }
        return unsafeBitCast(address, to: type)
    }
    func read() -> Double? {
        guard let create = symbol("IOHIDEventSystemClientCreate", Create.self),
              let match = symbol("IOHIDEventSystemClientSetMatching", Match.self),
              let services = symbol("IOHIDEventSystemClientCopyServices", Services.self),
              let property = symbol("IOHIDServiceClientCopyProperty", Property.self),
              let event = symbol("IOHIDServiceClientCopyEvent", Event.self),
              let floatValue = symbol("IOHIDEventGetFloatValue", FloatValue.self),
              let client = create(nil)?.takeRetainedValue() else { return nil }
        _ = match(client, ["PrimaryUsagePage": 0xff00, "PrimaryUsage": 5] as CFDictionary)
        guard let list = services(client)?.takeRetainedValue() else { return nil }
        var temperatures = [Double]()
        for service in list as [AnyObject] {
            guard let product = property(service, "Product" as CFString)?.takeRetainedValue() as? String,
                  product.hasPrefix("eACC MTR Temp Sensor") || product.hasPrefix("pACC MTR Temp Sensor"),
                  let reading = event(service, 15, 0, 0)?.takeRetainedValue() else { continue }
            let degrees = floatValue(reading, 15 << 16)
            if degrees.isFinite && degrees > 0 && degrees < 150 { temperatures.append(degrees) }
        }
        lastMax = temperatures.max() ?? 0; return temperatures.isEmpty ? nil : temperatures.reduce(0, +) / Double(temperatures.count)
    }
}
private let thermometer = CPUThermometer()
private let timer = DispatchSource.makeTimerSource(queue: DispatchQueue(label: "gor.log.sample", qos: .utility))
if cpuEnabled {
    timer.schedule(deadline: .now(), repeating: 1)
    timer.setEventHandler {
        var info = host_cpu_load_info()
        var count = mach_msg_type_number_t(MemoryLayout<host_cpu_load_info>.size / MemoryLayout<integer_t>.size)
        let status = withUnsafeMutablePointer(to: &info) { pointer in
            pointer.withMemoryRebound(to: integer_t.self, capacity: Int(count)) {
                host_statistics(hostPort, HOST_CPU_LOAD_INFO, $0, &count)
            }
        }
        var percent: Double?
        if status == KERN_SUCCESS {
            let ticks = [info.cpu_ticks.0, info.cpu_ticks.1, info.cpu_ticks.2, info.cpu_ticks.3]
            if let previous = previousTicks {
                let deltas = zip(ticks, previous).map { UInt64($0.0 &- $0.1) }
                let total = deltas.reduce(0, +)
                if total > 0 { percent = 100 * Double(total - deltas[Int(CPU_STATE_IDLE)]) / Double(total) }
            }
            previousTicks = ticks
        }
        let temperature = thermometer.read()
        sampleLock.lock()
        cpuPercent = percent
        cpuTemperature = temperature
        sampledAt = DispatchTime.now().uptimeNanoseconds
        sampleLock.unlock()
    }
    timer.resume()
}
private func number(_ value: Double?) -> String {
    value.map { String(format: "%.1f", $0) } ?? "unavailable"
}
private func writeAll(_ fd: Int32, _ bytes: Data) -> Bool {
    bytes.withUnsafeBytes { raw in
        guard let base = raw.baseAddress else { return true }
        var offset = 0
        while offset < bytes.count {
            let n = Darwin.write(fd, base.advanced(by: offset), bytes.count - offset)
            if n < 0 && errno == EINTR { continue }
            guard n > 0 else { return false }
            offset += n
        }
        return true
    }
}
private func emit(_ body: Data, partial: Bool = false) {
    var fields = [String]()
    if timestampEnabled { fields.append("ts=" + clock.string(from: Date())) }
    if cpuEnabled {
        sampleLock.lock()
        let age = sampledAt == 0 ? nil : Double(DispatchTime.now().uptimeNanoseconds - sampledAt) / 1e9
        let fresh = age.map { $0 <= 3 } ?? false
        let cpu = fresh ? cpuPercent : nil
        let temperature = fresh ? cpuTemperature : nil
        sampleLock.unlock()
        fields += ["cpu_system_pct=" + number(cpu), "cpu_temp_c=" + number(temperature), "cpu_temp_max_c=" + number(temperature == nil ? nil : thermometer.lastMax),
                   "sample_age_s=" + number(age), "temp_source=hid_cpu_average"]
    }
    var row = Data((fields.isEmpty ? "" : "[" + fields.joined(separator: " ") + "] ").utf8)
    row.append(body)
    if !partial { row.append(10) }
    // Build compiler capture and runtime writers can append concurrently.
    // Serialize the complete record, including any short-write retries.
    guard flock(output, LOCK_EX) == 0 else { exit(1) }
    let cap=10*1024*1024; var st=stat(); guard fstat(output,&st)==0 else {_ = flock(output,LOCK_UN);exit(1)}
    let written = st.st_size+off_t(row.count)>off_t(cap) || writeAll(output,row) //195w W4: cap same file; no .prev rotation
    _ = flock(output, LOCK_UN)
    if !written { exit(1) }
    if echoEnabled { _ = writeAll(STDOUT_FILENO, row) }
}
var pending = Data()
var buffer = [UInt8](repeating: 0, count: 8192)
while true {
    let count = Darwin.read(STDIN_FILENO, &buffer, buffer.count)
    if count < 0 && errno == EINTR { continue }
    if count <= 0 { break }
    pending.append(contentsOf: buffer.prefix(count))
    while let newline = pending.firstIndex(of: 10) {
        emit(Data(pending[..<newline]))
        pending.removeSubrange(...newline)
    }
    // Bound unbroken binary/no-newline output, retaining bytes as partial fragments.
    if pending.count >= 1_048_576 { emit(pending, partial: true); pending.removeAll(keepingCapacity: true) }
}
if !pending.isEmpty { emit(pending, partial: true) }
mach_port_deallocate(mach_task_self_, hostPort)
close(output)
GOR_LOG_WRITER_EOF
writer_key=$(gor_cache_key "$log_writer_dir/main.swift" 2>/dev/null || echo none)
if [ "$writer_key" != none ] && gor_cache_parent_ok; then
    # set -e (L2): the miss rc=1 branches explicitly in the if condition; no
    # failure suppression. $cache_miss_reason carries the diagnostic on miss.
    if cache_miss_reason=$(gor_cache_hit_valid "$gor_cache_root/$writer_key" "$writer_key"); then
        log_writer="$gor_cache_root/$writer_key/gor-log-writer"
        log_writer_enabled=true
        echo "[GOR] log writer cache hit"
    else
        echo "[GOR] log writer cache miss: $cache_miss_reason (entry retained)"
    fi
fi
if [ "$log_writer_enabled" != true ]; then
    if xcrun swiftc "$log_writer_dir/main.swift" -o "$log_writer"; then
        echo "[GOR] signing log writer"
        if codesign --force --sign - "$log_writer"; then
            echo "[GOR] log writer signature ready"
            log_writer_enabled=true
            # Best-effort publish. Publish failure never disables the writer and
            # never fails the build.
            if [ "$writer_key" != none ] && gor_cache_parent_ok; then
                if [ -e "$gor_cache_root/$writer_key" ]; then
                    echo "[GOR] log writer cache publish skipped: key exists"
                else
                    gor_cache_publish "$gor_cache_root/$writer_key" "$log_writer" "$writer_key"                         || echo "[GOR] log writer cache publish failed (run continues uncached)"
                fi
            fi
        else
            echo "[GOR] log writer signing failed: raw log, no timestamp/cpu"
        fi
    else
        echo "[GOR] log writer compile failed: raw log, no timestamp/cpu"
    fi
fi
gor_mark writer-end

unset GOR_LOG_SESSION_DIR #195w W4: original shared raw paths
GOR_LOG_SESSION_DIR=/tmp
# The direct log is a diagnostic, never a precondition: an update must not fail because a log file
# could not be opened. The name is fixed and /tmp is shared, so a file another account left behind
# (root, an earlier runner user, the owner's own run) cannot be truncated by this one, and under
# `set -e` the failed redirect ended the whole update: e2e 48911790697 printed "line 4047:
# /tmp/gor_direct.log: Permission denied" with every gate green before it. Pick a path this user can
# actually append to, say so once on the console, and carry on.
GOR_DIRECT_LOG="$GOR_LOG_SESSION_DIR/gor_direct.log"
gor_direct_log_open() {
    local candidate
    for candidate in "$GOR_DIRECT_LOG" "${TMPDIR:-/tmp}/gor_direct.$(id -u).log" "$project_root/.gor-logs/gor_direct.log"; do
        mkdir -p "$(dirname "$candidate")" 2>/dev/null || true
        if ( : >> "$candidate" ) 2>/dev/null; then
            if [ "$candidate" != "$GOR_DIRECT_LOG" ]; then
                echo "[GOR] direct log not writable at $GOR_DIRECT_LOG; writing $candidate instead" >&2
            fi
            GOR_DIRECT_LOG="$candidate"; return 0
        fi
    done
    echo "[GOR] direct log: no writable path (tried $GOR_DIRECT_LOG, ${TMPDIR:-/tmp} and $project_root/.gor-logs); continuing without a direct log" >&2
    GOR_DIRECT_LOG=/dev/null; return 0
}
gor_direct_log_open
append_direct_log() {
    # Compiler output bypasses the normal stdout filter. Feed the same full
    # record to the sole separate-log writer, never a second file writer.
    if [ "$separate_build_log" = true ]; then cat "$1" >&5; fi
    if [ "$log_writer_enabled" = true ]; then
        "$log_writer" --quiet --timestamp "$log_timestamp" --cpu-info "$log_cpu_info" --output "$GOR_DIRECT_LOG" < "$1"
    else
        cat "$1" >> "$GOR_DIRECT_LOG"
    fi
}
# Capture all build output in the direct log regardless of launch/log mode.
# AppDelegate appends its runtime output to this same file after launch.
# Identity is the FIRST line of gor_direct.log: re-derived now from git objects and the
# installed bytes. Unverified is written as such; it never blocks a non-update build.
{ /usr/bin/python3 "$project_root/tools/gor_provenance.py" identity-line "$(gor_sidecar)" "$project_root" 2>/dev/null \
    || echo '[GOR-IDENTITY] v1 verification=unverified reason=identity_tool_failed build=unknown'; } > "$GOR_DIRECT_LOG"
gor_mark handover
exec 3>&1
if [ "$log_writer_enabled" = true ]; then
    exec > >("$log_writer" --timestamp "$log_timestamp" --cpu-info "$log_cpu_info" --output "$GOR_DIRECT_LOG" >&3) 2>&1
else
    exec > >(tee -a "$GOR_DIRECT_LOG" >&3) 2>&1
fi
for m in "${gor_phase_marks[@]}"; do echo "[GOR-t] $m"; done

# One EXIT cleanup owns scratch files and this build's log viewer.
# Dock launches write the same log, so never leave a tail attached to this tty.
whisper_build_log=""
temporary_build_log=""
source_snapshot=""
exclude_file=""
manifest_tmp=""
metadata_tmp=""
TAILPID=""
stop_log_viewer() {
    if [ -n "$TAILPID" ]; then
        kill "$TAILPID" 2>/dev/null || true
        # Viewer has no state to save. KILL also covers an exit-before-exec
        # race where its background shell has not reset inherited traps yet.
        kill -KILL "$TAILPID" 2>/dev/null || true
        wait "$TAILPID" 2>/dev/null || true
        TAILPID=""
    fi
}
cleanup_build_run() {
    stop_log_viewer
    if [ -n "$separate_log_dir" ]; then rm -rf "$separate_log_dir" || true; fi
    rm -rf "$log_writer_dir"
    local scratch
    for scratch in "$whisper_build_log" "$temporary_build_log" \
        "$exclude_file" "$manifest_tmp" "$metadata_tmp" "$source_snapshot"; do
        if [ -n "$scratch" ]; then rm -f "$scratch" || true; fi
    done
    gor_release_build_lock
    gor_cleanup_snapshot
}
if [ "${update_mode:-false}" = true ]; then
    trap 'gor_update_exit_trap "$?"' EXIT
else
    trap cleanup_build_run EXIT
fi
trap 'exit 130' INT
trap 'exit 143' TERM

# ── paths ─────────────────────────────────────────────────────────────────────
bundle_id="com.gokcebalkan.gor"
# project_root is already fixed and locked before any shared side effects.
icon_source="$project_root/Resources/icon/_icon.png"

build_dir="$project_root/.build"
debug_bin=""  # Resolved from SwiftPM after a successful product build.

# ── whisper-live (optional) ────────────────────────────────────────────────────
if [ "$build_whisper" = true ]; then
    next_step whisper-live; echo "building whisper-live..."
    if [ ! -d "$whisper_src_dir" ]; then
        echo "      ✗ whisper_src_dir not found: $whisper_src_dir"
        echo "        (edit whisper_src_dir near the top of this script if it moved)"
        exit 1
    fi
    whisper_build_log=$(mktemp "$GOR_TMP_ROOT/whisper-build.XXXXXX")
    # BB6: the configure step was missing from this tree - only `cmake --build` was here - so a machine without an
    # already-configured build directory could never produce whisper-live, and the clean-machine drill would have
    # stopped here. Configure once into build/; a build/ that already carries a CMakeCache.txt is left alone, so the
    # incremental path (about a second when nothing changed) is unchanged. NOT_RUN on a Mac as of 2026-12-16.
    if [ ! -f "$whisper_src_dir/build/CMakeCache.txt" ]; then
        if ! (cd "$whisper_src_dir" && cmake -S . -B build -DCMAKE_BUILD_TYPE=Release -DWHISPER_BUILD_EXAMPLES=ON) \
            > "$whisper_build_log" 2>&1; then
            append_direct_log "$whisper_build_log"
            echo "      ✗ whisper-live configure failed - see $GOR_DIRECT_LOG"
            exit 1
        fi
    fi
    if ! (cd "$whisper_src_dir" && cmake --build build --target whisper-live) \
        > "$whisper_build_log" 2>&1; then
        append_direct_log "$whisper_build_log"
        echo "      ✗ whisper-live build failed - see $GOR_DIRECT_LOG"
        exit 1
    fi
    append_direct_log "$whisper_build_log"
    whisper_bin="$whisper_src_dir/build/bin/whisper-live"
    whisper_dest="$project_root/Resources/vendor/whisper/whisper-live"
    if [ ! -f "$whisper_bin" ]; then
        echo "      ✗ build reported success but binary missing: $whisper_bin"
        exit 1
    fi
    cp "$whisper_bin" "$whisper_dest"
    # Card 55: the payload carried the executable alone. Its six dependencies are
    # @rpath references and its only LC_RPATH was the absolute build directory, so
    # it ran on the machine that built it and nowhere else. Copy the libraries the
    # same build produced beside it and make every reference loader-relative.
    whisper_bin_dir="$whisper_src_dir/build/bin"
    whisper_dir="$project_root/Resources/vendor/whisper"
    whisper_libs=0
    for src_lib in "$whisper_bin_dir"/libwhisper*.dylib "$whisper_bin_dir"/libggml*.dylib; do
        [ -f "$src_lib" ] || continue
        lib_name=$(basename "$src_lib")
        lib_dest="$whisper_dir/$lib_name"
        cp "$src_lib" "$lib_dest"
        install_name_tool -id "@loader_path/$lib_name" "$lib_dest" \
            || { echo "      ✗ install_name_tool -id failed: $lib_name" >&2; exit 1; }
        # A library that reaches its siblings through @rpath would still depend on
        # a path outside the payload; point every dependency at the payload.
        for dep in $(otool -L "$lib_dest" | tail -n +2 | awk '{print $1}'); do
            case "$dep" in
                @rpath/*) install_name_tool -change "$dep" "@loader_path/${dep#@rpath/}" "$lib_dest" \
                              || { echo "      ✗ install_name_tool -change failed: $lib_name $dep" >&2; exit 1; } ;;
            esac
        done
        whisper_libs=$((whisper_libs+1))
    done
    # The executable: drop every absolute LC_RPATH the build recorded, add the one
    # that means "beside me".
    whisper_rpaths=$(otool -l "$whisper_dest" | awk '/LC_RPATH/{f=1} f&&/path /{print $2; f=0}')
    for rpath in $whisper_rpaths; do
        case "$rpath" in
            @loader_path*) ;;
            *) install_name_tool -delete_rpath "$rpath" "$whisper_dest" \
                   || { echo "      ✗ install_name_tool -delete_rpath failed: $rpath" >&2; exit 1; } ;;
        esac
    done
    # rpaths come back one per line, so flatten before the membership test: a
    # multi-line list would otherwise never match the wrapped pattern.
    whisper_rpaths_flat=$(printf '%s\n' "$whisper_rpaths" | tr '\n' ' ')
    case " $whisper_rpaths_flat " in
        *" @loader_path "*) ;;
        *) install_name_tool -add_rpath "@loader_path" "$whisper_dest" \
               || { echo "      ✗ install_name_tool -add_rpath @loader_path failed" >&2; exit 1; } ;;
    esac
    # The payload proves itself here, not in a later probe: an absolute path left in
    # the executable or in any library fails this build, and a payload with no
    # libraries beside it is refused rather than quietly shipped executable-only.
    if [ "$whisper_libs" -eq 0 ]; then
        echo "      ✗ no libwhisper/libggml dylibs in $whisper_bin_dir: the payload would be executable-only again" >&2
        exit 1
    fi
    whisper_abs=$( { otool -L "$whisper_dest"; otool -l "$whisper_dest" | awk '/LC_RPATH/{f=1} f&&/path /{print $2; f=0}';
                      for d in "$whisper_dir"/libwhisper*.dylib "$whisper_dir"/libggml*.dylib; do [ -f "$d" ] && otool -L "$d"; done; } \
                    | grep -E '^[[:space:]]*/' || true )
    if [ -n "$whisper_abs" ]; then
        echo "      ✗ whisper payload still carries absolute paths:" >&2
        printf '%s\n' "$whisper_abs" | sed 's/^/        /' >&2
        exit 1
    fi
    echo "      done → $whisper_dest (+$whisper_libs dylibs, loader-relative)"
fi

# Files the delivered tree no longer has (merged, moved or dropped) are moved out of the build into .gor-backups, never deleted: a stale Swift file defines its types twice, and a stale test or tool file is an inventory row the record does not list, which the architecture scanner reports as unreviewed in every later run.
[ -f "$project_root/tools/gor_stale_sources.py" ] && { /usr/bin/python3 "$project_root/tools/gor_stale_sources.py" "$project_root" || true; }
# The shipped mpv is not version-pinned (docs/VENDOR.md) and Resources/vendor/mpv/mpv.conf line 67 sets
# sub-line-spacing=-15, an option that only exists from mpv 0.40.0: below that floor mpv does not know the
# option, logs "Error parsing option" and the value never reaches libass, so the line dies silently. Warn,
# never block: one line on the build log, and the build continues.
# The gate is -f, not -x: a pushed file that lost its exec bit must still run this step, so the empty
# --version output becomes the visible "unreadable" line instead of a silently skipped check.
# A tree without the vendor binary gets one line too, never silence: the absent branch hangs off the -f
# chain with || echo, so it can only print when a gate falls, and it covers a missing probe tool as well.
[ -f "$project_root/Resources/vendor/mpv/bin/mpv" ] && [ -f "$project_root/tools/gor_mpv_version.py" ] && { mpv_version_line=$("$project_root/Resources/vendor/mpv/bin/mpv" --version 2>/dev/null | head -1); /usr/bin/python3 "$project_root/tools/gor_mpv_version.py" "$mpv_version_line" || true; } || echo "vendor mpv absent at $project_root/Resources/vendor/mpv/bin/mpv (or tools/gor_mpv_version.py missing): version not checked"
# Static x264/x265 export provider: built once on this Mac by tools/ensure-export-provider.sh (first run about 6-10 minutes, capped at 20 minutes and 2500 MB, then instant). A set GOR_EXPORT_PREFIX wins. A failure prints what failed and the app builds without the provider.
# The gate is -f, not -x: the script is invoked through /bin/bash, so a missing exec bit on the pushed file never silently skips the provider.
if [ -z "${GOR_EXPORT_PREFIX:-}" ] && [ -f "$project_root/tools/ensure-export-provider.sh" ]; then
    echo "      export provider: first build takes about 6-10 minutes (hard stop at 20 minutes), later updates reuse it"
    gor_provider_env="$(/usr/bin/python3 "$project_root/tools/gor_step.py" "export provider build" /bin/bash "$project_root/tools/ensure-export-provider.sh" "$project_root" || true)"
    [ -z "$gor_provider_env" ] || eval "$gor_provider_env"
fi
# The product artifact records whether the app carries the export provider. An artifact built without it
# would install an app that cannot export, so the gate refuses that artifact and the build path runs
# instead: a difference the owner would notice is never shipped silently by this route.
if [ -n "${GOR_EXPORT_PREFIX:-}" ]; then gor_export_provider=true; else gor_export_provider=false; fi
echo "      export provider: $gor_export_provider"
# ── source backup before the swift build (block 174) ─────────────────────────
if [ ! -d "$mirror_dir" ]; then
    gor_mirror_init
fi
gor_mark mirror-diff-start
gor_mirror_diff
gor_backup_write
gor_mark backup-end

# GOR_SOURCE_SNAPSHOT_BEGIN
source_snapshot=$(mktemp "$GOR_TMP_ROOT/source-snapshot.XXXXXX")
/usr/bin/python3 "$project_root/tools/gor_provenance.py" snapshot "$project_root" "$source_snapshot" || { echo 'source snapshot refused (non-regular or missing build input); no build' >&2; exit 1; }
echo "      source snapshot sha256: $(shasum -a 256 "$source_snapshot" | cut -d ' ' -f1)"
# GOR_SOURCE_SNAPSHOT_END

# Architecture is an independent assessment. Failure is never relabeled as a
# passing compile/test result, and a stale assessment cannot qualify this run.
architecture_status=NOT_RUN
architecture_rc=0
printf '%s\n' '{"schema":1,"assessment":"NOT_RUN","graph":"NOT_RUN"}' > "$project_root/.gor-architecture-status.json"
if [ "${update_mode:-false}" = true ] && [ "${GOR_UPDATE_ARCH_GATE:-0}" != 1 ]; then
    # Block 2468 G1 (architect 02:40): the assessment refuses nothing on the install path and is red on every
    # tree (its unmapped count describes the disk, not the delivery), for about 50 s of the owner's run. It is
    # named as not run, never silently passed: bash build.sh --update --arch-gate runs it for one run.
    architecture_rc=2
    echo 'ARCHITECTURE NOT_RUN: the install path does not run the assessment (bash build.sh --update --arch-gate runs it)' | tee "$project_root/.gor-architecture-last.txt"
elif [ -f "$project_root/scripts/arch_check.py" ]; then
    /usr/bin/python3 "$project_root/scripts/arch_check.py" --root "$project_root" --report --status-file "$project_root/.gor-architecture-status.json" > "$project_root/.gor-architecture-last.txt" 2>&1 || architecture_rc=$?
    cat "$project_root/.gor-architecture-last.txt"
    architecture_status=$(/usr/bin/python3 - "$project_root/.gor-architecture-status.json" "$architecture_rc" <<'GOR_ARCHITECTURE_STATUS'
import json,sys
try:
    state=json.load(open(sys.argv[1]))
    status=state.get('assessment')
    if state.get('graph')!='PASS':status='NOT_RUN'
    if status not in {'PASS','FAIL'}:status='NOT_RUN'
    if status=='PASS' and int(sys.argv[2])!=0:status='NOT_RUN'
    print(status)
except (OSError,ValueError,TypeError):print('NOT_RUN')
GOR_ARCHITECTURE_STATUS
    ) || architecture_status=NOT_RUN
else
    architecture_rc=2
    echo 'ARCHITECTURE NOT_RUN: scanner asset missing; this build cannot be called clean' | tee "$project_root/.gor-architecture-last.txt"
fi
if [ "$architecture_status" = PASS ]; then
    architecture_qualification=SELECTED_CHECKS_ONLY
elif [ "${update_mode:-false}" = true ] && [ "${GOR_UPDATE_ARCH_GATE:-0}" != 1 ]; then
    # The install path does not run the assessment at all (the block above), so this receipt has to say
    # which INCOMPLETE it is: the gate was not run on this path, not that the install failed. The bare
    # word made two different states read the same, and "INCOMPLETE" next to "install did not succeed"
    # in one log is what made the 2026-12-16 04:08 run look like a failed install.
    architecture_qualification='INCOMPLETE (arch gate not run on the install path)'
else
    architecture_qualification=INCOMPLETE
fi
echo "ARCHITECTURE assessment=$architecture_status rc=$architecture_rc; compile/install/lifecycle are separate; qualification=$architecture_qualification"
# ── swift build — touches the stage app only on success ──────────────────────
# ── build-free path (owner 2026-12-17 10:23; store lookup and commit binding 2026-12-19) ───────────
# When CI has published the product, the install takes those exact bytes instead of compiling. The gate
# in tools/gor-artifact-verify.sh checks the zip, its sha256 sidecar and a MANIFEST that names the
# delivery commit, then places the bundle in the build's own stage directory; the signing-continuity,
# swap, hash and launch steps below install it exactly as they install a compiled bundle. Any doubt at
# all - no store entry for this tip, no sidecar, hash mismatch, commit mismatch, a writable store entry,
# a bad or unverifiable signature - leaves GOR_ARTIFACT_OK at 0 and the build below runs unchanged. The
# artifact route is never the reason an install cannot happen.
# The store sits on this Mac: the runner's user writes it (the same runner that already compiles gor for
# receipts), the owner's session only reads it, so "fetch" is reading the zip where it already is.
GOR_ARTIFACT_STORE="${GOR_ARTIFACT_STORE:-/Users/Shared/gor-artifacts}"
if [ -z "${GOR_ARTIFACT_DIR:-}" ] && [ -n "${GOR_EXPECTED_TIP:-}" ] && [ -d "$GOR_ARTIFACT_STORE/$GOR_EXPECTED_TIP" ]; then
    GOR_ARTIFACT_DIR="$GOR_ARTIFACT_STORE/$GOR_EXPECTED_TIP"
    echo "artifact: published for tip $(printf '%s' "$GOR_EXPECTED_TIP" | cut -c1-12) at $GOR_ARTIFACT_DIR"
fi
GOR_ARTIFACT_STAGE_APP="${GOR_ARTIFACT_STAGE_APP:-$stage_app}"
GOR_ARTIFACT_EXPECT_SHA="${GOR_ARTIFACT_EXPECT_SHA:-${GOR_EXPECTED_TIP:-}}"
export GOR_ARTIFACT_DIR GOR_ARTIFACT_STAGE_APP GOR_ARTIFACT_EXPECT_SHA
. "$project_root/tools/gor-artifact-verify.sh" 2>/dev/null || true
stage_begin artifact-verify
GOR_ARTIFACT_OK=0
if [ -n "${GOR_ARTIFACT_DIR:-}" ]; then
    if command -v gor_artifact_stage >/dev/null 2>&1 && gor_artifact_stage; then
        # The installed app resolves vendor and fonts from the sibling Resources directory at runtime, so a
        # tree without them would install an app that opens and then cannot play. That is not a reason to
        # fail the install: the staged bundle is dropped and the compile path runs, which fails on the same
        # missing directory with its own message.
        artifact_missing=""
        for _d in vendor fonts; do [ -d "$project_root/Resources/$_d" ] || artifact_missing="$_d"; done
        if [ -n "$artifact_missing" ]; then
            echo "artifact: Resources/$artifact_missing is missing in this tree; the published bundle is dropped and the build runs as before" >&2
            rm -rf "$GOR_ARTIFACT_STAGE_APP"
        else
            GOR_ARTIFACT_OK=1
            echo "artifact: verified; nothing is compiled on this path (commit $(printf '%s' "$GOR_ARTIFACT_EXPECT_SHA" | cut -c1-12))"
        fi
    else
        echo "artifact: not used for this run; the compile path below runs exactly as before"
    fi
fi
# The gate's own seconds, not the compile's: this stage used to stay open until signing, so a run that
# compiled with no artifact reported "STAGE artifact-verify secs=587" and the gate cost was unreadable
# (owner log 2026-12-19 19:00). Closed here, the number is the gate, and the stage sum stops counting
# the build twice (19:00 log: stages=1179s against total=619s).
stage_end
if [ "${GOR_ARTIFACT_OK:-0}" = 1 ]; then next_step; echo "installing the published artifact..."; else next_step; echo "building..."; fi
build_start=$(date +%s)
temporary_build_log=$(mktemp "$GOR_TMP_ROOT/swift-build.XXXXXX")
build_log="$temporary_build_log"
# block 174 item 4: pipefail; pass or fail comes from the exit status.
set -o pipefail
exec 6>&3
if [ "$separate_build_log" = true ]; then exec 6>&4; fi
swift_status=0
# Owner question 2026-12-19: 82 files changed and 243 recompiled with .build alive. Before the build the
# previous plan fingerprint is kept; after it, the inputs that differ are named. A missing probe file, a
# missing python or an unreadable plan leaves the build exactly as it was and never changes its status.
if [ "${GOR_ARTIFACT_OK:-0}" != 1 ] && [ -f "$project_root/tools/gor-build-plan.py" ]; then
    /usr/bin/python3 "$project_root/tools/gor-build-plan.py" save "$project_root" >/dev/null 2>&1 || true
fi
if [ "${GOR_ARTIFACT_OK:-0}" = 1 ]; then
    swift_status=0   # the verified artifact is the product; nothing is compiled here
else
/usr/bin/python3 "$project_root/tools/build-with-gorav-provider.py" --package-path "$project_root" --scratch-path "$build_dir" -c debug --product "$app_name" -Xswiftc -continue-building-after-errors > "$build_log" 2>&1 || swift_status=$?
fi
if [ "${GOR_ARTIFACT_OK:-0}" != 1 ] && [ -f "$project_root/tools/gor-build-plan.py" ]; then
    _plan_line=$(/usr/bin/python3 "$project_root/tools/gor-build-plan.py" diff "$project_root" 2>/dev/null || true)
    if [ -n "$_plan_line" ]; then printf '%s\n' "$_plan_line" >> "$build_log" || true; printf '%s\n' "$_plan_line" >&6 || true; fi
fi
append_direct_log "$build_log"
if [ "$show_warnings" = true ] || [ "$swift_status" -ne 0 ]; then
    cat "$build_log" >&6
else
    grep -E 'error:|Build complete|Build of product .* complete!' "$build_log" >&6 || true
fi
build_end=$(date +%s)
build_elapsed=$((build_end - build_start))
GOR_STAGE_SUM=$((GOR_STAGE_SUM + build_elapsed))
# How much of the tree actually recompiled. "Build complete" says nothing about that, and a warm build
# that still recompiles 216 files is exactly what this number is here to show.
_bc_files=$(grep -cE '^\[[0-9]+/[0-9]+\] Compiling ' "$build_log" 2>/dev/null || true)
echo "STAGE build secs=${build_elapsed} files=${_bc_files:-0}"
if [ "$swift_status" -ne 0 ]; then
    # Owner 2026-12-08 01:39: one run must list EVERY error, not one layer at a
    # time. The -Xswiftc -continue-building-after-errors flag above keeps each
    # module compiling past its first error; this summary then prints the count
    # and the file:line of every distinct error in the full log (deduped across
    # the per-target compile passes).
    /usr/bin/python3 - "$build_log" >&6 <<'GOR_ERROR_SUMMARY'
import re,sys
lines=open(sys.argv[1],errors='replace').read().splitlines()
pat=re.compile(r'^(.*?\.swift):(\d+):\d+: error: (.*)$')
seen={}
for l in lines:
    m=pat.match(l)
    if not m:continue
    f=m.group(1)
    for marker in ('/Sources/','/Packages/','/Tests/'):
        i=f.find(marker)
        if i>=0:
            f=f[i+1:]
            break
    key=(f,m.group(2),m.group(3).strip())
    seen[key]=seen.get(key,0)+1
errs=sorted(seen.items())
print('')
print('====== gor build error summary: %d distinct error(s) (full-log scan, deduped across compile passes) ======' % len(errs))
for (f,ln,msg),n in errs:
    print('%s:%s: %s' % (f,ln,msg[:400]))
print('====== end of error summary ======')
GOR_ERROR_SUMMARY
    # Preserve only bounded compiler diagnostics in the existing empty result
    # commit. Scrubbed bounded tail only; never raw logs, media paths or URLs.
    if [ "${update_mode:-false}" = true ]; then
        update_compile_detail=$(/usr/bin/python3 - "$build_log" <<'GOR_COMPILE_ERRORS'
import pathlib,re,sys
p=pathlib.Path(sys.argv[1])
data=p.read_bytes()
lines=data.decode('utf-8','replace').splitlines()
def scrub(s):
    s=re.sub(r'(?:/[^\s:]+)+/([^/\s:]+\.swift)(:\d+:\d+:)',r'\1\2',s)
    s=re.sub(r'https?://\S+','[URL]',s)
    return re.sub(r'(?<!\w)/(?:[^\s:]+/)*[^\s:]*','[path]',s)[:600]
# Full-log scan: an early error (e.g. 48s into a 195s build) is pushed past
# any tail bound by later parallel-job warnings; error lines are rare, so the
# whole log is scanned and repeats (same diagnostic per target) are deduped.
print('current-update-compiler-errors (full-log scan, max 12 unique diagnostics):')
n=0;total=0;seen=set()
for line in lines:
    if 'error:' not in line:continue
    total+=1
    s=scrub(line)
    if s in seen:continue
    seen.add(s)
    print(s);n+=1
    if n>=12:break
print('compiler-error-lines='+str(total)+' unique-shown='+str(n))
if n==0:
    tail=lines[-200:] if len(data)<=131072 else data[-131072:].decode('utf-8','replace').splitlines()[-200:]
    print('current-update-build-tail (stage=swift build, no diagnostics matched; last 200 lines scrubbed):')
    for line in tail:print(scrub(line))
GOR_COMPILE_ERRORS
        ) || update_compile_detail="current-update-compiler-errors: extraction failed"
    fi
    echo ""
    echo "      ✗ build failed (${build_elapsed}s) — previous bundle preserved"
    gor_mirror_note_failure
    exit "$swift_status"
fi
echo "      done (${build_elapsed}s swift)"
if [ "${GOR_ARTIFACT_OK:-0}" = 1 ]; then
    # The verified artifact is the bundle the compile path would have produced. Everything from here to the
    # signing block builds that bundle from compiled output, so it is skipped as a whole - not edited step by
    # step - and the signing, signing-continuity, swap, installed-hash and launch steps below run unchanged.
    echo "artifact: compile and bundle skipped; the verified bundle is the stage app"
else
debug_bin="$build_dir/debug/$app_name"
if [ ! -x "$debug_bin" ]; then echo "SwiftPM product missing: $debug_bin" >&2; gor_mirror_note_failure; exit 1; fi
# ── bundle (block 174 items 5-8) ──────────────────────────────────────────────
next_step; echo "linking resources..."
stage_begin link-resources
mkdir -p "$dest" "$res"
# item 6 (amended 2026-11-02, owner direction relayed by Main from original
# phonemsg-01M6EZRZXW7J2QWWXFCCWY1M2M): vendor and fonts stay outside the app.
# The observed build-created aliases are removed (owner diagnostic 2026-11-02,
# relayed); the strict verify gate is unchanged. The installed app resolves both
# folders from the sibling source Resources directory at runtime (production
# resolver, Swift side).
gor_external_assets_preflight() {
    local name dir base resolved
    base=$(cd "$project_root" 2>/dev/null && pwd -P) || {
        echo "external assets preflight: project_root unresolvable; installed app unchanged." >&2; return 1; }
    for name in vendor fonts; do
        dir="$project_root/Resources/$name"
        if [ -L "$dir" ] || [ ! -d "$dir" ]; then
            echo "external assets preflight: Resources/$name is missing or not a real directory; installed app unchanged." >&2
            return 1
        fi
        resolved=$(cd "$dir" 2>/dev/null && pwd -P) || {
            echo "external assets preflight: Resources/$name unresolvable; installed app unchanged." >&2; return 1; }
        case "$resolved/" in
            "$base"/*) : ;;
            *) echo "external assets preflight: Resources/$name resolves outside the project tree; installed app unchanged." >&2
               return 1 ;;
        esac
    done
}
gor_external_assets_preflight || { gor_mirror_note_failure; exit 1; }
# item 7: the source file is the authority, as in the current build.
entitlements_path="$project_root/Resources/gor.entitlements"
cp -p "$entitlements_path" "$res/gor.entitlements"
echo "      done"
next_step; echo "creating bundle..."
stage_begin bundle
cp "$debug_bin" "$dest/$app_name"
chmod u+w "$dest/$app_name"
rm -f "$dest/gor-log-writer"
if [ "$log_writer_enabled" = true ]; then
    cp "$log_writer" "$dest/gor-log-writer"
fi
printf '{"timestamp":%s,"cpu_info":%s}\n' "$log_timestamp" "$log_cpu_info" > "$res/gor-log-config.json"
cp "$project_root/tools/gor-periodic-capture.py" "$res/gor-periodic-capture.py"; cp "$project_root/tools/bounded_log_archives.py" "$res/bounded_log_archives.py"; cp "$project_root/tools/session_log_paths.py" "$res/session_log_paths.py"; cp "$project_root/tools/gor_provenance.py" "$res/gor_provenance.py"; cp "$project_root/gor-capture-channel.py" "$res/gor-capture-channel.py"; /usr/bin/python3 -c 'import json,sys;from pathlib import Path;Path(sys.argv[1]).write_text(json.dumps(dict(repo=sys.argv[2],project=sys.argv[3],source=sys.argv[4])))' "$res/gor-periodic-config.json" "$(gor_sidecar)" "$project_root" "$(shasum -a 256 "$project_root/build.sh" | cut -d ' ' -f1)"; /usr/bin/python3 "$project_root/tools/gor_provenance.py" write "$project_root" "$(gor_sidecar)" "$res" "$source_snapshot"
if [ "$exit_log_zip" = true ]; then
# Install the detached exit watcher before bundle signing; do not collect here.
#199bi helpers are installed together; imports never depend on the source cwd.
for player_helper in player_session_log_cli.py player_session_logs.py bounded_log_archives.py session_log_paths.py; do
    test -f "$project_root/tools/$player_helper" || { echo "player log helper missing: $player_helper" >&2; exit 1; }
    cp "$project_root/tools/$player_helper" "$res/$player_helper"
done
cat > "$res/gor-session-log-helper.py" <<'GOR_SESSION_HELPER'
#!/usr/bin/python3
import datetime, hashlib, json, os, pathlib, subprocess, sys, tempfile, time, zipfile
STATE = pathlib.Path.home() / 'Library/Application Support/gor/log-sessions'
def identity(pid):
    try:
        return subprocess.check_output(['/bin/ps', '-p', str(pid), '-o', 'lstart='], stderr=subprocess.DEVNULL).decode().strip()
    except subprocess.CalledProcessError:
        return ''
def camera_helper_evidence(record):
    # On-demand, exact direct child only. No process-name sampling or signals.
    result={}; status=[]
    owner=int(record['pid'])
    if not record.get('identity') or identity(owner)!=record['identity']:
        return result,['CAMERA-HELPER NOT_RUN owner-not-live-or-reused']
    expected=str(pathlib.Path(record['bundle'])/'Contents/MacOS/gor')+' --camera-helper --gor-owner-pid '+str(owner)
    try:
        table=subprocess.check_output(['/bin/ps','-axo','pid=,ppid=,command='],stderr=subprocess.DEVNULL,timeout=3).decode()
        candidates=[]
        for line in table.splitlines():
            fields=line.strip().split(None,2)
            if len(fields)==3 and fields[0].isdigit() and fields[1].isdigit() and int(fields[1])==owner and fields[2]==expected:
                candidates.append(int(fields[0]))
        if len(candidates)!=1:
            return result,['CAMERA-HELPER NOT_RUN exact-owned-count='+str(len(candidates))]
        child=candidates[0]; birth=identity(child)
        def still_owned():
            if not birth or identity(owner)!=record['identity'] or identity(child)!=birth:return False
            row=subprocess.check_output(['/bin/ps','-p',str(child),'-o','ppid=,command='],stderr=subprocess.DEVNULL,timeout=3).decode().strip().split(None,1)
            executable=subprocess.check_output(['/bin/ps','-p',str(child),'-o','comm='],stderr=subprocess.DEVNULL,timeout=3).decode().strip()
            return len(row)==2 and row[0]==str(owner) and row[1]==expected and executable==str(pathlib.Path(record['bundle'])/'Contents/MacOS/gor')
        if not still_owned():return result,['CAMERA-HELPER NOT_RUN ownership-changed-before-sample']
        with tempfile.TemporaryDirectory(prefix='gor-helper-evidence-') as folder:
            sample=pathlib.Path(folder)/'sample.txt'
            run=subprocess.run(['/usr/bin/sample',str(child),'2','-file',str(sample)],stdout=subprocess.DEVNULL,stderr=subprocess.DEVNULL,timeout=8)
            if not still_owned():return result,['CAMERA-HELPER NOT_RUN ownership-changed-during-sample']
            if run.returncode!=0 or not sample.is_file():return result,['CAMERA-HELPER NOT_RUN system-sample-failed']
            with sample.open('rb') as stream:data=stream.read(16*1024*1024+1)
            if len(data)>16*1024*1024:return result,['CAMERA-HELPER NOT_RUN sample-byte-cap']
            result['gor_camera_helper_sample.txt']=data
            status.append('CAMERA-HELPER sampled pid='+str(child)+' owner_pid='+str(owner)+' seconds=2 birth='+birth)
    except (OSError,ValueError,subprocess.SubprocessError):status.append('CAMERA-HELPER NOT_RUN collection-error')
    return result,status
FINAL_ATTEMPTS=3; MAX_LIVE_FAILURES=5; POLL=5; REFRESH_MIN_GAP=30; DIRTY_MAX=120; FAIL_BACKOFF=60; LIVE_TAIL=8*1024*1024
def proc_start(record):
    # Real process start (ps lstart), never the time the helper happened to arm.
    try:return time.mktime(time.strptime(record['identity'],'%a %b %d %H:%M:%S %Y'))
    except (KeyError,ValueError,TypeError):return None
def log_signature(record):
    import session_log_paths
    root=pathlib.Path(record.get('log_root') or '/tmp'); config=pathlib.Path(record['config'])
    paths=[root/n for n in session_log_paths.NAMES]+[config/'photon-grain-size.log',config/'photon-grain-doc.log',pathlib.Path.home()/'Library/Logs/gor/quit-debug.log']
    out=[]
    for p in paths:
        try:
            st=p.stat();out.append((p.name,st.st_size,st.st_mtime_ns))
        except OSError:out.append((p.name,None,None))
    return tuple(out)
def report_failure(record, stage, error, attempt):
    # Visible, bounded: one short line to stderr, the shared gor_diag.log (only while it is small)
    # and the helper's own bounded failure log. Never raises.
    line='[GOR-ARCHIVE] FAILED stage=%s attempt=%d session=%s error=%s: %s'%(stage,attempt,record.get('id','?'),type(error).__name__,str(error).replace('\n',' ')[:160])
    print(line,file=sys.stderr,flush=True)
    for path,cap in ((pathlib.Path(os.environ.get('GOR_LOG_SESSION_DIR') or '/tmp')/'gor_diag.log',20*1024*1024),(STATE/'archive-failures.log',64*1024)):
        try:
            if path.exists() and path.stat().st_size>cap:continue
            with open(path,'ab') as f:f.write((time.strftime('%H:%M:%S')+'.000 '+line+'\n').encode())
        except OSError:pass
def refresh_due(state, cur, now):
    # One coalesced decision: refresh only when content changed since the last publish, the
    # change has been quiet for one poll (or has been pending DIRTY_MAX seconds), and the last
    # publish is at least REFRESH_MIN_GAP seconds old. Failures back off. Mutates state.
    if now<state['backoff_until']:state['prev']=cur;return False
    if cur==state['pub_sig']:state['dirty_since']=None;state['prev']=cur;return False
    if state['dirty_since'] is None:state['dirty_since']=now
    quiet=(cur==state['prev']);state['prev']=cur
    return now-state['last_pub']>=REFRESH_MIN_GAP and (quiet or now-state['dirty_since']>=DIRTY_MAX)
def archive(record, reason, final=True, live=False):
    import session_log_paths
    root=record.get('log_root')
    session={'started':record.get('started'),'pid':record.get('pid'),'proc_start':proc_start(record)}
    if live:session['tail_limit']=LIVE_TAIL
    ident_line=None
    try:
        import gor_provenance
        _r=pathlib.Path(record['bundle'])/'Contents/Resources'
        _receipt=json.loads((_r/'gor-build-provenance.json').read_text())
        _build=None
        for _row in (_r/'build-id.txt').read_text().splitlines():
            if _row.startswith('commit='):_build=_row[7:]
        ident_line=gor_provenance.identity_line(_receipt,build=_build);session['build_id']=_build if _build and len(_build)==64 else None
    except (ImportError,OSError,ValueError,KeyError,TypeError):
        ident_line='[GOR-IDENTITY] v1 verification=unverified reason=receipt_unreadable build=unknown'
    session['identity_line']=ident_line
    entries,receipts,cut_status=session_log_paths.entries(root,session=session) if root else ({},{},[])
    config=pathlib.Path(record['config']); sources=[(config/n,n) for n in ['photon-grain-size.log','photon-grain-doc.log']]; sources += [(pathlib.Path.home()/'Library/Logs/gor/quit-debug.log','gor-quit-debug.log')]
    if pathlib.Path('/tmp/gor_build.log').is_file():sources.append((pathlib.Path('/tmp/gor_build.log'),'gor_build.log'))
    resources=pathlib.Path(record['bundle'])/'Contents/Resources'; sources += [(resources/n,n) for n in ['gor-build-manifest.json','gor-build-provenance.json','build-id.txt']]; relay=resources/'vendor/mega_relay/mega_relay.mjs'
    status=['SESSION '+record['id']+' '+reason, '195t shared original paths; session-cut logs (owner order 2026-11-15); raw logs retained']+cut_status; hashes=[]
    if not final and not live:
        extra,helper_status=camera_helper_evidence(record);entries.update(extra);status+=helper_status
    for path,name in sources:
        try:data=session_log_paths.read_bounded(path,session.get('tail_limit'))
        except OSError: status.append('MISSING '+name);continue
        if session['started'] is not None and name=='gor_build.log':
            try:mtime=path.stat().st_mtime
            except OSError:status.append('MISSING gor_build.log stat');continue
            if mtime<session['started']-5:status.append('EXCLUDED gor_build.log (mtime before session start)');continue
        elif name in ('photon-grain-size.log','photon-grain-doc.log','gor-quit-debug.log'):
            data,note=session_log_paths.cut_named(name,data,session)
            if data is None:status.append(note);continue
            if note:status.append(note)
        entries[name]=data
    status.append(session_log_paths.engine_status(entries))
    try: entries['relay-at-collection-sha256.txt']=('collection_time_only=true sha256='+session_log_paths.sha256_cached(relay)+'\n').encode()
    except OSError: status.append('MISSING relay-at-collection-sha256')
    try:
        scripts=config/'scripts'
        for path in sorted(scripts.rglob('*.lua')):
            if not path.is_file():continue
            name=path.relative_to(scripts).as_posix()
            try: hashes.append(session_log_paths.sha256_cached(path)+'\t'+name)
            except OSError:status.append('MISSING installed-script-hash '+name)
        if not hashes:status.append('MISSING installed scripts/*.lua')
    except OSError:status.append('MISSING installed scripts/*.lua')
    # Identity is present even when all runtime logs are absent or session-cut.
    entries['gor-delivery-identity.txt']=(ident_line+'\n').encode()
    status.insert(0,ident_line)
    entries['installed-script-sha256.txt']=('\n'.join(hashes)+'\n').encode(); entries['collection-status.txt']=('\n'.join(status)+'\n').encode()
    import bounded_log_archives
    output=bounded_log_archives.publish(entries,session=record['id'],started=record.get('started',0))
    if root and final:session_log_paths.cleanup(root,receipts)
    return output
def permanent_refusal(error):
    # Typed and deterministic: retrying cannot change the answer.
    try:import session_log_paths
    except ImportError:return False
    return isinstance(error,session_log_paths.UnownedRoot)
def quarantine(claim,record,reason,error):
    # Terminal state. The unowned log root is never read, adopted or deleted; only this metadata record moves.
    # The .quarantined suffix is not scanned by arm, snapshot-current or the watcher, so it is never retried.
    # Written to an unpredictable O_EXCL temp file inside the metadata dir, flushed, then atomically renamed:
    # a symlink planted at a guessable name is never followed, a failed write leaves no partial record and the
    # temp file is removed, and the claim is kept (so the record is restored and retried) until the rename succeeded.
    target=claim.with_suffix('.quarantined')
    meta=dict(record,quarantined=dict(reason=reason,error=type(error).__name__,message=str(error)[:160],at=time.time()))
    data=json.dumps(meta).encode()
    fd,tmp=tempfile.mkstemp(prefix='.quarantine-',suffix='.tmp',dir=str(claim.parent))
    try:
        with os.fdopen(fd,'wb') as f:
            f.write(data);f.flush();os.fsync(f.fileno())
        os.replace(tmp,target)
    except BaseException:
        try:os.unlink(tmp)
        except OSError:pass
        raise
    claim.unlink()
    # One line, to stderr and the helper's own bounded log only. Never into the unowned root.
    line='[GOR-ARCHIVE] QUARANTINED stage=%s session=%s error=%s: %s (no retry, root untouched)'%(reason,record.get('id','?'),type(error).__name__,str(error).replace('\n',' ')[:160])
    print(line,file=sys.stderr,flush=True)
    try:
        log=STATE/'archive-failures.log'
        if not log.exists() or log.stat().st_size<=64*1024:
            with open(log,'ab') as f:f.write((time.strftime('%H:%M:%S')+'.000 '+line+'\n').encode())
    except OSError:pass
def finish(path,reason):
    claim=path.with_suffix('.collecting')
    try:path.rename(claim)
    except FileNotFoundError:return
    try:
        record=json.loads(claim.read_text());output=None;last=None
        for attempt in range(1,FINAL_ATTEMPTS+1):
            try:output=archive(record,reason);break
            except Exception as error:
                last=error
                if permanent_refusal(error):break
                report_failure(record,reason,error,attempt)
                if attempt<FINAL_ATTEMPTS:time.sleep(2*attempt)
        if output is None:
            if permanent_refusal(last):quarantine(claim,record,reason,last);return
            raise last
        print(output,flush=True);claim.unlink()
    except Exception:
        if claim.exists():claim.rename(path)
        raise
if sys.argv[1]=='arm':
    pid=int(sys.argv[2]);bundle=sys.argv[3];config=sys.argv[4]
    STATE.mkdir(parents=True,exist_ok=True)
    for claim in STATE.glob('*.collecting'):
        try:
            r=json.loads(claim.read_text())
            if identity(r['pid'])!=r['identity'] and time.time()-claim.stat().st_mtime>60:claim.rename(claim.with_suffix('.json'))
        except (OSError,ValueError):pass
    for pending in STATE.glob('*.json'):
        try:
            r=json.loads(pending.read_text())
            if identity(r['pid'])!=r['identity']:finish(pending,'next-launch-recovery')
        except (OSError,ValueError):pass
    start=identity(pid)
    if not start:raise SystemExit('cannot bind owner process')
    record={'id':str(pid)+'-'+hashlib.sha256(start.encode()).hexdigest()[:16],'pid':pid,'identity':start,'bundle':bundle,'config':config,'log_root':sys.argv[5],'started':time.time()}
    pending=STATE/(record['id']+'.json')
    try:
        fd=os.open(pending,os.O_WRONLY|os.O_CREAT|os.O_EXCL,0o600)
    except FileExistsError:
        raise SystemExit(0)
    with os.fdopen(fd,'w') as f:json.dump(record,f)
    subprocess.Popen(['/usr/bin/python3',__file__,'watch',str(pending)],start_new_session=True,stdin=subprocess.DEVNULL,stdout=subprocess.DEVNULL,stderr=None,close_fds=True)
elif sys.argv[1]=='snapshot-current':
    bundle=pathlib.Path(__file__).resolve().parents[2]
    matches=[]
    for pending in STATE.glob('*.json'):
        try:
            record=json.loads(pending.read_text())
            if pathlib.Path(record['bundle']).resolve()==bundle and record.get('identity') and identity(record['pid'])==record['identity']:matches.append(record)
        except (OSError,ValueError,KeyError):pass
    if len(matches)!=1:raise SystemExit('need exactly one live gor session for this bundle; found '+str(len(matches)))
    print(archive(matches[0],'on-demand',final=False),flush=True)
elif sys.argv[1]=='snapshot':
    print(archive(json.loads(pathlib.Path(sys.argv[2]).read_text()),'on-demand',final=False),flush=True)
elif sys.argv[1]=='watch':
    pending=pathlib.Path(sys.argv[2]);record=json.loads(pending.read_text())
    subprocess.Popen(['/usr/bin/python3',str(pathlib.Path(__file__).with_name('gor-periodic-capture.py')),str(pathlib.Path(__file__).with_name('gor-periodic-config.json')),str(record['pid']),record['config']],env=dict(os.environ,GOR_LOG_SESSION_DIR=record.get('log_root','')),start_new_session=True,stdin=subprocess.DEVNULL,stdout=subprocess.DEVNULL,stderr=subprocess.DEVNULL,close_fds=True)
    # Live refresh: no sampler, camera, face or GPU work; only a bounded re-cut of the session logs.
    state=dict(pub_sig=None,prev=None,dirty_since=None,last_pub=time.time(),backoff_until=0);tick=0
    while identity(record['pid'])==record['identity']:
        time.sleep(1);tick+=1
        if tick%POLL or state.get('stopped'):continue
        try:
            cur=log_signature(record)
            if refresh_due(state,cur,time.time()):
                archive(record,'live-refresh',final=False,live=True)
                state.update(pub_sig=cur,dirty_since=None,last_pub=time.time(),failures=0)
        except Exception as error:
            state['failures']=state.get('failures',0)+1
            report_failure(record,'live-refresh',error,state['failures'])
            state['backoff_until']=time.time()+FAIL_BACKOFF
            if state['failures']>=MAX_LIVE_FAILURES:
                report_failure(record,'live-refresh-giving-up-until-exit',error,state['failures']);state['stopped']=True
    time.sleep(1)
    finish(pending,'owner-process-exited')
else:raise SystemExit('unknown helper mode')
GOR_SESSION_HELPER
fi
if [ -f "$icon_source" ]; then
    src_mod=$(stat -f "%m" "$icon_source" 2>/dev/null || echo "0")
    cache_mod=$(stat -f "%m" "$icon_cache" 2>/dev/null || echo "0")
    if [ ! -f "$icon_cache" ] || [ "$src_mod" -gt "$cache_mod" ]; then
        iconset="/tmp/gor.iconset"; mkdir -p "$iconset"
        for s in 16 32 128 256 512; do
            sips -z $s $s "$icon_source" --out "$iconset/icon_${s}x${s}.png" > /dev/null 2>&1
            sips -z $((s*2)) $((s*2)) "$icon_source" --out "$iconset/icon_${s}x${s}@2x.png" > /dev/null 2>&1
        done
        iconutil -c icns "$iconset" -o "$icon_cache" 2>/dev/null; rm -rf "$iconset"
    fi
    cp "$icon_cache" "$res/AppIcon.icns"
fi

# 177d2: daily media telemetry ON; distribution (--dmg) OFF.
# Written before signing; no runtime environment override.
media_telemetry_plist=true
if [ "$create_dmg" = true ]; then media_telemetry_plist=false; fi
cat > "$stage_app/Contents/Info.plist" <<PLISTEOF
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
    <key>GORMediaTelemetry</key><$media_telemetry_plist/>
    <key>CFBundleExecutable</key><string>$app_name</string>
    <key>CFBundleIconFile</key><string>AppIcon</string>
    <key>CFBundleIdentifier</key><string>$bundle_id</string>
    <key>CFBundleName</key><string>$app_name</string>
    <key>CFBundlePackageType</key><string>APPL</string>
    <key>CFBundleShortVersionString</key><string>1.4</string>
    <key>LSUIElement</key><true/>
    <key>NSScreenCaptureUsageDescription</key><string>Gor uses screen capture audio to drive dynamic subtitle font weight based on audio levels.</string>
    <key>NSMicrophoneUsageDescription</key><string>Gor reads system audio levels for subtitle animation.</string>
    <key>NSAudioCaptureUsageDescription</key><string>Gor captures player audio levels to animate variable fonts. Audio is processed on this Mac.</string>
    <key>NSCameraReactionEffectGesturesEnabledDefault</key><false/>
    <key>NSCameraUsageDescription</key><string>Gor uses your camera to track head position for VR180 look-around. Video is processed on-device and never recorded or transmitted.</string>
    <key>NSAppTransportSecurity</key>
    <dict>
        <key>NSAllowsArbitraryLoads</key><true/>
    </dict>
</dict>
</plist>
PLISTEOF

# Manifest covers the source Lua scripts before app signing. The app's vendor
# is a symlink, so the manifest is generated from the real source tree; the
# v2.2.17 pruning pass is NOT carried (it would write into vendor through the
# symlink). Required-lua regular-file checks kept.
script_root="$project_root/Resources/vendor/mpv/scripts"
test -d "$script_root" || { echo 'mpv scripts directory missing' >&2; exit 1; }
/usr/bin/python3 - "$script_root" "$res/gor-build-manifest.json" <<'PY'
import datetime, hashlib, json, pathlib, stat, sys
root = pathlib.Path(sys.argv[1])
required = ['photon.lua', 'photon-common.lua', 'photon-grain.lua', 'photon-hud.lua', 'autoload.lua']
for name in required:
    original = root / name
    if not stat.S_ISREG(original.lstat().st_mode):
        raise SystemExit('required Lua missing/non-regular: ' + name)
scripts = {}
for path in sorted(root.rglob('*.lua')):
    if not stat.S_ISREG(path.lstat().st_mode):
        raise SystemExit('source Lua non-regular: ' + str(path))
    scripts[path.relative_to(root).as_posix()] = hashlib.sha256(path.read_bytes()).hexdigest()
if not scripts:
    raise SystemExit('no Lua scripts for build manifest')
manifest = {'version': '2.2.22', 'build_time': datetime.datetime.now(datetime.timezone.utc).isoformat(), 'scripts': scripts}
pathlib.Path(sys.argv[2]).write_text(json.dumps(manifest, indent=2, sort_keys=True) + '\n')
PY

# arch-199b: stamp the delivered archive/gor tree sha from the sidecar clone so the
# installed app can report it at launch. Never blocks the build: absent sidecar,
# missing git metadata or a non-hex answer all degrade to tree=unknown.
gor_tree_sha="$(/usr/bin/python3 -c 'import json,sys;d=json.load(open(sys.argv[1]));print(d["tree"] if d.get("verification")=="delivered-tree-installed-bytes" else "")' "$res/gor-build-provenance.json" 2>/dev/null || :)"
[[ "$gor_tree_sha" =~ ^[0-9a-f]{40}$ ]] || gor_tree_sha=unknown

gor_delivery_sha="$(/usr/bin/python3 -c 'import json,sys;d=json.load(open(sys.argv[1]));print(d.get("source_commit") or "")' "$res/gor-build-provenance.json" 2>/dev/null || :)"
[[ "$gor_delivery_sha" =~ ^[0-9a-f]{40}$ ]] || gor_delivery_sha=unknown
/usr/bin/python3 - "$source_snapshot" "$res/build-id.txt" "$gor_tree_sha" "$gor_delivery_sha" <<'PY_BUILD_ID'
import hashlib, pathlib, re, sys
snapshot, output = pathlib.Path(sys.argv[1]), pathlib.Path(sys.argv[2])
tree = sys.argv[3] if re.fullmatch(r'[0-9a-f]{40}|unknown', sys.argv[3]) else 'unknown'
delivery = sys.argv[4] if re.fullmatch(r'[0-9a-f]{40}|unknown', sys.argv[4]) else 'unknown'
identity = hashlib.sha256(snapshot.read_bytes()).hexdigest()
output.write_text('commit=' + identity + '\nidentity_kind=source-manifest-sha256\ntree=' + tree + '\ndelivery=' + delivery + '\n')
assert output.read_text().splitlines()[0] == 'commit=' + identity
print('      build-id (source manifest): ' + identity + ' tree=' + tree)
PY_BUILD_ID
# GOR_BUILD_ID_END

gor_write_build_id || exit 1

fi  # end of the compile + bundle section (skipped when the artifact was verified)

# ── signing (block 174 items 9-10) ────────────────────────────────────────────
if [ "$signing_enabled" = true ]; then
    next_step; echo "signing..."
stage_begin sign
    # item 9: sign vendor leaves in place, only leaves changed since the last
    # good build. The old bytes are already in the backup above.
    gor_sign_vendor_leaves || { gor_mirror_note_failure; exit 1; }
    gor_node_rpath_check || { gor_mirror_note_failure; exit 1; }
    # item 10: first sign MacOS/gor-log-writer, then the app - MacDev,
    # --options runtime, entitlements, NO --deep, NO ad-hoc fallback.
    if [ -f "$dest/gor-log-writer" ]; then
        codesign --force --options runtime --sign "MacDev" "$dest/gor-log-writer" || { echo "MacDev failed on gor-log-writer; installed app unchanged." >&2; gor_mirror_note_failure; exit 1; }
    fi
    # ── CI product artifact (owner 2026-12-17 10:23) ─────────────────────────
    # The build-free install needs the exact bytes CI built and tested. This mode stops right after the
    # bundle is signed: no install, no launch, no DMG. Only --product-artifact reaches it.
    if [ "${product_artifact:-false}" = true ]; then
        # CI product artifact (owner 2026-12-17 10:23; published for the build-free install 2026-12-19).
        # Ad-hoc here on purpose: no private key lives on the runner, and the install re-signs these
        # verified bytes with this Mac's own MacDev identity, so the installed app keeps its TCC identity
        # and the signing-continuity check below stays the one that decides. Nothing is installed,
        # launched or packaged into a DMG on this path.
        artifact_out="${GOR_ARTIFACT_OUT:-$project_root/.gor-artifact-out}"
        artifact_commit="${GOR_ARTIFACT_COMMIT:-}"
        case "$artifact_commit" in
            ''|*[!0-9a-f]*) echo "artifact: GOR_ARTIFACT_COMMIT must be the delivery commit (40 hex); got '$artifact_commit'" >&2; exit 1 ;;
        esac
        [ ${#artifact_commit} -eq 40 ] || { echo "artifact: GOR_ARTIFACT_COMMIT is not a full sha; got '$artifact_commit'" >&2; exit 1; }
        if ! codesign --force --sign - "$stage_app"; then echo "artifact: ad-hoc signing failed" >&2; exit 1; fi
        mkdir -p "$artifact_out" || { echo "artifact: cannot create $artifact_out" >&2; exit 1; }
        rm -f "$artifact_out/gor.zip" "$artifact_out/gor.zip.sha256" "$artifact_out/MANIFEST"
        artifact_t0=$(date +%s)
        if ! ditto -c -k --sequesterRsrc --keepParent "$stage_app" "$artifact_out/gor.zip"; then
            echo "artifact: ditto failed" >&2; exit 1
        fi
        artifact_zip_sha=$(shasum -a 256 "$artifact_out/gor.zip" | awk 'NR==1{print $1}')
        [ -n "$artifact_zip_sha" ] || { echo "artifact: cannot hash the zip" >&2; exit 1; }
        printf '%s  gor.zip\n' "$artifact_zip_sha" > "$artifact_out/gor.zip.sha256"
        artifact_zip_bytes=$(stat -f '%z' "$artifact_out/gor.zip" 2>/dev/null || stat -c '%s' "$artifact_out/gor.zip")
        artifact_app_bytes=$(du -sk "$stage_app" 2>/dev/null | awk 'NR==1{print $1*1024}')
        artifact_build_id=$(sed -n 's/^commit=//p' "$res/build-id.txt" 2>/dev/null | head -1)
        {
            printf 'schema=1\n'
            printf 'commit=%s\n' "$artifact_commit"
            printf 'zip_sha256=%s\n' "$artifact_zip_sha"
            printf 'zip_bytes=%s\n' "$artifact_zip_bytes"
            printf 'app_bytes=%s\n' "$artifact_app_bytes"
            printf 'build_id=%s\n' "${artifact_build_id:-unknown}"
            printf 'export_provider=%s\n' "${gor_export_provider:-false}"
            printf 'built_at=%s\n' "$(date -u +%Y-%m-%dT%H:%M:%SZ)"
            printf 'workflow_run=%s\n' "${GITHUB_RUN_ID:-local}"
            printf 'runner=%s\n' "$(scutil --get LocalHostName 2>/dev/null || hostname 2>/dev/null || echo unknown)"
        } > "$artifact_out/MANIFEST" || { echo "artifact: cannot write MANIFEST" >&2; exit 1; }
        echo "ARTIFACT built commit=$(printf '%s' "$artifact_commit" | cut -c1-12) zip_bytes=$artifact_zip_bytes app_bytes=$artifact_app_bytes zip_sha256=$(printf '%s' "$artifact_zip_sha" | cut -c1-12) export_provider=${gor_export_provider:-false} secs=$(( $(date +%s) - artifact_t0 )) dir=$artifact_out"
        exit 0
    fi
    if ! codesign --force --options runtime --entitlements "$entitlements_path" --sign "MacDev" "$stage_app"; then
        echo "Stable MacDev signing failed; there is no ad-hoc fallback. The installed app is unchanged." >&2
        gor_mirror_note_failure
        exit 1
    fi
    echo "      signed: MacDev"
    codesign --verify --strict "$stage_app" || { gor_mirror_note_failure; exit 1; }
    # Render-stack declaration: after sign, before the swap. No provider environment means one line and no change.
    if [ -f "$project_root/tools/build-package-render-stack-step.sh" ]; then
        # A manual --update has a commit but uses sibling Resources. Only an
        # app carrying the release marker may target a release resource set.
        if [ -e "$res/gor-resource-root" ] || [ -L "$res/gor-resource-root" ]; then render_layout=release; else render_layout=sibling; fi
        render_stack_rc=0
        render_stack_output=$(bash "$project_root/tools/build-package-render-stack-step.sh" "$stage_app" "$project_root" "$render_layout" "$update_against" 2>&1 | /usr/bin/python3 -c '
import collections,re,sys
rows=collections.deque(maxlen=12)
for row in sys.stdin:
    row=re.sub(r"https?://\S+","[URL]",row)
    row=re.sub(r"(?<!\w)/(?:[^\s:]+/)*[^\s:]*","[path]",row)
    rows.append(row.rstrip()[:400])
print("\n".join(rows))
') || render_stack_rc=$?
        printf '%s\n' "$render_stack_output"
        if [ "$render_stack_rc" -ne 0 ]; then
            update_compile_detail="${update_compile_detail:-}"$'\n'"render-stack packaging rc=$render_stack_rc layout=$render_layout"$'\n'"$render_stack_output"
            echo "render-stack packaging failed; installed app unchanged." >&2; gor_mirror_note_failure; exit 1
        fi
    fi
    GOR_SIGNING_CONTINUITY_CALL=1
else
    next_step; echo "signing skipped"
fi

# GOR_SIGNING_CONTINUITY_BEGIN
# t6: the new app must satisfy the INSTALLED app's designated requirement - a
# certificate's display name alone is not identity. Never touch TCC.
gor_read_designated_requirement() {
    local details requirement
    details=$(codesign --display --requirements - "$1" 2>&1) || return 1
    requirement=$(printf '%s\n' "$details" | sed -n 's/^designated => //p')
    [ -n "$requirement" ] || return 1
    printf '%s\n' "$requirement"
}
gor_verify_signing_continuity() {
    local candidate="$1" installed="$2" details old_requirement new_requirement
    codesign --verify --strict "$candidate" || return 1
    details=$(codesign --display --verbose=4 "$candidate" 2>&1) || return 1
    case "$details" in
        *Signature=adhoc*) echo 'Signing continuity: ad-hoc app refused; installed app unchanged.' >&2; return 1 ;;
    esac
    case "$details" in
        *Authority=*) ;;
        *) echo 'Signing continuity: certificate identity unavailable; installed app unchanged.' >&2; return 1 ;;
    esac
    new_requirement=$(gor_read_designated_requirement "$candidate") || return 1
    printf '      candidate designated requirement: %s\n' "$new_requirement"
    if [ -d "$installed" ]; then
        codesign --verify --strict "$installed" || {
            echo 'Signing continuity: installed signature cannot be verified; preserving it for inspection.' >&2
            return 1
        }
        old_requirement=$(gor_read_designated_requirement "$installed") || return 1
        printf '      installed designated requirement: %s\n' "$old_requirement"
        codesign --verify --strict --test-requirement "=$old_requirement" "$candidate" || {
            echo 'Signing continuity: new app does not satisfy installed identity; install refused.' >&2
            return 1
        }
        echo '      signing continuity: candidate satisfies installed designated requirement'
    else
        echo '      signing continuity: first install, certificate signature verified (no prior grant inferred)'
    fi
}
# GOR_SIGNING_CONTINUITY_END
if [ "$signing_enabled" = true ]; then
    gor_verify_signing_continuity "$stage_app" "$app_bundle" || { gor_mirror_note_failure; exit 1; }
    signed_executable_sha=$(shasum -a 256 "$dest/$app_name" | awk '{print $1}')
    [ -n "$signed_executable_sha" ] || exit 1
    echo "      signed executable sha256: $signed_executable_sha"
fi

# ── the swap (block 174 item 11) ──────────────────────────────────────────────
# Minimal update uses the existing compile, stage, swap and rollback path.
# Isolated baseline/candidate selftest remains defined but is not auto-run.
next_step; echo "installing..."
stage_begin install
gor_swap_install
echo "      mpv processes still running: $(pgrep -x mpv 2>/dev/null | wc -l | tr -d ' ') (read-only; no kill - 174d)"
# item 11: check the installed executable sha against the verified candidate.
if [ "$signing_enabled" = true ]; then
    installed_executable_sha=$(shasum -a 256 "$app_bundle/Contents/MacOS/$app_name" | awk '{print $1}')
    [ "$installed_executable_sha" = "$signed_executable_sha" ] || { echo 'Installed executable hash differs from verified candidate; refusing launch.' >&2; exit 1; }
    echo "      installed executable sha256: $installed_executable_sha"
fi
# ── the local producer (owner 2026-12-19: the artifact route must work without CI) ──────────────────
# The CI job fills the store one way; this fills it without a runner: the app that was just installed is
# zipped, hashed and published under the commit this tree carries, in the same layout and with the same
# MANIFEST keys, so the install gate cannot tell the two producers apart. A later --update of the same
# tip then takes those bytes instead of compiling them again. A failure here never touches the install
# that already succeeded: it prints one line and the run continues.
if [ "${publish_artifact:-false}" = true ]; then
    publish_commit="${GOR_EXPECTED_TIP:-}"
    if [ -z "$publish_commit" ]; then
        publish_commit=$(sed -n 's/^delivery=//p' "$app_bundle/Contents/Resources/build-id.txt" 2>/dev/null | head -1)
    fi
    case "$publish_commit" in
        ''|*[!0-9a-f]*)
            echo "artifact: not published - this tree carries no delivery commit (run it with --update, or set GOR_EXPECTED_TIP)" >&2 ;;
        *)
            if [ ${#publish_commit} -ne 40 ]; then
                echo "artifact: not published - '$publish_commit' is not a full commit" >&2
            elif bash "$project_root/tools/gor-artifact-publish.sh" --app "$app_bundle" --commit "$publish_commit" \
                    --store "${GOR_ARTIFACT_STORE:-/Users/Shared/gor-artifacts}" --export-provider "${gor_export_provider:-true}"; then
                echo "      artifact: published for $(printf '%s' "$publish_commit" | cut -c1-12)"
            else
                echo "      artifact: publish failed; the install itself is unaffected" >&2
            fi ;;
    esac
fi
/System/Library/Frameworks/CoreServices.framework/Frameworks/LaunchServices.framework/Support/lsregister -f "$app_bundle" 2>/dev/null || true; for _dup in "$stage_dir/gor.app.last" "$project_root"/gor.app.instinct-* "$HOME/Downloads/gor-bbu"/*/gor.app; do [ -e "$_dup" ] && { /System/Library/Frameworks/CoreServices.framework/Frameworks/LaunchServices.framework/Support/lsregister -u "$_dup" 2>/dev/null || true; }; done; true
# Successful swap only: the mirror moves to the new source state.
gor_mirror_update
if [ -f "$project_root/.gor-vendor-gate.pending.json" ]; then
    mv "$project_root/.gor-vendor-gate.pending.json" "$project_root/.gor-vendor-gate.json"
fi

# After a successful swap, promote the staged browser to source as one rename.
# Old source kept for rollback; a failed build never mutates source.
if [ "$chromium_stage_active" = true ]; then
    source_dir="$project_root/Resources/vendor/chromium/$staged_dir"
    source_backup="$build_dir/chromium-previous"
    if [ -e "$source_backup" ]; then
        echo "      chromium source promotion skipped: $source_backup exists; stage retained" >&2
    else
        if mv "$source_dir" "$source_backup"; then
            if mv "$chromium_stage/payload/$staged_dir" "$source_dir"; then
                rm -rf "$chromium_stage"
                echo "      chromium source promoted; old tree retained at $source_backup"
            else
                # A failed mv can leave a PARTIAL destination (cross-volume is
                # copy+delete). 174c: one rule - park the partial aside, move
                # the old tree back; anything resists -> stop and print the
                # real paths. No cp fallback for app bundles. v10.1 (F-A): no
                # blind mv command while the partial target exists - BSD mv
                # would nest the backup inside it.
                if [ -e "$source_dir" ]; then
                    # top-level code: no local. One seconds-timestamp name; a
                    # collision stops loudly - no retry loop.
                    partial_aside="$build_dir/chromium-partial-$(date +%y%m%d-%H%M%S)"
                    if [ -e "$partial_aside" ]; then
                        echo "exists: $partial_aside — stopping; the partial chromium payload is at $source_dir" >&2
                        echo "      the previous source tree is safe at $source_backup - a verified non-destructive restore is needed (a plain mv would nest it inside the partial; do not move anything by hand without verifying both paths)" >&2
                        exit 1
                    fi
                    if ! mv "$source_dir" "$partial_aside"; then
                        echo "      chromium promotion FAILED — stopping; cannot clear the partial destination, it is still at $source_dir" >&2
                        echo "      the previous source tree is safe at $source_backup - a verified non-destructive restore is needed (a plain mv would nest it inside the partial; do not move anything by hand without verifying both paths)" >&2
                        exit 1
                    fi
                    echo "      chromium partial payload parked at $partial_aside (not deleted)" >&2
                fi
                # destination is now absent: a plain rename, no nesting possible
                mv "$source_backup" "$source_dir" || { echo "      chromium promotion FAILED and restore failed; restore by hand: mv '$source_backup' '$source_dir'" >&2; exit 1; }
                echo "      chromium source promotion failed; restored source, stage retained" >&2
            fi
        else
            echo "      chromium source promotion failed; stage retained" >&2
        fi
    fi
fi

end_time=$(date +%s)
elapsed=$((end_time - start_time))
if [ "$open_app" = true ]; then
    # Lua reads this only on its first playback-restart after file-loaded.
    printf '%s\n' "$end_time" > "$playback_marker"
    echo "      build-complete epoch: $end_time (waiting for first mpv playback)"
fi
stage_end
artifact_note=" artifact=no"
if [ "${GOR_ARTIFACT_OK:-0}" = 1 ]; then artifact_note=" artifact=yes commit=$(printf '%s' "${GOR_ARTIFACT_EXPECT_SHA:-}" | cut -c1-12)"; fi
next_step; echo "compile/sign/install complete. (${elapsed}s total) stages=${GOR_STAGE_SUM}s architecture=${architecture_status:-NOT_RUN} qualification=${architecture_qualification:-INCOMPLETE}${artifact_note}; lifecycle/tests reported separately"

# Block185: no detached source capture or sidecar mutation on Mac.
# Update result bytes are queued under .git and published only to gor-capture-mac.

gor_backups_size_report

# ── DMG (block 174: the only vendor-copying path; never run by daily builds) ─
next_step; echo "DMG..."
dmg_key=""
if [ "$create_dmg" = true ]; then
    # Block dia-20261207-1545 D(c): the DMG is rebuilt only when the signed app (its CDHash covers every resource) or the vendor/fonts trees changed.
    dmg_key=$({ codesign -d --verbose=4 "$app_bundle" 2>&1 | grep -E '^CDHash='; find "$project_root/Resources/vendor" "$project_root/Resources/fonts" -type f -exec stat -f '%N %z %m' {} + 2>/dev/null | LC_ALL=C sort; } | shasum -a 256 | cut -d' ' -f1)
    if [ -n "$dmg_key" ] && [ -f "$build_dir/$app_name.dmg" ] && [ "$(cat "$build_dir/$app_name.dmg.key" 2>/dev/null)" = "$dmg_key" ]; then
        echo "      skipped DMG inputs unchanged: $build_dir/$app_name.dmg"
        create_dmg=false
    fi
fi
if [ "$create_dmg" = true ]; then
    dmg_stage=$(mktemp -d "$GOR_TMP_ROOT/dmg-stage.XXXXXX")
    ditto "$app_bundle" "$dmg_stage/gor.app"
    rm -f "$dmg_stage/gor.app/Contents/Resources/vendor" "$dmg_stage/gor.app/Contents/Resources/fonts"
    ditto "$project_root/Resources/vendor" "$dmg_stage/gor.app/Contents/Resources/vendor"
    ditto "$project_root/Resources/fonts" "$dmg_stage/gor.app/Contents/Resources/fonts"
    codesign --force --options runtime --entitlements "$entitlements_path" --sign "MacDev" "$dmg_stage/gor.app" || { echo "DMG stage signing failed" >&2; rm -rf "$dmg_stage"; exit 1; }
    hdiutil create -volname "Gor" -srcfolder "$dmg_stage/gor.app" -ov -format UDZO "$build_dir/$app_name.dmg" 2>/dev/null
    rm -rf "$dmg_stage"
    echo "      DMG ready: $build_dir/$app_name.dmg"
    [ -z "$dmg_key" ] || printf '%s\n' "$dmg_key" > "$build_dir/$app_name.dmg.key" 2>/dev/null || true
elif [ -z "$dmg_key" ]; then
    echo "      skipped"
fi


# ── launch + log ──────────────────────────────────────────────────────────────
if [ "$open_app" = true ]; then
    echo ""; echo "starting... [log: $log_mode]"
    echo "      log ZIP: /tmp/YYMMDD-HHMMSS-gor-log.zip (on-demand/exit only; periodic ZIP off)"
    # Escape the full executable path as an ERE, then anchor argv[0].
    # Do not let an unrelated gor.app elsewhere satisfy launch/exit checks.
    gor_process_pattern="^$(printf '%s' "$app_bundle/Contents/MacOS/$app_name" | sed 's/[][\.^$*+?(){}|]/\\&/g')([[:space:]]|$)"
    gor_is_running() {
        pgrep -u "$build_uid" -f "$gor_process_pattern" >/dev/null 2>&1
    }
    launch_open() {
        local open_started=$(date +%s)
        # Ask LaunchServices for a new instance of this exact bundle.
        stage_begin first-open
        open -n "$app_bundle" --args "--gor-log-session=$GOR_LOG_SESSION_DIR"
        echo "      timing: macOS open returned in $(( $(date +%s) - open_started ))s"
        # open returns before Gatekeeper finishes. A process start timestamp
        # locates the extra delay, but is not proof that playback is ready.
        local deadline=$(( $(date +%s) + 120 ))
        while ! gor_is_running; do
            if [ "$(date +%s)" -ge "$deadline" ]; then
                echo "      timing: no gor process after $(( $(date +%s) - open_started ))s (verification/cancel may be pending)"
                return 1
            fi
            sleep 1
        done
        echo "      timing: macOS launch to gor process $(( $(date +%s) - open_started ))s (not playback-ready)"
    }

    wait_for_exit() {
        while gor_is_running; do sleep 1; done
    }

    if [ "$log_mode" = "direct" ]; then
        echo "      note: direct - $GOR_DIRECT_LOG (SCE enabled)"
        launch_open
        gor_release_build_lock   # 176 item 1: the build is done; the app may stay open
        sleep 1
        # The shared EXIT cleanup stops only this build's viewer PID.
        # Bypass the tee for tail output; otherwise tail feeds its own log.
        tail -n 0 -F "$GOR_DIRECT_LOG" >&3 &
        TAILPID=$!
        wait_for_exit
        sleep 0.5
        stop_log_viewer
    fi

    if [ "$log_mode" = "off" ]; then
        launch_open
        gor_release_build_lock   # 176 item 1: the build is done; the app may stay open
        wait_for_exit

    elif [ "$log_mode" = "filter" ]; then
        # [GOR]-prefixed NSLog only. Add NSLog(@"[GOR] ...") to code under test.
        # Produces AI-pasteable output — no noise, only your signal.
        launch_open
        gor_release_build_lock   # 176 item 1: the build is done; the app may stay open
        sleep 1
        log stream --predicate 'process == "gor"' --level debug 2>/dev/null \
            | grep --line-buffered '\[GOR\]' &
        LOGPID=$!
        wait_for_exit
        kill $LOGPID 2>/dev/null

    elif [ "$log_mode" = "stream" ]; then
        # Standard NSLog output scoped to gor process.
        launch_open
        gor_release_build_lock   # 176 item 1: the build is done; the app may stay open
        sleep 1
        log stream --predicate 'process == "gor"' --level debug 2>/dev/null &
        LOGPID=$!
        wait_for_exit
        kill $LOGPID 2>/dev/null

    elif [ "$log_mode" = "broad" ]; then
        # gor + mpv + Python (mus2). os_log from subprocesses.
        # raw print()/mpv stderr not capturable via open -a — TCC constraint.
        launch_open
        gor_release_build_lock   # 176 item 1: the build is done; the app may stay open
        sleep 1
        log stream --predicate 'process == "gor" OR process == "mpv" OR process BEGINSWITH "Python"' \
            --level debug 2>/dev/null &
        LOGPID=$!
        wait_for_exit
        kill $LOGPID 2>/dev/null

    elif [ "$log_mode" = "full" ]; then
        # No predicate — entire system log. Last resort only.
        launch_open
        gor_release_build_lock   # 176 item 1: the build is done; the app may stay open
        sleep 1
        log stream --level debug 2>/dev/null &
        LOGPID=$!
        wait_for_exit
        kill $LOGPID 2>/dev/null
    fi
fi

# block 176c: --update continuation. After the (no-launch) build above, run
# the selftest, record PASS/FAIL + source association in an empty sidecar
# commit and push it through the existing gated sync push.
if [ "${update_mode:-false}" = true ]; then
    gor_update_finish
fi
