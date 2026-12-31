#!/usr/bin/env python3
"""A packet's MANIFEST.tsv describes its own bytes, or the packet is not a packet.

Usage: tools/check-packet-manifest.py <packet-dir> [...]        check the packets named
       tools/check-packet-manifest.py --all [<packet-dir> ...]  also sweep every packet in the tree
       tools/check-packet-manifest.py --all --root <dir>        sweep another tree (its packets/ directory)

Every pass line names its scope and its count, because "PACKET_MANIFEST_OK rows=1" read like a tree-wide green and
was not one (main, 2026-12-25): scope=dir with the directory named, or scope=tree with the packets and rows swept.

For every row: the file exists, its byte count equals the row's, and its sha256 equals the row's. Every file in the
packet except MANIFEST.tsv itself must have a row. A packet that was edited after its manifest was written fails here,
which is the only way a reader can tell that the bytes on the bridge are the bytes the card was cut from.

A row carries its own state, and only one of the three states can be a fault:
  present        the packet holds the file and the row's bytes and digest must match it;
  removed        the packet does not hold it and history shows the deleting commit; counted, never failed, unless
                 the file is back (REMOVED_BUT_PRESENT);
  never-carried  the card text names it and the packet never held it; counted, never failed, unless the file is back
                 (NEVER_CARRIED_BUT_PRESENT).
missing_unexplained on the tree line is a `present` row whose file is not there: the only shape that is a defect.
"""
import hashlib
import re
import io
import os
import pathlib
import subprocess
import sys

_TRACKED = {}
_BLOBS = {}
_LISTING = {}


def blobs_by_size(root, sizes):
    """(size, sha256) for every blob in the object database whose size is in <sizes>.

    2026-12-25 (main): a row's digest must exist as a blob in the repository. Not "the file is at that path" - that is
    the check we already have. This one answers "did these bytes ever enter this repo": a row whose digest is not an
    object in the database cannot have come from a commit, so it was written from a working tree, and the manifest
    itself proves the cut-time defect. Narrowing by the sizes the manifests claim and hashing only those blobs is what
    makes it cheap - 293 candidates instead of every object in the database.

    The oids go in on stdin and the stream comes back as bytes: `git cat-file --batch` with the oids as arguments
    returned nothing at all, and with text=True it died on the first blob that is not UTF-8 (2026-12-25).
    """
    key = (str(root), tuple(sorted(sizes)))
    if key in _BLOBS:
        return _BLOBS[key]
    # The listing is per repository, not per packet: reading 59,000 object headers once per packet made a tree sweep
    # take longer than the run that has to report it (2026-12-25).
    if str(root) not in _LISTING:
        _LISTING[str(root)] = subprocess.run(["git", "cat-file", "--batch-all-objects",
                                              "--batch-check=%(objectname) %(objecttype) %(objectsize)"],
                                             capture_output=True, text=True, cwd=str(root)).stdout.splitlines()
    listing = _LISTING[str(root)]
    cand = {}
    for line in listing:
        parts = line.split()
        if len(parts) == 3 and parts[1] == "blob" and parts[2].isdigit() and int(parts[2]) in sizes:
            cand.setdefault(int(parts[2]), []).append(parts[0])
    found = set()
    oids = [o for v in cand.values() for o in v]
    if not oids:
        _BLOBS[key] = found
        return found
    data = subprocess.run(["git", "cat-file", "--batch"], input=("\n".join(oids) + "\n").encode(),
                          capture_output=True, cwd=str(root)).stdout
    i = 0
    while i < len(data):
        nl = data.index(b"\n", i)
        _, _, osize = data[i:nl].decode().split()
        start = nl + 1
        end = start + int(osize)
        found.add((int(osize), hashlib.sha256(data[start:end]).hexdigest()))
        i = end + 1
    _BLOBS[key] = found
    return found


def repo_root_of(path):
    """The checkout that holds <path>, or None when it holds none."""
    out = subprocess.run(["git", "rev-parse", "--show-toplevel"], capture_output=True, text=True, cwd=str(path))
    return pathlib.Path(out.stdout.strip()) if out.returncode == 0 and out.stdout.strip() else None


def tracked_files(repo):
    """The paths git tracks at HEAD in <repo>, or None when the call failed.

    2026-12-25 (main): a `present` row satisfied by an untracked file is a false green - the packet is complete on the
    machine that wrote it and incomplete for a lab that clones it. The croupier found one such artefact today (a
    418-byte SECRET-SCAN.txt nobody had committed) making a packet pass on bytes that were not in the repository.
    """
    key = str(repo)
    if key not in _TRACKED:
        out = subprocess.run(["git", "ls-files"], capture_output=True, text=True, cwd=str(repo))
        _TRACKED[key] = None if out.returncode != 0 else set(out.stdout.split("\n"))
    return _TRACKED[key]


def check(packet: pathlib.Path, scope: str = 'dir') -> tuple:
    """(rc, rows) for one packet. The scope label rides on every line so a reader knows what was measured."""
    man = packet / 'MANIFEST.tsv'
    if not man.is_file():
        # A failure a reader cannot act on costs more than the failure. Measured 2026-12-29: this line read only
        # "no MANIFEST.tsv", and the push that carried three such directories stopped with nothing saying which
        # file was missing or what to do about it.
        print('PACKET_MANIFEST_FAIL scope=%s dir=%s missing=MANIFEST.tsv' % (scope, packet))
        print('  remedy 1: derive it from the bytes in this directory (one row per file: path, bytes, sha256, role, '
              'state) and commit it with the packet.')
        print('  remedy 2: if this directory is not a packet, move it out of packets/ or drop its TASK.md - a '
              'directory under packets/ that carries a TASK.md is read as a packet by this gate.')
        return 1, 0
    rows = [l.rstrip('\n').split('\t') for l in man.read_text(encoding='utf-8').splitlines() if l.strip()]
    if not rows or rows[0] not in (['path', 'bytes', 'sha256', 'role'],
                                   ['path', 'bytes', 'sha256', 'role', 'state'],
                                   ['path', 'bytes', 'sha256', 'role', 'state', 'removed_by']):
        print('PACKET_MANIFEST_FAIL scope=%s dir=%s bad header %r' % (scope, packet, rows[0] if rows else None))
        return 1, 0
    bad = 0
    listed = set()
    removed = 0
    never_carried = 0
    tracked_ok = tracked_untracked = 0
    tracked_not_checked = 0
    recorded_uncommitted = 0
    prefix_duplicate = 0
    bytes_elsewhere = 0
    derived_state_rows = 0
    unclassified = 0
    readback_compared = 0
    readback_mismatch = 0
    for row in rows[1:]:
        if len(row) < 4:
            print('BAD_ROW scope=%s dir=%s %r' % (scope, packet, row)); bad += 1; continue
        rel, size, digest = row[0], row[1], row[2]
        state = row[4].strip() if len(row) > 4 else 'present'
        listed.add(rel)
        f = packet / rel
        if state == 'removed':
            # 2026-12-25 (main): a payload the privacy removals took off this tree is not a missing file. The row
            # says so, names the commit and the rule, and is counted apart; only a row that still claims `present`
            # for a file the packet does not hold is the genuine fault.
            if f.exists():
                print('REMOVED_BUT_PRESENT scope=%s dir=%s %s the row says removed and the packet holds it'
                      % (scope, packet, rel))
                bad += 1
            elif size != '-' and not (size.isdigit() and len(digest) == 64):
                print('BAD_NUMERIC scope=%s dir=%s %s state=removed bytes=%r sha256=%r' % (scope, packet, rel, size, digest))
                bad += 1
            else:
                removed += 1
            continue
        if state == 'never-carried':
            # 2026-12-25 (main): a row written from the card text rather than from a tree. It says the card names a
            # payload the packet never held and history shows no deletion, so there are no bytes to compare; it is
            # counted in its own bucket and it is not a fault. What would be a fault is the file coming back while
            # the row still says the packet never carried it.
            if f.exists():
                print('NEVER_CARRIED_BUT_PRESENT scope=%s dir=%s %s the row says never-carried and the packet holds it'
                      % (scope, packet, rel))
                bad += 1
            elif size != '-' or digest != '-':
                print('BAD_NUMERIC scope=%s dir=%s %s state=never-carried bytes=%r sha256=%r (a row with no file has '
                      'no bytes)' % (scope, packet, rel, size, digest))
                bad += 1
            else:
                never_carried += 1
            continue
        if state in ('unclassified', 'recorded-not-committed', 'prefix-duplicate', 'bytes-elsewhere'):
            # 2026-12-25 (main): `unclassified` was a shrug. The state is computed now, not chosen: if the same bytes
            # are at `files/<path>` in this packet, the row is a duplicate written without the prefix; if they are not,
            # `recorded-not-committed` is the remaining case. Both tokens are read through the transition and the line
            # says which one this run computed.
            twin = packet / ('files/' + rel)
            if twin.is_file() and str(twin.stat().st_size) == size and hashlib.sha256(twin.read_bytes()).hexdigest() == digest:
                derived = 'prefix-duplicate'
                prefix_duplicate += 1
                print('PREFIX_DUPLICATE scope=%s dir=%s %s the same bytes are at files/%s; this row is the unprefixed '
                      'copy' % (scope, packet, rel, rel))
            else:
                # Not a duplicate of a row in this packet. The bytes may still be in the repository at another path -
                # a row copied from a sibling packet's payload, which is a different fact from bytes nobody committed.
                repo = repo_root_of(packet)
                known = blobs_by_size(repo, {int(size)}) if repo else set()
                if (int(size), digest) in known:
                    derived = 'bytes-elsewhere'
                    bytes_elsewhere += 1
                    print('BYTES_ELSEWHERE scope=%s dir=%s %s these bytes are in the repository, but not at files/%s '
                          'in this packet' % (scope, packet, rel, rel))
                else:
                    derived = 'recorded-not-committed'
                    recorded_uncommitted += 1
                    print('RECORDED_NOT_COMMITTED scope=%s dir=%s %s these bytes are not an object in the repository'
                          % (scope, packet, rel))
            # READBACK. The writer writes a state into the manifest column and this gate derives the same state from
            # the tree. Until 2026-12-25 the two were never compared: the derived value was printed beside the row and
            # the row was then counted under the label it already carried, so 192 rows could sit stale in the column
            # with every check green, and `changed=0` after a write proved only that the tree had not moved. A row
            # whose written state is not the state this run derives is now a mismatch, named and failed, because the
            # column is the record and a record that disagrees with the tree is the defect, whichever is right.
            readback_compared += 1
            if state != derived:
                print('READBACK_MISMATCH scope=%s dir=%s %s written=%s derived=%s (the manifest column says one state '
                      'and this tree says another)' % (scope, packet, rel, state, derived))
                readback_mismatch += 1
                bad += 1
            # 2026-12-25 (main): a row the tree and the record cannot classify - no file, no deletion in history, and
            # the old manifest recorded bytes for it. Counted in its own bucket, named per packet by the tool that
            # wrote it, never failed here: a total that grows by something nobody can classify is the honest total.
            if f.exists():
                print('UNCLASSIFIED_BUT_PRESENT scope=%s dir=%s %s the row says unclassified and the packet holds it'
                      % (scope, packet, rel))
                bad += 1
            elif not (size.isdigit() and len(digest) == 64):
                print('BAD_NUMERIC scope=%s dir=%s %s state=unclassified bytes=%r sha256=%r (the recorded bytes are '
                      'what the row keeps)' % (scope, packet, rel, size, digest))
                bad += 1
            else:
                # The branch counts rows whose state the tree derives. The name says that now, and the number of rows
                # actually WRITTEN `unclassified` is kept beside it - on 2026-12-25 the line said
                # unclassified_kept=192 while the tree held not one unclassified row, and a reader took it for 192
                # broken rows (main). A counter whose name and whose count have parted is worse than no counter.
                derived_state_rows += 1
                if state == 'unclassified':
                    unclassified += 1
            continue
        if state not in ('present',):
            print('BAD_STATE scope=%s dir=%s %s state=%r' % (scope, packet, rel, state)); bad += 1; continue
        if not f.is_file():
            print('MISSING scope=%s dir=%s %s state=%s' % (scope, packet, rel, state)); bad += 1; continue
        if f.is_file():
            repo = repo_root_of(packet)
            tracked = tracked_files(repo) if repo else None
            if tracked is None:
                # Rule 7: a check that did not run is never green. It is named once per packet, not counted as a pass.
                print('PACKET_MANIFEST_TRACKED_NOT_RUN scope=%s dir=%s (no git checkout holds this packet, so whether '
                      'a present row names a tracked file was not checked)' % (scope, packet))
                tracked_not_checked += 1
            else:
                rel_repo = str(f.resolve().relative_to(repo.resolve()))
                if rel_repo not in tracked:
                    print('PRESENT_BUT_UNTRACKED scope=%s dir=%s %s the row says present and git does not track the '
                          'file' % (scope, packet, rel))
                    tracked_untracked += 1
                    bad += 1
                    continue
                tracked_ok += 1
        b = f.read_bytes()
        got = hashlib.sha256(b).hexdigest()
        if str(len(b)) != size or got != digest:
            print('MISMATCH scope=%s dir=%s %s live=%d/%s manifest=%s/%s' % (scope, packet, rel, len(b), got[:12], size, digest[:12]))
            bad += 1
    # The digest rule, on every row that carries a numeric size and a digest: the bytes a row records must exist as a
    # blob in the object database. A row already in the diagnosis state has declared that they do not, so it is counted
    # there rather than failed twice for the same fact; any other state claiming bytes nobody committed fails.
    numeric = [(r[0], int(r[1]), r[2].strip(), (r[4].strip() if len(r) > 4 else 'present'))
               for r in rows[1:] if len(r) > 3 and r[1].isdigit() and len(r[2].strip()) == 64]
    if numeric:
        repo = repo_root_of(packet)
        if repo is None:
            print('PACKET_MANIFEST_BLOBS_NOT_RUN scope=%s dir=%s (no git checkout holds this packet, so whether the '
                  'recorded bytes ever entered the repository was not checked)' % (scope, packet))
        else:
            known = blobs_by_size(repo, {n[1] for n in numeric})
            for rel, size, digest, state in numeric:
                if (size, digest) in known:
                    continue
                if state in ('recorded-not-committed', 'unclassified'):
                    recorded_uncommitted += 1
                    continue
                print('DIGEST_NOT_A_BLOB scope=%s dir=%s %s %d/%s the row records bytes that are not an object in the '
                      'repository' % (scope, packet, rel, size, digest[:12]))
                bad += 1
    for f in sorted(p for p in packet.rglob('*') if p.is_file()):
        rel = str(f.relative_to(packet))
        if rel != 'MANIFEST.tsv' and rel not in listed:
            print('UNLISTED scope=%s dir=%s %s' % (scope, packet, rel)); bad += 1
    if bad:
        print('PACKET_MANIFEST_FAIL scope=%s dir=%s bad=%d rows=%d present=%d removed=%d never_carried=%d '
              'derived_state_rows=%d unclassified=%d tracked_ok=%d tracked_untracked=%d tracked_not_checked=%d recorded_uncommitted=%d '
              'prefix_duplicate=%d bytes_elsewhere=%d readback_compared=%d readback_mismatch=%d'
              % (scope, packet, bad, len(rows) - 1, len(rows) - 1 - removed - never_carried - derived_state_rows, removed,
                 never_carried, derived_state_rows, unclassified, tracked_ok, tracked_untracked, tracked_not_checked, recorded_uncommitted,
                 prefix_duplicate, bytes_elsewhere, readback_compared, readback_mismatch))
        return 1, len(rows) - 1
    print('PACKET_MANIFEST_OK scope=%s dir=%s rows=%d present=%d removed=%d never_carried=%d derived_state_rows=%d unclassified=%d '
          'tracked_ok=%d tracked_untracked=%d tracked_not_checked=%d recorded_uncommitted=%d prefix_duplicate=%d '
          'bytes_elsewhere=%d readback_compared=%d readback_mismatch=%d'
          % (scope, packet, len(rows) - 1, len(rows) - 1 - removed - never_carried - derived_state_rows, removed,
             never_carried, derived_state_rows, unclassified, tracked_ok, tracked_untracked, tracked_not_checked, recorded_uncommitted,
             prefix_duplicate, bytes_elsewhere, readback_compared, readback_mismatch))
    return 0, len(rows) - 1

def _measured_ref(root):
    """The commit the baseline was measured at, read from the tree rather than typed into the header."""
    try:
        out = subprocess.run(["git", "-C", str(root), "rev-parse", "--short=9", "HEAD"],
                             capture_output=True, text=True)
        return out.stdout.strip() or "an unrecorded tree"
    except Exception:
        return "an unrecorded tree"


def _verdict(*codes):
    """The exit code of a run that made several measurements. 2 outranks 1: a run that could not measure one of its
    questions must not come back looking like a measured verdict."""
    codes = [c for c in codes if c]
    return 2 if 2 in codes else (1 if codes else 0)


def _rows(text):
    """The rows of a baseline: no comments, no header line, no blanks. One parser for both sides of the comparison
    below, so a difference is a difference in the debt and not in how two readers strip a file."""
    return [l.strip() for l in text.splitlines() if l.strip() and not l.startswith('#') and l.strip() != 'path']


def _baseline_shrink(root, base_arg=None):
    """The baseline may only shrink, measured against the same file at the push's base commit.

    2026-12-29 (main): the sweep compares the baseline with the TREE, and that catches a row for a directory that is
    not there (stale) and a directory the baseline does not name (new). It cannot catch the pair: a push that creates
    a packet-shaped directory AND writes its row in the same commit. Croupier proved that on 7b892564d in a clean
    worktree - shaped 762, shaped_without_manifest 593, `PACKET_MANIFEST_BASELINE ok=593 unchanged`, rc=0 - so the
    gate stayed green while the debt it exists to refuse grew by one. The only guard was that a row must name a real
    shaped directory, and "create the directory, then write its row" defeats that completely.

    So the direction is measured against a COMMIT, not against a number written in the file. The rows on disk are
    compared with the rows of the same path at the push's base: a row that was not there is RED and is named; a row
    that is gone is the desired direction; equal is fine. The asymmetry is the point - the data can only shrink, so
    raising the ceiling takes a change to this script, which is reviewed, rather than an edit to a data file that the
    gate then reads as its own permission.

    This is the shape of tools/check-baseline-shrinks.py, copied rather than invented beside it: same base resolution,
    same line-set comparison (so a swap cannot pass by keeping the count equal), same added/removed counts printed on
    every run. It is deliberately NOT the shape of tools/landing-baseline.txt's `# count=` ceiling, which sits in the
    data file it constrains and can therefore be raised by the same edit that raises the debt.

    Base: GATE_BASE_SHA when tools/bridge-prepush.sh exports it (the resolved remote tip, the push's base), else
    --base, else origin/main. A base that does not resolve is NOT_RUN with rc=2: a direction nobody measured must not
    print a verdict. A tree with no commit at all has no base and is named, not failed, the way the tracked check is.
    """
    rel = 'architecture/packet-manifest-baseline.tsv'
    path = root / 'architecture' / 'packet-manifest-baseline.tsv'
    base = base_arg or os.environ.get('GATE_BASE_SHA') or 'origin/main'
    head = subprocess.run(['git', '-C', str(root), 'rev-parse', '--verify', 'HEAD'], capture_output=True, text=True)
    if head.returncode != 0 or not head.stdout.strip():
        print('PACKET_MANIFEST_BASELINE_SHRINK_NOT_RUN reason=no-git-checkout (no commit holds this tree, so there is no '
              'base to compare the baseline against; this is the lab-box case, and it is named rather than failed)')
        return 0
    r = subprocess.run(['git', '-C', str(root), 'rev-parse', '--verify', '%s^{commit}' % base],
                       capture_output=True, text=True)
    if r.returncode != 0 or not r.stdout.strip():
        print('PACKET_MANIFEST_BASELINE_SHRINK_NOT_RUN base=%s does not resolve in this checkout, so whether the '
              'baseline grew was not measured; fix with: git fetch origin (or name the base with --base <ref>)' % base)
        return 2
    sha = r.stdout.strip()
    at_base = subprocess.run(['git', '-C', str(root), 'show', '%s:%s' % (sha, rel)], capture_output=True, text=True)
    try:
        after = _rows(path.read_text(encoding='utf-8'))
    except OSError:
        print('PACKET_MANIFEST_BASELINE_SHRINK_MISSING path=%s is in %s and not in the tree; deleting a baseline is not '
              'the direction it may move in' % (rel, sha[:12]))
        return 1
    if at_base.returncode != 0:
        print('PACKET_MANIFEST_BASELINE_SHRINK_NEW rows_pushed=%d - %s is not in %s, so this push creates the baseline '
              'and there is nothing to shrink from' % (len(after), rel, sha[:12]))
        return 0
    before = _rows(at_base.stdout)
    added = [x for x in after if x not in set(before)]
    removed = [x for x in before if x not in set(after)]
    print('PACKET_MANIFEST_BASELINE_SHRINK path=%s base=%s@%s rows_base=%d rows_pushed=%d added=%d removed=%d'
          % (rel, base, sha[:12], len(before), len(after), len(added), len(removed)))
    if added:
        print('PACKET_MANIFEST_BASELINE_GREW n=%d row(s) in %s were not in that file at %s: rows_base=%d '
              'rows_pushed=%d. The baseline may only shrink, so a packet-shaped directory that appears with its row in '
              'the same push is refused here instead of being read back as an unchanged fact of the tree.'
              % (len(added), rel, sha[:12], len(before), len(after)))
        for x in added[:20]:
            print('  baseline_added %s remedy: give that directory a MANIFEST.tsv, or stop carrying a TASK.md there; a '
                  'deliberate rise is a change to this script, not an edit to this file' % x)
        if len(added) > 20:
            print('  baseline_added ... and %d more' % (len(added) - 20))
        return 1
    if removed:
        # 2026-12-29 (main, measured on the real tree): a lone row removal is NOT a green path, and this line used to
        # say "debt paid" as though it were. The sweep's PACKET_MANIFEST_SHAPED_NEW rule fires while the directory is
        # still packet-shaped with no MANIFEST.tsv, so the run exits red although the baseline moved the right way. This
        # line reports the DIRECTION and names the rule that owns the verdict, so nobody has to derive which is which;
        # my green arm was a directory that was deleted, which is why the two rules never disagreed in it.
        print('PACKET_MANIFEST_BASELINE_SHRUNK rows_base=%d rows_pushed=%d removed=%d - the baseline moved in the only '
              'direction it may move, and %d is the count this push leaves behind. This line is the direction, not the '
              'verdict: a row removed while its directory is still packet-shaped with no MANIFEST.tsv leaves the run red '
              'on PACKET_MANIFEST_SHAPED_NEW, which owns that outcome, and the removal is green only when the directory '
              'also stops being packet-shaped or is deleted'
              % (len(before), len(after), len(removed), len(after)))
        return 0
    print('PACKET_MANIFEST_BASELINE_SHRINK_OK rows_base=%d rows_pushed=%d unchanged' % (len(before), len(after)))
    return 0


CARD_MARKERS = ("TASK.md", "SPEC.md", "SPEC.json", "LANDING.txt")
FLAGS = {"--all", "--root", "--changed", "--write-baseline", "--base"}
argv = sys.argv[1:]
# An argument this gate does not understand is refused, never interpreted (rule 17, main 2026-12-23 13:09).
_bad = [a for a in argv if a.startswith("--") and a not in FLAGS]
if _bad:
    print("BAD_ARG %s: this gate understands --all, --root, --changed, --write-baseline and --base and does not "
          "understand %s, so it did not run"
          % (__file__.rsplit("/", 1)[-1], ", ".join(_bad)))
    sys.exit(2)
sweep = "--all" in argv
changed = "--changed" in argv
write_baseline = "--write-baseline" in argv
base_arg = None
if "--base" in argv:
    if argv.index("--base") + 1 >= len(argv):
        print("BAD_ARG check-packet-manifest.py: --base needs a ref, so it did not run")
        sys.exit(2)
    base_arg = argv[argv.index("--base") + 1]
root = pathlib.Path(argv[argv.index("--root") + 1]) if "--root" in argv else pathlib.Path(__file__).resolve().parent.parent
if "--root" in argv and argv.index("--root") + 1 >= len(argv):
    print("BAD_ARG check-packet-manifest.py: --root needs a directory, so it did not run")
    sys.exit(2)
if "--root" in argv and not root.is_dir():
    # A root that is not there is a bad argument, not a tree with no packets. It used to die in the git listing with
    # a FileNotFoundError; the legitimate work this must not refuse is a root that exists and holds no packet.
    print("PACKET_MANIFEST_ROOT_NOT_FOUND %s - the root named is not a directory, so nothing was read" % root)
    sys.exit(1)
dirs = [a for i, a in enumerate(argv)
        if not a.startswith("--") and not (i and argv[i - 1] in ("--root", "--base"))]
# The direction of the baseline is measured before any scope is read, because it is not a fact about a packet: it is a
# fact about this push. A push that carries only the baseline file has no packet to answer for and still has to answer
# for the row it added, so the code travels with every exit below, including the one that says nothing was measured.
shrink_rc = _baseline_shrink(root, base_arg)
if changed:
    # 2026-12-29 (main): the population a push is answerable for - the packet directories THIS push changes. Until now
    # the gate had --all and a named directory, so "the packets this push carries" was a population nobody could ask
    # for, and a tool with no such mode is a sweep: the two manifest defects it found today were both mine, and I saw
    # them only because I ran it by hand after the push that made them. A push carrying no packet has nothing to answer
    # for and says so with its scope on the line - which is not the same sentence as measured and clean.
    import subprocess as _sp
    _spec = os.environ.get("CUT_REF_RANGE") or (
        "%s...HEAD" % os.environ["GATE_BASE_SHA"] if os.environ.get("GATE_BASE_SHA") else "HEAD~1...HEAD")
    _out = _sp.run(["git", "diff", "--name-only", _spec], cwd=str(root), capture_output=True, text=True).stdout
    _dirs = set()
    for _line in _out.split("\n"):
        _parts = _line.split("/")
        if len(_parts) >= 3 and _parts[0] == "packets":
            # THE PACKET IS THE NEAREST DIRECTORY THAT CARRIES A MANIFEST.tsv (main, 2026-12-30 10:20): a card nested
            # one level deeper than packets/<dia>/<card>/ made the fixed three-part cut name its container, and the
            # gate then refused `packets/<dia>/cards` for a MANIFEST it was never meant to hold. Walking up to the
            # nearest manifest reads the nested layout and the flat one with one rule.
            _cand = root / "/".join(_parts[:-1])
            _chosen = None
            while str(_cand).startswith(str(root / "packets")) and _cand != root / "packets":
                if (_cand / "MANIFEST.tsv").exists():
                    _chosen = _cand
                    break
                _cand = _cand.parent
            if _chosen is None:
                _chosen = root / "/".join(_parts[:3])
            # IS IT A CARD (main, 2026-12-31 14:34). --changed fell back to packets/<stamp>/<name> for any changed path
            # under packets/, so a payload subdirectory with no card identity was measured as a packet and demanded a
            # MANIFEST.tsv - and giving it one made two other gates read it as a newly cut card. The marker set is the
            # one cut-is-queued uses; a directory that carries none of these is not a card and is not this gate's.
            if _chosen.is_dir() and any((_chosen / _m).is_file() for _m in CARD_MARKERS):
                _dirs.add(_chosen)
    dirs = sorted(str(d) for d in _dirs)
    if not dirs:
        print("PACKET_MANIFEST_NOTHING_TO_MEASURE scope=changed packets=0 - this push carries no packet, so this gate "
              "measured nothing; that is not the same sentence as measured and clean")
        sys.exit(shrink_rc)
    # ONE DEFINITION, TWO SCOPES (main, 2026-12-29 19:46). --all treated a packet-shaped directory with no
    # MANIFEST.tsv as a baselined fact and --changed refused the same directory by name, so the gate answered yes in
    # one scope and no in the other over one tree - a gate that answers both ways answers nothing. The baseline file
    # is now the single arbiter in both scopes: a directory it names is known here too and is printed as known, not
    # refused; a directory it does not name is red, and the red names the directory, what is missing, and the two
    # ways out. The definition is the sweep's own - a directory under packets/ that carries a TASK.md, at any depth,
    # and no MANIFEST.tsv - so the two scopes cannot drift apart on what "packet-shaped" means.
    _baseline_file = root / 'architecture' / 'packet-manifest-baseline.tsv'
    _baseline = set()
    if _baseline_file.is_file():
        _baseline = {l.strip() for l in _baseline_file.read_text(encoding="utf-8").splitlines()
                     if l.strip() and not l.startswith("#") and l.strip() != "path"}
    _shaped_known, _shaped_new = [], []
    for _d in dirs:
        _dp = pathlib.Path(_d)
        if not (_dp / 'TASK.md').is_file() or (_dp / 'MANIFEST.tsv').is_file():
            continue
        _rel = str(_dp.relative_to(root))
        (_shaped_known if _rel in _baseline else _shaped_new).append(_rel)
    if _shaped_known:
        print("PACKET_MANIFEST_SHAPED_BASELINED n=%d packet-shaped director%s this push touches carries no "
              "MANIFEST.tsv and the baseline names %s, so %s a known fact of the tree and not this push's defect"
              % (len(_shaped_known), "y" if len(_shaped_known) == 1 else "ies",
                 "it" if len(_shaped_known) == 1 else "them", "it is" if len(_shaped_known) == 1 else "they are"))
        for _name in _shaped_known:
            print("  shaped_baselined %s" % _name)
    rc_changed = 0
    if _shaped_new:
        print("PACKET_MANIFEST_SHAPED_NEW scope=changed n=%d director%s became packet-shaped with no MANIFEST.tsv and "
              "the baseline does not name %s" % (len(_shaped_new), "y" if len(_shaped_new) == 1 else "ies",
                                                 "it" if len(_shaped_new) == 1 else "them"))
        for _name in _shaped_new:
            print("  shaped_without_manifest %s missing=MANIFEST.tsv remedy: derive it from this directory's bytes, "
                  "or stop carrying a TASK.md here" % _name)
        rc_changed = 1
    dirs = [d for d in dirs if str(pathlib.Path(d).relative_to(root)) not in set(_shaped_known)]
else:
    rc_changed = 0
rc = rc_changed
rows_named = 0
for arg in dirs:
    _rc, _rows = check(pathlib.Path(arg), 'dir')
    rc |= _rc
    rows_named += _rows
if sweep:
    # The sweep is the number the pass line could not give before: how many packets the tree holds and how many
    # manifest rows they carry, beside whatever directory was named on the command line.
    # What counts as a packet (2026-12-25, main): a directory at a packet path, `packets/dia-<date>-<hhmm>/<card>`,
    # and not a MANIFEST.tsv that happens to sit inside one. The sweep used to rglob for every MANIFEST.tsv, so a
    # fixture tree shaped like packets (1ns-bridge-ledger-audit-01's own files/audit/fixture/tree/packets/dia-1/pk-a
    # and pk-b) and a nested card directory (cards/middots-main-sha-ref-binding) were counted as packets and failed
    # against their own inner manifests - a MISSING and an UNLISTED that belong to the fixture's shape, not to a
    # broken record. The population is the same two-level glob the regenerator writes, so the two tools count the
    # same packets; anything deeper is named on its own line rather than dropped in silence.
    # ONE DEFINITION, and it is the one a reader would use: a packet-shaped directory is a directory under packets/
    # that carries a TASK.md, at any depth. Measured 2026-12-29: `packets=` counted only directories that already had
    # a MANIFEST.tsv, so a packet-shaped directory without one was invisible to the sweep and `not_checked=0` said the
    # tree was clean - while --changed refused exactly those directories. Two definitions, one green and one red, over
    # the same tree.
    # A path under a `files/` component is PAYLOAD, never a packet: a packet's own fixture tree can be shaped like
    # packets/ all the way down (1ns-bridge-ledger-audit-01 ships files/audit/fixture/tree/packets/dia-1/pk-a and
    # pk-b, each with a TASK.md and a MANIFEST.tsv of made-up bytes). Measured 2026-12-29: without this exclusion the
    # any-depth definition counted those two fixtures as packet-shaped directories and put them in the baseline.
    shaped_all = sorted(p for p in (root / 'packets').rglob('*')
                        if p.is_dir() and (p / 'TASK.md').is_file() and 'files' not in p.relative_to(root / 'packets').parts)
    # The CHECKED population is every directory that carries a MANIFEST.tsv, whatever else it holds: a packet that
    # ships a SPEC.md and no TASK.md is still a packet with a manifest to check, and the first cut of this patch
    # narrowed the population to the shaped ones and dropped 255 manifested packets out of the sweep (measured
    # 2026-12-29: packets=422 became 167).
    # The CHECKED population stays the two-level glob the regenerator writes (packets/dia-<date>-<hhmm>/<card>), so
    # this gate and the writer count the same packets and a clean tree stays green. Directories deeper than that which
    # carry a MANIFEST.tsv are NAMED on their own line below, with their own bad count, so nothing disappears silently
    # and nothing pre-existing turns the gate red on a tree nobody touched.
    packets = sorted(p for p in (root / 'packets').glob('dia-*/*') if p.is_dir() and (p / 'MANIFEST.tsv').is_file())
    shaped_without = [p for p in shaped_all if not (p / 'MANIFEST.tsv').is_file()]
    _pk_set = set(packets)
    nested = sorted((m.parent for m in (root / 'packets').rglob('MANIFEST.tsv') if m.parent not in _pk_set),
                    key=lambda p: str(p))
    bad_packets = 0
    rows_tree = 0
    present_tree = removed_tree = missing_tree = never_carried_tree = derived_state_tree = unclassified_tree = 0
    tracked_ok_tree = tracked_untracked_tree = 0
    tracked_not_checked_tree = 0
    recorded_uncommitted_tree = 0
    prefix_duplicate_tree = 0
    bytes_elsewhere_tree = 0
    readback_compared_tree = 0
    readback_mismatch_tree = 0
    raw_bytes_elsewhere = 0
    for packet in packets:
        # Only the failures are named here; a sweep that printed 423 pass lines would bury them.
        _buf = io.StringIO()
        _out = sys.stdout
        sys.stdout = _buf
        try:
            _rc, _rows = check(packet, 'tree')
        finally:
            sys.stdout = _out
        rows_tree += _rows
        _text = _buf.getvalue()
        # Cross-check, because a total a reader quotes must be the sum of the lines it printed. On 2026-12-25 the
        # tree line read bytes_elsewhere=1 while the same run's per-packet lines summed to 11, and the number sat in
        # a report as "treat 11 as the real one" - a claim with a reader and no date (main). So the aggregate is
        # recomputed from the raw text with a regex, independently of the dict parse, and a disagreement is red and
        # names the packet: a total that silently disagrees with its own lines is worse than no total, because it is
        # the one a reader quotes.
        for _m in re.finditer(r"\bbytes_elsewhere=(\d+)", _text):
            raw_bytes_elsewhere += int(_m.group(1))
        for _line in _text.splitlines():
            if _line.startswith(("PACKET_MANIFEST_OK", "PACKET_MANIFEST_FAIL")) and " present=" in _line:
                _f = dict(f.split("=", 1) for f in _line.split() if "=" in f)
                present_tree += int(_f.get("present", 0))
                removed_tree += int(_f.get("removed", 0))
                never_carried_tree += int(_f.get("never_carried", 0))
                derived_state_tree += int(_f.get("derived_state_rows", 0))
                unclassified_tree += int(_f.get("unclassified", 0))
                tracked_ok_tree += int(_f.get("tracked_ok", 0))
                tracked_untracked_tree += int(_f.get("tracked_untracked", 0))
                tracked_not_checked_tree += int(_f.get("tracked_not_checked", 0))
                recorded_uncommitted_tree += int(_f.get("recorded_uncommitted", 0))
                prefix_duplicate_tree += int(_f.get("prefix_duplicate", 0))
                bytes_elsewhere_tree += int(_f.get("bytes_elsewhere", 0))
                readback_compared_tree += int(_f.get("readback_compared", 0))
                readback_mismatch_tree += int(_f.get("readback_mismatch", 0))
            elif _line.startswith("MISSING ") and "state=present" in _line:
                missing_tree += 1
        if _rc:
            bad_packets += 1
            rc |= _rc
            sys.stdout.write(_buf.getvalue())
    print("PACKET_MANIFEST_STATES scope=tree present=%d removed_by_rule=%d never_carried=%d derived_state_rows=%d "
          "unclassified=%d "
          "missing_unexplained=%d recorded_uncommitted=%d prefix_duplicate=%d bytes_elsewhere=%d"
          % (present_tree, removed_tree, never_carried_tree, derived_state_tree, unclassified_tree, missing_tree,
             recorded_uncommitted_tree,
             prefix_duplicate_tree, bytes_elsewhere_tree))
    # READBACK, at the tree. A zero here means the manifest column and this tree agree row for row, and it says how
    # many rows it compared so a reader can tell a clean readback from a readback that examined nothing.
    if raw_bytes_elsewhere != bytes_elsewhere_tree:
        rc |= 1
        print("MANIFEST_AGGREGATE_MISMATCH bytes_elsewhere: the packet lines say %d and this line aggregated %d - a "
              "total that disagrees with the lines it printed is not a total" % (raw_bytes_elsewhere, bytes_elsewhere_tree))
    print("PACKET_MANIFEST_READBACK scope=tree compared=%d mismatches=%d" % (readback_compared_tree, readback_mismatch_tree))
    if readback_mismatch_tree:
        rc |= 1
    # 2026-12-25 (main): a rule that reports nothing when it passes is a rule nobody can tell is running.
    print("PRESENT_TRACKED scope=tree ok=%d untracked=%d" % (tracked_ok_tree, tracked_untracked_tree))
    _excl_dirs = len(nested) if nested else 0
    _excl_lines = 0
    if nested:
        # Named AND measured. "Not counted as a packet" must not mean "not looked at": a directory deeper than a packet
        # path that carries a MANIFEST.tsv is outside the checked population (the population stays the one the
        # regenerator writes, so this gate and the writer count the same packets), but a reader has to see what the
        # sweep left out and whether any of it disagrees with itself. Measured 2026-12-29 at 8d8ad4e63: 10 such
        # directories - 2 are fixture trees inside a packet's own files/, 8 are a cards/ layout - and 4 of the 10
        # carry a real disagreement between live bytes and their own manifest.
        _nested_bad = 0
        _nested_named = []
        _nested_evidence = []
        for _d in nested:
            _buf = io.StringIO()
            _out = sys.stdout
            sys.stdout = _buf
            try:
                _rc, _ = check(_d, 'tree')
            finally:
                sys.stdout = _out
            if _rc:
                _nested_bad += 1
                # A directory counted `bad` must not be silent: the lines that made it bad are printed under the
                # summary, indented, so the word `bad` is never a verdict without its evidence (main, 2026-12-29).
                _nested_evidence.append((_d.relative_to(root), _buf.getvalue()))
            _nested_named.append("%s=%s" % (_d.relative_to(root), "bad" if _rc else "ok"))
        print("PACKET_MANIFEST_NOT_A_PACKET dirs=%d bad=%d - these carry a MANIFEST.tsv deeper than a packet path and "
              "are NOT counted as packets: %s" % (len(nested), _nested_bad, ", ".join(_nested_named)))
        for _rel, _txt in _nested_evidence:
            for _line in _txt.splitlines():
                if _line.strip():
                    print("  not_a_packet %s: %s" % (_rel, _line.strip()))
                    _excl_lines += 1
    # 2026-12-25 (main): a sweep run while a write is in progress reports a tree that was changing underneath it, and
    # the desk read one such total as a state (4587 rows for a tree that held 4588). Every sweep now stamps the
    # revision it read and how many paths under packets/ were uncommitted when it read them.
    stamp = ""
    rev = subprocess.run(["git", "rev-parse", "--short", "HEAD"], capture_output=True, text=True, cwd=str(root))
    dirty = subprocess.run(["git", "status", "--porcelain", "packets"], capture_output=True, text=True, cwd=str(root))
    if rev.returncode == 0 and rev.stdout.strip():
        stamp = " rev=%s" % rev.stdout.strip()
        if dirty.returncode == 0:
            n = len([l for l in dirty.stdout.split("\n") if l.strip()])
            stamp += " dirty=%d" % n
            if n:
                print("PACKET_MANIFEST_SWEEP_DIRTY %d path(s) under packets/ were uncommitted when this sweep read "
                      "them, so these totals describe a working tree and not a revision" % n)
    else:
        stamp = " rev=none"
    # A packet outside any git checkout is a normal state on a lab box, so it must not fail the run - and it must
    # not pass silently either (main, 2026-12-25). It is counted on the verdict line, the same line a reader takes the
    # OK from, with the reason. And the exemption is scoped: in a tree that has a checkout, a packet that comes back
    # not-checked is not a normal state - it is a packet the gate could not place in a tree it could see, a finding.
    have_checkout = rev.returncode == 0 and bool(rev.stdout.strip())
    gap = " checked=%d not_checked=%d" % (len(packets) - tracked_not_checked_tree, tracked_not_checked_tree)
    if tracked_not_checked_tree:
        gap += " reason=no-git-checkout"
    if tracked_not_checked_tree and have_checkout:
        print("PACKET_MANIFEST_NOT_PLACED %d packet(s) came back not-checked in a tree that has a checkout (%s), so "
              "the gate could not place them in a tree it could see" % (tracked_not_checked_tree, rev.stdout.strip()))
        bad_packets += tracked_not_checked_tree
    # SHAPED BUT NOT MANIFESTED, and it is not the same population as `not_checked`. `not_checked` is "I read this
    # packet and could not place it in a tree I could see"; this is "this directory is a packet by the tree's own shape
    # and it carries no MANIFEST.tsv at all". Folding the second into the first hides it, which is what happened on
    # 2026-12-29: --all printed not_checked=0 over a tree where --changed refused three directories by name.
    shaped_rel = [str(p.relative_to(root)) for p in shaped_without]
    baseline_file = root / 'architecture' / 'packet-manifest-baseline.tsv'
    if write_baseline:
        lines = [
            "# packet-shaped directories with no MANIFEST.tsv, measured 2026-12-29 at %s." % _measured_ref(root),
            "# Definition, and it is the only one this gate uses: a packet-shaped directory is a directory under",
            "# packets/ that carries a TASK.md, at ANY depth. A directory that also carries MANIFEST.tsv is not here.",
            "# Three numbers, because one is not enough: shaped=%d manifested=%d shaped_without_manifest=%d."
            % (len(shaped_all), len(packets), len(shaped_rel)),
            "# Regenerate with: python3 tools/check-packet-manifest.py --all --write-baseline",
            "# This file only shrinks, and the gate measures the direction rather than trusting this sentence: it compares these",
            "# rows with the same path at the push's base commit (GATE_BASE_SHA, else --base, else origin/main) and refuses a row",
            "# that was not there (PACKET_MANIFEST_BASELINE_GREW, with rows_base beside rows_pushed). A deliberate rise is a change",
            "# to tools/check-packet-manifest.py, which is reviewed; it is not an edit here. A line that no longer describes the",
            "# tree is a stale line and fails the sweep.",
            "path",
        ]
        lines.extend(shaped_rel)
        baseline_file.parent.mkdir(parents=True, exist_ok=True)
        baseline_file.write_text("\n".join(lines) + "\n", encoding="utf-8")
        print("PACKET_MANIFEST_BASELINE_WRITTEN path=%s shaped=%d manifested=%d shaped_without_manifest=%d"
              % (baseline_file.relative_to(root), len(shaped_all), len(packets), len(shaped_rel)))
        # The shrink verdict above compared the file as it stood before this write. Said out loud, because a run that
        # writes a bigger file and prints the previous file's direction is a run whose two numbers describe two files.
        print("PACKET_MANIFEST_BASELINE_WRITTEN_SHRINK_CHECK compared the file before this write; the next run and the "
              "push measure this one")
    else:
        print("PACKET_MANIFEST_SHAPED scope=tree shaped=%d manifested=%d shaped_without_manifest=%d"
              % (len(shaped_all), len(packets), len(shaped_rel)))
        baseline = set()
        if baseline_file.is_file():
            baseline = {l.strip() for l in baseline_file.read_text(encoding="utf-8").splitlines()
                        if l.strip() and not l.startswith("#") and l.strip() != "path"}
        if not baseline_file.is_file():
            print("PACKET_MANIFEST_BASELINE absent: %d packet-shaped director%s carries no MANIFEST.tsv and there is no "
                  "baseline naming them; write it with: python3 tools/check-packet-manifest.py --all --write-baseline"
                  % (len(shaped_rel), "y" if len(shaped_rel) == 1 else "ies"))
            # An absent baseline is not a clean tree: it is the scope that refuses in --changed answering yes here.
            rc |= 1
            for name in shaped_rel[:20]:
                print("  shaped_without_manifest %s" % name)
        else:
            new = sorted(set(shaped_rel) - baseline)
            stale = sorted(baseline - set(shaped_rel))
            if new:
                print("PACKET_MANIFEST_SHAPED_NEW n=%d director%s became packet-shaped with no MANIFEST.tsv and the "
                      "baseline does not name %s" % (len(new), "y" if len(new) == 1 else "ies",
                                                     "it" if len(new) == 1 else "them"))
                for name in new:
                    print("  shaped_without_manifest %s missing=MANIFEST.tsv remedy: derive it from this directory's "
                          "bytes, or stop carrying a TASK.md here" % name)
                rc |= 1
            if stale:
                print("PACKET_MANIFEST_BASELINE_STALE n=%d line(s) no longer describe the tree; delete them, because "
                      "this baseline only shrinks" % len(stale))
                for name in stale[:20]:
                    print("  baseline_stale %s" % name)
                rc |= 1
            if not new and not stale:
                print("PACKET_MANIFEST_BASELINE ok=%d unchanged" % len(baseline))
    if bad_packets:
        print("PACKET_MANIFEST_FAIL scope=tree packets=%d rows=%d bad_packets=%d%s excluded=%d dirs=%d lines not_measured root=%s%s"
              % (len(packets), rows_tree, bad_packets, gap, _excl_dirs, _excl_lines, root, stamp))
    else:
        # A sweep that leaves directories out says how many, and how many lines it printed about them, on the same
        # line as its verdict: an exclusion a reader has to reconstruct from the lines above is a number nobody can
        # quote (main, 2026-12-30 07:08). not_measured, because these directories are outside the checked population.
        print("PACKET_MANIFEST_OK scope=tree packets=%d rows=%d%s excluded=%d dirs=%d lines not_measured root=%s%s"
              % (len(packets), rows_tree, gap, _excl_dirs, _excl_lines, root, stamp))
if not dirs and not sweep:
    # 2026-12-25 (main): with no argument this gate printed nothing and exited 0, so "no packet in scope" and
    # "every packet clean" were the same output. The empty scope is named with its count and its own token, the way
    # PACKET_BASE_NO_CUT and PACKET_NO_BASE_BYTES_NOTHING already are.
    # A named directory that is not there is a bad argument, not an empty scope. The legitimate work this must not
    # refuse: no directory named at all with --all, which sweeps the tree, and a directory that exists and holds no
    # packet - that one is still NOTHING and still exits 0, because it measured and the scope was empty.
    named_missing = [d for d in dirs if not pathlib.Path(d).is_dir()]
    if named_missing:
        for d in named_missing:
            print("PACKET_MANIFEST_PATH_NOT_FOUND %s - the packet directory named is not in the tree, so nothing was read" % d)
        sys.exit(1)
    print("PACKET_MANIFEST_NOTHING scope=none packets=0 rows=0 (no packet in scope: name packet directories, or --all for the tree)")
sys.exit(_verdict(rc, shrink_rc))
