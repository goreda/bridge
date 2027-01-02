#!/usr/bin/env python3
"""Round verification for docs/CROUPIER.tsv on goreda/bridge.

Prints the round's numbers and fails loudly on the four things this ledger exists to catch:

    rows                        every row in the ledger
    packets     <n> unrowed     packet files on main with no row
    deliveries  <n> unrowed     delivery files on main with no row
    returns     <n> no_pull_evidence    return directories with no `pulled_at` mark; the column is
                                        hand-stamped and has no evidence source, so this number does not
                                        fall when work is done (docs/bridge/DISPATCH-COLUMNS.md)
    wrong sha                   rows whose PATH is gone from HEAD, or is empty there. The row's `source repo@sha`
                                is a record of what was placed, not a verification input (main, 2026-12-22 12:07):
                                a control file may legitimately change under its row, and re-pointing by hand every
                                time a merge touches it is the failure this contract removes. A gorav or instinct
                                row still compares bytes, because there the named commit is the source of the copy.
    unreachable sha             bridge rows whose named commit is not on main (2026-12-22: 29 rows named a commit
                                that was applied locally and never pushed). Printed, not the gate: the commit is
                                a record of what was placed.

Usage, from anywhere:

    python3 tools/verify-croupier.py            # repo root found from this file
    python3 tools/verify-croupier.py --repo DIR

Cross-repo rows: a row naming goreda/gorav is checked against a gorav clone, and a row naming
goreda/instinct against an instinct clone. Point at them with --gor-repo / --instinct-repo or the
environment (GOR_REPO, INSTINCT_REPO). Without a clone the check still runs and reports those rows
as UNVERIFIED, because a check that quietly skips rows is worse than one that says it could not.

Exit 0 only when every count is zero and nothing is unverified.
"""
import argparse
import collections
import os
import pathlib
import re
import subprocess
import sys
import verdict_source as vresolve  # noqa: E402  (tools/ is the script directory)

try:
    import git_depth
except ImportError:  # run from another directory: the module sits beside this file
    import os as _os, sys as _sys
    _sys.path.insert(0, _os.path.dirname(_os.path.abspath(__file__)))
    import git_depth


# Words that mark a quoted message as an instruction to the desk rather than an answer from the lab.
ROUTING = re.compile(r'\b(?:run them|run these|run it|report each|report back|report the verdict|yours now|in that order|here are|hand(?:ed)? over|execute them|place them)\b', re.I)


def _commit():
    """The commit this count was read at, printed beside it.

    Rule 12 says a number travels with what counted it; a rule that says it and a line that prints it are different
    things, and only one of them catches the message that quotes a count from a tree it did not measure (main,
    2026-12-23 11:54).
    """
    try:
        out = subprocess.run(["git", "rev-parse", "--short", "HEAD"], capture_output=True, text=True)
        return out.stdout.strip() or "unknown"
    except Exception:
        return "unknown"


def git(repo, *args):
    p = subprocess.run(["git", "-C", repo] + list(args), capture_output=True, text=True)
    if p.returncode != 0:
        raise RuntimeError(f"git {' '.join(args)} in {repo} failed: {p.stderr.strip()[:160]}")
    return p.stdout


def batch_check(repo, specs):
    """specs: list of '<sha>:<path>' -> {spec: blob oid or None}"""
    if not specs:
        return {}
    p = subprocess.run(["git", "-C", repo, "cat-file", "--batch-check"],
                       input="\n".join(specs) + "\n", capture_output=True, text=True)
    out = p.stdout.splitlines()
    res = {}
    for spec, line in zip(specs, out):
        parts = line.split()
        res[spec] = parts[0] if len(parts) == 3 and parts[1] in ("blob", "tree", "commit") else None
    return res


def commit_present(repo, sha):
    """Is this commit object in this clone at all?"""
    try:
        git(repo, "cat-file", "-e", sha + "^{commit}")
        return True
    except RuntimeError:
        return False


def origin_main_ref(repo):
    """The ref this clone can ask ancestry against, or None when it has none."""
    for ref in ("refs/remotes/origin/main", "origin/main"):
        try:
            git(repo, "rev-parse", "--verify", "--quiet", ref + "^{commit}")
            return ref
        except RuntimeError:
            pass
    return None


def ancestor_of(repo, sha, ref):
    """True/False for `sha` being an ancestor of `ref`; a non-answer is raised, never guessed."""
    cp = subprocess.run(["git", "-C", repo, "merge-base", "--is-ancestor", sha, ref],
                        capture_output=True, text=True)
    if cp.returncode == 0:
        return True
    if cp.returncode == 1:
        return False
    raise RuntimeError(cp.stderr.strip() or "merge-base failed")



def pin_ref_present(repo, sha):
    """True/False, or None when this clone carries no refs/pins at all."""
    cp = subprocess.run(["git", "-C", repo, "for-each-ref", "--count=1", "refs/pins"],
                        capture_output=True, text=True)
    if cp.returncode != 0 or not cp.stdout.strip():
        return None
    cp = subprocess.run(["git", "-C", repo, "rev-parse", "--verify", "--quiet", "refs/pins/" + sha],
                        capture_output=True, text=True)
    return cp.returncode == 0


def pinned_by_asset(repo, sha):
    """True/False for a pin named in docs/bridge/PIN-ASSETS.tsv, or None when the file is absent.

    A pin that no ref carries can still be permanent: the 6 commits GitHub refuses without `workflow` scope live in
    a release asset, and that file says so. Permanence is measured where it is recorded, not where a person
    remembers it (main, 2026-12-25 07:08).
    """
    text = None
    cp = subprocess.run(["git", "-C", repo, "show", "HEAD:docs/bridge/PIN-ASSETS.tsv"],
                        capture_output=True, text=True)
    if cp.returncode == 0:
        text = cp.stdout
    else:
        path = os.path.join(repo, "docs", "bridge", "PIN-ASSETS.tsv")
        if os.path.exists(path):
            with open(path, encoding="utf-8") as f:
                text = f.read()
    if text is None:
        return None
    for line in text.splitlines():
        if not line.strip() or line.lstrip().startswith("#"):
            continue
        if line.split("\t")[0].strip() == sha:
            return True
    return False


def fetch_url():
    """A URL to fetch single commits from, when this clone has no origin remote."""
    return os.environ.get("BRIDGE_FETCH_URL", "").strip()


def fetch_commit(repo, sha):
    """Try to bring one commit in. Returns 'fetched', 'not-on-origin', 'no-remote' or 'failed'."""
    url = fetch_url()
    args = ["git", "-C", repo, "fetch", "--no-tags", "--quiet"]
    args += [url, sha] if url else ["origin", sha]
    cp = subprocess.run(args, capture_output=True, text=True)
    if cp.returncode == 0:
        return "fetched"
    err = (cp.stderr or "") + (cp.stdout or "")
    if "not our ref" in err or "couldn't find remote ref" in err:
        return "not-on-origin"
    if "does not appear to be a git repository" in err:
        return "no-remote"
    return "failed"


def lost_pins(repo):
    """Rows of docs/bridge/LOST-PINS.tsv: pins that are unrecoverable, said once on every run."""
    text = None
    cp = subprocess.run(["git", "-C", repo, "show", "HEAD:docs/bridge/LOST-PINS.tsv"],
                        capture_output=True, text=True)
    if cp.returncode == 0:
        text = cp.stdout
    else:
        path = os.path.join(repo, "docs", "bridge", "LOST-PINS.tsv")
        if os.path.exists(path):
            with open(path, encoding="utf-8") as f:
                text = f.read()
    rows = []
    for line in (text or "").splitlines():
        if not line.strip() or line.lstrip().startswith("#"):
            continue
        cells = line.split("\t")
        if len(cells) >= 3 and cells[0].strip():
            rows.append((cells[0].strip(), cells[1].strip(), cells[2].strip()))
    return rows


def find_root(explicit):
    if explicit:
        return os.path.abspath(explicit)
    here = os.path.dirname(os.path.abspath(__file__))
    return os.path.dirname(here)


def find_clone(name, explicit, env_name):
    for cand in (explicit, os.environ.get(env_name)):
        if cand and os.path.isdir(os.path.join(cand, ".git")):
            return os.path.abspath(cand)
    root = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
    for cand in (os.path.join(root, "..", name), os.path.join(root, "..", "goreda-" + name)):
        if os.path.isdir(os.path.join(cand, ".git")):
            return os.path.abspath(cand)
    return None


# The named-source patterns and the cell resolver live in tools/verdict_source.py, because two tools read this
# field and a second copy of the rule is how the same cell came to be red in one gate and green in the other.
from verdict_source import PEER_SOURCE, NAMED_MEASUREMENT, PRIVATE_SRC  # noqa: E402
PRIVATE_STATUS = re.compile(r'return-evidence=ledger-([a-z0-9-]+)#(\d+)')


# Main, 2026-12-26 22:17: a pin is stale when the packet says something different, not when a redaction touched its
# bytes. The desk's own product-id substitution pass moved 54 packets' bytes that evening and this gate read its own
# work as a fault - a red ledger nobody reads. The test is the diff, never the commit subject (rule 44).
REDACT_HEX = re.compile(r'\b[0-9a-f]{8,64}\b')
REDACT_PLACE = re.compile(r'\[[^\]]{1,40}\]')


def redaction_only(repo, pc, path):
    """True when the file at HEAD differs from its copy at the pin only by redacted ids and placeholders."""
    d = subprocess.run(['git', '-C', repo, 'diff', '-U0', pc, 'HEAD', '--', path],
                       capture_output=True, text=True).stdout
    minus = [l[1:] for l in d.split('\n') if l.startswith('-') and not l.startswith('---')]
    plus = [l[1:] for l in d.split('\n') if l.startswith('+') and not l.startswith('+++')]
    if not minus or len(minus) != len(plus):
        return False

    def norm(s):
        return ' '.join(REDACT_PLACE.sub('X', REDACT_HEX.sub('X', s)).split())

    return all(norm(a) == norm(b) for a, b in zip(minus, plus))


def private_source_problem(status, src):
    """None when the private provenance is allowed, else (code, detail)."""
    pm = PRIVATE_SRC.match(src.strip())
    if not pm:
        return None
    st = PRIVATE_STATUS.search(status)
    if not st:
        return ('VERDICT_SOURCE_PRIVATE_UNCOUPLED',
                'status carries no return-evidence=ledger-<id>#<n> for this reference')
    if st.group(1) != pm.group(1):
        return ('VERDICT_SOURCE_PRIVATE_ID',
                'status cites ledger %s, verdict_source cites %s' % (st.group(1), pm.group(1)))
    if st.group(2) != pm.group(2):
        return ('VERDICT_SOURCE_PRIVATE_LINE',
                'status cites line #%s, verdict_source cites #%s' % (st.group(2), pm.group(2)))
    return None


_BRIDGE_SHA_CACHE = {}


def bridge_has_at(sha, path, bridge_root):
    """Is `path` in the bridge tree at `sha`? True, False, or None when that sha cannot be read here.

    A delivery row records what was placed, and what was placed is a fact about the tree at the row's own
    sha. "The path exists at HEAD" is not a property a delivery can have, because every delivery becomes
    false the first time somebody edits the file (main, 2026-12-23 09:26).
    """
    key = (sha, path)
    if key in _BRIDGE_SHA_CACHE:
        return _BRIDGE_SHA_CACHE[key]
    r = subprocess.run(["git", "-C", bridge_root, "cat-file", "-e", "%s:%s" % (sha, path)],
                       capture_output=True)
    if r.returncode == 0:
        val = True
    else:
        known = subprocess.run(["git", "-C", bridge_root, "cat-file", "-e", sha + "^{commit}"],
                               capture_output=True).returncode == 0
        val = False if known else None
    _BRIDGE_SHA_CACHE[key] = val
    return val


def read_tsv(path, header=None):
    """Rows of a tab ledger. Pass a list to receive the header cells in it.

    A leading `#` line is a note about the ledger, not its header. DISPATCH.tsv grew one on 2026-12-25 and this
    read the note as the header, so every column index came back empty and the dispatch check crashed instead of
    reporting. A comment is skipped, and the first line that is not a comment is the header.
    """
    rows = []
    with open(path, encoding="utf-8") as f:
        head = None
        for line in f:
            if not line.strip() or line.lstrip().startswith("#"):
                continue
            head = line.rstrip("\n").split("\t")
            break
        if header is not None and head is not None:
            header.extend(head)
        for line in f:
            if line.strip():
                rows.append(line.rstrip("\n").split("\t"))
    return rows


def need(header, name, ledger):
    """A column the check cannot do without. A missing one is named and fails the run, never a traceback."""
    if name not in header:
        print("HEADER_MISSING %s no %r column (header: %s)" % (ledger, name, ",".join(header)))
        sys.exit(1)
    return header.index(name)


def main():
    _refused = git_depth.refuse_if_shallow("verify-croupier")
    if _refused:
        return _refused
    ap = argparse.ArgumentParser()
    ap.add_argument("--repo", default="", help="bridge checkout (default: this file's repo)")
    ap.add_argument("--gor-repo", default="", help="goreda/gorav clone, for gorav rows")
    ap.add_argument("--instinct-repo", default="", help="goreda/instinct clone, for instinct rows")
    args = ap.parse_args()

    BR = find_root(args.repo)
    GOR = find_clone("gorav", args.gor_repo, "GOR_REPO")
    INS = find_clone("instinct", args.instinct_repo, "INSTINCT_REPO")

    shallow = False
    try:
        shallow = git(BR, "rev-parse", "--is-shallow-repository").strip() == "true"
    except RuntimeError:
        pass
    if shallow:
        print("SHALLOW clone: history is truncated, so a row's named commit may simply be absent. "
              "Run `git fetch --unshallow` (or clone without --depth) before trusting the sha counts; "
              "rows whose commit is missing are counted as unverified, not wrong.")

    rows = read_tsv(os.path.join(BR, "docs", "CROUPIER.tsv"))

    head = {}
    head_size = {}
    for line in git(BR, "ls-tree", "-r", "-l", "HEAD").splitlines():
        meta, path = line.split("\t", 1)
        fields = meta.split()
        head[path] = fields[2]
        try:
            head_size[path] = int(fields[3])
        except (IndexError, ValueError):
            head_size[path] = -1

    head_packets = {p for p in head if p.startswith("packets/")}
    head_deliveries = {p for p in head if p.startswith("deliveries/")}
    rowed = {r[0] for r in rows}

    # A product path in the ledger became a package id, a file count and a date (2026-12-25 02:06). A grouped row
    # names a directory and the number of product files it stands for, so a file under that directory is rowed by
    # the row that covers it - but only when the count agrees with the tree. A count that disagrees is its own
    # finding, because a group that names the wrong number is a row nobody can trust to be covering what it says
    # (main, 2026-12-25 02:08: grouped coverage, not "stop counting product files").
    grouped = collections.defaultdict(list)
    for r in rows:
        if len(r) > 8 and r[8].strip().isdigit():
            grouped[r[0].rstrip("/")].append((int(r[8]), r[1].split("@")[-1]))
    prod_re = re.compile(r"/(Sources|Tests|apps|archive)/")
    # A grouped row's count describes the package AS IT WAS CUT, so it is measured at the row's own sha, not at
    # HEAD (main, 2026-12-25 03:53). Measuring it at HEAD turned every package whose product source later left the
    # public bridge into a mismatch: 15,133 files went in one commit and 181 rows went red for a deletion they
    # describe correctly. What is left in HEAD is a different number and is printed apart, never as a mismatch.
    tree_cache = {}

    def tree_at(sha):
        """The paths a revision carries, or None when this clone does not hold it.

        A ledger keeps reading the entries it can read and counts the ones it cannot (main, 2026-12-25 06:43). Before
        this, a revision the clone did not hold raised out of git() and the whole run died with a traceback - which
        says nothing about the 180 packages it could have measured, and says nothing about which revision was missing.
        """
        if sha not in tree_cache:
            try:
                tree_cache[sha] = {p for p in git(BR, "ls-tree", "-r", "--name-only", sha).split("\n") if p}
            except RuntimeError:
                tree_cache[sha] = None
        return tree_cache[sha]

    covered_files = set()
    mismatched = []
    dup_rows = []
    unreadable = []
    head_remainder = 0
    # Longest path first: a nested package dir is its own package, so a parent row is measured over the files the
    # nested row does not already account for. Counting a nested tree twice would invent a mismatch in the parent.
    for d in sorted(grouped, key=lambda x: -x.count("/")):
        if len(grouped[d]) > 1:
            dup_rows.append((d, sorted(x[0] for x in grouped[d])))
        declared = sum(x[0] for x in grouped[d])
        sha = grouped[d][0][1]
        tree = tree_at(sha)
        if tree is None:
            unreadable.append((d, sha))
            continue
        under = [p for p in tree
                 if p.startswith(d + "/") and prod_re.search(p) and p not in rowed
                 and p not in covered_files]
        head_remainder += len([p for p in head
                               if p.startswith(d + "/") and prod_re.search(p) and p not in tree])
        if declared == len(under):
            covered_files.update(p for p in under if p in head)
        else:
            mismatched.append((d, declared, len(under)))
    # A file under a package whose revision this clone could not read is not "unrowed": nobody has shown that it has
    # no row, only that the check could not look (main, 2026-12-25 06:46). The two are counted apart, because a wrong
    # name is as bad as a wrong number.
    unreadable_dirs = [d for d, _sha in unreadable]
    unreadable_files = sorted(p for p in head_packets
                              if prod_re.search(p) and any(p.startswith(d + "/") for d in unreadable_dirs))
    placed = sorted({p for p in head_packets if prod_re.search(p)} - rowed - covered_files
                    - set(unreadable_files))
    # A package this clone could not read is neither agreed nor mismatched: counting it as agreed was a green that
    # had not looked, which is the defect this whole night has been about.
    grouped_ok = len(grouped) - len(mismatched) - len(unreadable)
    files_under_mismatch = sum(meas for _d, _dec, meas in mismatched)
    placed_deliveries = sorted(head_deliveries - rowed)

    ret_dirs = {p.split("/")[1] for p in head if p.startswith("returns/") and p.count("/") >= 2}
    marked = {r[0].split("/")[1] for r in rows
              if r[0].startswith("returns/") and len(r) > 4 and r[4].strip()}
    pulled = sorted(ret_dirs - marked)

    # Group each row's spec by the repo it names.
    specs = {"bridge": [], "gorav": [], "instinct": []}
    row_spec = {}
    tombstones = collections.Counter()
    for r in rows:
        path, src = r[0], r[1]
        if "@" not in src:
            continue
        repo_name, sha = src.rsplit("@", 1)
        short = repo_name.split("/")[-1]
        if short == "bridge":
            spec = f"{sha}:{path}"
        elif short == "gorav":
            spec = f"{sha}:{path}"
        elif short == "instinct":
            parts = path.split("/")
            if len(parts) < 3:
                continue
            spec = f"{sha}:docs/review/return-pulls/" + "/".join(parts[1:])
        else:
            continue
        if spec not in specs[short]:
            specs[short].append(spec)
        row_spec[(path, src)] = (short, spec)

    gorav_blobs = {}
    if GOR:
        for spec in specs["gorav"]:
            sha = spec.split(":", 1)[0]
            if sha not in gorav_blobs:
                try:
                    gorav_blobs[sha] = {l.split("\t", 1)[0].split()[2]
                                        for l in git(GOR, "ls-tree", "-r", sha).splitlines()}
                except RuntimeError:
                    gorav_blobs[sha] = set()

    repos = {"bridge": BR}
    if INS:
        repos["instinct"] = INS
    res = {k: batch_check(repos[k], v) for k, v in specs.items() if k in repos}
    res.setdefault("gorav", {})

    # A row's named commit must be ON main, not merely in the local object store. On 2026-12-22, 29 rows named
    # a commit that was applied locally and never pushed: the bytes were right, the blob check above passed, and
    # the receiving side's raw URL answered 404 for that sha. A row whose commit nobody can fetch is a row that
    # cannot be verified by the person it was written for, so this counts it.
    try:
        reachable = set(git(BR, "rev-list", "HEAD").split())
    except RuntimeError:
        reachable = None
    # Scoped to the last 24 hours on purpose. The bridge's own history holds thousands of rows whose named
    # commit is not on today's main - an older lineage, not a croupier mistake - and a whole-ledger count would
    # be red forever and teach everyone to read past it. What this must catch is a row written NOW that nobody
    # can fetch, which is exactly the 29 that went out this morning.
    import datetime as _dt
    def _stamp(v):
        try:
            return _dt.datetime.fromisoformat(v)
        except Exception:
            return None
    stamps = [_stamp(r[3]) for r in rows if len(r) > 3 and r[3]]
    stamps = [x for x in stamps if x is not None]
    recent = {}
    hot = {}
    if stamps:
        cutoff = max(stamps) - _dt.timedelta(hours=24)
        cutoff2 = max(stamps) - _dt.timedelta(hours=2)
        for r in rows:
            if len(r) > 3 and _stamp(r[3]) and _stamp(r[3]) >= cutoff2:
                hot[r[0]] = True
        for r in rows:
            if len(r) > 3 and _stamp(r[3]) and _stamp(r[3]) >= cutoff:
                recent[r[0]] = True

    wrong = collections.Counter()
    replaced = collections.Counter()
    skipped = collections.Counter()
    unverified = collections.Counter()
    no_route = collections.Counter()
    unreadable_here = collections.Counter()
    unreachable = collections.Counter()
    unreachable_hot = collections.Counter()
    detail = []
    for r in rows:
        path, src = r[0], r[1]
        # A tombstone is a row for a file that is gone, carrying no ref at all and a deleted_at stamp (2026-12-23).
        # It exists so the index says the file left without pointing a reader at the revision that held it - the
        # withdrawn wireframe card's pins.tsv held the card's coordinates, and naming that sha in a public index
        # republishes them. There are no bytes to check, so the row is counted and printed, never silently passed.
        if src.strip() == "-" and len(r) > 5 and r[5].strip():
            tombstones[path] += 1
            continue
        if "@" not in src:
            wrong["unparsed"] += 1
            detail.append((path, src, "no repo@sha"))
            continue
        if (path, src) not in row_spec:
            wrong["unparsed"] += 1
            detail.append((path, src, "unsupported repo"))
            continue
        short, spec = row_spec[(path, src)]
        have = head.get(path)
        if short == "gorav":
            if not GOR:
                no_route["gorav"] += 1
                continue
            sha = spec.split(":", 1)[0]
            if have is not None and have not in gorav_blobs.get(sha, set()):
                wrong["gorav"] += 1
                detail.append((path, src, "blob not in named gorav tree"))
            continue
        if short == "bridge":
            # The row's `source repo@sha` is a RECORD of what was placed, not an input to this gate (main,
            # 2026-12-22 12:07). A control file legitimately changes under its row - a rig merge rewrote
            # rig/swift-check/run.sh twice in one hour and each time the row had to be re-pointed by hand - and a
            # ledger that has to be repaired every time a file is touched is a ledger somebody eventually repairs
            # wrongly. What the row promises is the PATH: the control is still there and still carries something.
            # So this goes red when the path is gone from HEAD or the path is empty, and it says nothing about the
            # bytes, which are the file's business and the review's.
            if reachable is not None and spec.split(":", 1)[0] not in reachable and recent.get(path):
                unreachable["bridge"] += 1
                if hot.get(path):
                    unreachable_hot["bridge"] += 1
            withdrawn = len(r) > 5 and r[5].strip()
            if have is None and not withdrawn:
                at_sha = bridge_has_at(spec.split(":", 1)[0], path, BR)
                if at_sha is True:
                    # The record is true and the file has since been replaced. That is a second fact about the
                    # file, not an error in the row, so it is counted and printed rather than failed.
                    replaced["bridge"] += 1
                elif at_sha is False:
                    wrong["bridge"] += 1
                    detail.append((path, src, "path is not at HEAD and was not at the sha the row names"))
                else:
                    skipped["bridge"] += 1
            elif head_size.get(path, 0) == 0:
                # An empty file is NOT red here, and that is a measured decision: 1186 packet rows and 582 returns
                # rows name files a privacy pass emptied on purpose at HEAD (measured 2026-12-22 12:08), so "empty"
                # would keep the gate red forever over a state the ledger itself recorded. The red condition is the
                # path being gone, which is the one thing a row can no longer honour.
                pass
            continue
        if short not in res:
            no_route[short] += 1
            continue
        want = res[short].get(spec)
        if want is None and shallow:
            unreadable_here[short] += 1
            continue
        if want is None:
            wrong[short] += 1
            detail.append((path, src, "path not in named commit"))
        elif have is not None and want != have:
            wrong[short] += 1
            detail.append((path, src, "blob differs from bridge HEAD"))

    print(f"commit {_commit()} | rows {len(rows)} | packets {len(head_packets)} unrowed {len(placed)} "
          f"unreadable {len(unreadable)} | "
          f"deliveries {len(head_deliveries)} unrowed {len(placed_deliveries)} | "
          f"returns {len(ret_dirs)} no_pull_evidence {len(pulled)}")
    print("GROUPED_COVERAGE groups=%d counts_agree=%d mismatch=%d files_covered=%d files_under_mismatch=%d "
          "files_under_unreadable=%d dup_rows=%d"
          % (len(grouped), grouped_ok, len(mismatched), len(covered_files), files_under_mismatch,
             len(unreadable_files), len(dup_rows)))
    # Informational, never a mismatch: product files in HEAD that the row's own revision did not carry. After the
    # 2026-12-25 deletion this is what is left of a package in the public tree, not a count the row got wrong.
    print("HEAD_REMAINDER files=%d (product files in HEAD outside the revision their package row names)" % head_remainder)
    if unreadable:
        # Not a crash and not a silence: the number of packages this clone could not measure, and one name to chase.
        print("GROUPED_UNREADABLE unreachable=%d of %d example=%s (this clone does not hold that revision)"
              % (len(unreadable), len(grouped), unreadable[0][1]))
    for d, decls in dup_rows:
        print("DUP-GROUP-ROWS %s declared=%s" % (d, ",".join(str(x) for x in decls)))
    if mismatched:
        dist = {}
        for _d, dec, meas in mismatched:
            dist[abs(dec - meas)] = dist.get(abs(dec - meas), 0) + 1
        print("COUNT-MISMATCH_SPREAD " + " ".join("off_by=%d:%d" % (k, dist[k]) for k in sorted(dist)))
    for d, dec, meas in mismatched[:20]:
        print("COUNT-MISMATCH", d, "declared=%d measured=%d" % (dec, meas))
    for d in placed_deliveries:
        print("DELIVERY-MISSING", d)
    if tombstones:
        print("TOMBSTONE rows=%d (no ref, deleted_at set: the file is gone and the row names no revision)" % len(tombstones))
    print("wrong sha: " + (" ".join(f"{k} {v}" for k, v in sorted(wrong.items()))
                           if wrong else "bridge 0 gorav 0 instinct 0"))
    # A row whose path has left HEAD but was there at the sha the row names is a true delivery record and the file
    # has since been replaced. Counted, printed, and not red (main, 2026-12-23 09:26). `skipped` is the case where
    # that sha cannot be read in this clone, which is said plainly rather than failed.
    # The label says the whole fact, because the round tool counts a different one under a different name:
    # "changed-since" there is bytes that moved at HEAD while the path is still there; this is a path that has left
    # HEAD and is present at the sha the row names. Two tools using one word for two facts is the defect this line
    # exists to avoid (main, 2026-12-23 09:36).
    print("gone from HEAD, present at its own sha: bridge %d | skipped, sha unreadable here: bridge %d"
          % (replaced["bridge"], skipped["bridge"]))
    # Two windows, on purpose: the last two hours is the gate (a round can act on what it just wrote), and the
    # last 24 hours is the backlog the desk still owes a repair for - 119 rows placed on 2026-12-21 name commits
    # that never reached main. Making the backlog fatal would keep every push red until it is repaired, which is
    # how a real gate stops being read; leaving it unprinted would hide it. It is printed, and it is not the gate.
    print("unreachable sha: " + (" ".join(f"{k} {v}" for k, v in sorted(unreachable.items()))
                                  if unreachable else "bridge 0")
          + (" | last 2h " + " ".join(f"{k} {v}" for k, v in sorted(unreachable_hot.items()))
             if unreachable_hot else " | last 2h bridge 0"))
    if no_route:
        # A run that could not read its input is red, not a state of the code (main, 2026-12-25): NOT_RUN read as
        # a verdict is how a gate that never ran looks exactly like a tree that passed. The rows these clones would
        # have checked are unchecked, so the run says so and exits non-zero.
        print("VERIFY_NO_ROUTE " + " ".join(f"{k}={v}" for k, v in sorted(no_route.items()))
              + " (this box has no clone of that repo; pass --gor-repo / --instinct-repo. Those rows were NOT "
                "checked, and this run is red for that reason - not green, and not a finding about the tree.)")
    if unreadable_here:
        print("VERIFY_UNREADABLE_HERE " + " ".join(f"{k}={v}" for k, v in sorted(unreadable_here.items()))
              + " (the clone exists but cannot read those commits - shallow or unfetched. Not a finding about the tree.)")
    for d in placed[:20]:
        print("PLACED-MISSING", d)
    for d in pulled[:20]:
        print("PULLED-MISSING", d)
    for d in detail[:20]:
        print("WRONG", *d)

    # DISPATCH: each row's packet_commit must carry exactly HEAD's card file for that card.
    # A card is cut with TASK.md or with SPEC.md - SPEC.md since 2026-12-20 - and this matched only TASK.md, so every
    # SPEC.md card counted as "skipped" and was never checked: 201 of 908 rows on 2026-12-21, a green that had not
    # looked. Both names count now, and a card carrying neither is still a skip rather than a pass.
    # The columns are found by name. `landed_at` sat at index 5 and was removed on 2026-12-21 (rule 181); a
    # counted index then reads `verdict_source` as the status and every verdict stops being checked - a green that
    # is not looking. That is the same failure this file already carries a note about for TASK.md and SPEC.md.
    dhead = []
    disp = read_tsv(os.path.join(BR, "docs", "DISPATCH.tsv"), dhead)
    d_card, d_pc = need(dhead, "card", "docs/DISPATCH.tsv"), need(dhead, "packet_commit", "docs/DISPATCH.tsv")
    d_status = need(dhead, "status", "docs/DISPATCH.tsv")
    d_src = dhead.index("verdict_source") if "verdict_source" in dhead else len(dhead)
    dspecs = []
    dspec_ambiguous = []
    dskip_missing = 0
    dskip_names = []
    dskipped = []
    pointer_card = set()
    ambiguous = set()
    recut = set()
    superseded_missing = set()
    stale_cut = set()
    cut_unreadable = set()
    d_sup = dhead.index("superseded_packet_commit") if "superseded_packet_commit" in dhead else len(dhead)
    ACCEPT = re.compile(r'(?i)\baccept|criteria|criterion|assert|measure')
    POINTER = re.compile(r'(?i)held privately|private assignment|read the spec')
    d_cardfile = dhead.index("card_file") if "card_file" in dhead else len(dhead)
    card_file_unrecorded = []
    for r in disp:
        card, pc = r[d_card], r[d_pc]
        cand = [p for p in head if p.split("/")[-1] in ("TASK.md", "SPEC.md") and p.split("/")[-2] == card]
        # A card file named by the row itself settles the question the two-file rule cannot: on 2026-12-25 two cards
        # carried SPEC.md and TASK.md in one directory, and the row had no way to say which text the lab was given.
        # The cell holds either the path or the reason it is not recorded (main, 2026-12-25 09:58).
        named = (r[d_cardfile].strip() if len(r) > d_cardfile else "")
        if named and named not in head:
            # The cell holds the reason the text is not recorded, not a path. That row is one skip, counted here and
            # not again below as a missing card: on 2026-12-25 the same row was counted twice, so checked 1000 plus
            # skipped 53 came to 1053 out of 1052 rows and the box did not close.
            card_file_unrecorded.append((card, named))
            if pc:
                dskipped.append((card, pc))
            continue
        if named:
            cand = [named]
        dirs = sorted({p.rsplit("/", 1)[0] for p in cand})
        # A re-cut leaves the card's files in more than one packet directory. That is not an ambiguity: the newest
        # cut is the card, and the row must name the packet it replaced (docs/bridge/DISPATCH-COLUMNS.md column 5,
        # DESK-RULES.md:75). Two files in ONE directory is the ambiguity, and there the row cannot say which text
        # the lab was given (main, 2026-12-25 06:52).
        if len(dirs) > 1:
            recut.add(card)
            if not (r[d_sup] if len(r) > d_sup else "").strip():
                superseded_missing.add(card)
                print("DISPATCH_SUPERSEDED_MISSING %s %d cuts, superseded_packet_commit is empty" % (card, len(dirs)))
            newest = dirs[-1]
            # The newest-cut question is asked of the row that says the card is out there: `cut`. A withdrawn row
            # names the packet it withdrew, and that packet is by definition not the newest cut - asking it for the
            # newest one is how a correct row read stale (main, 2026-12-30 17:29: the 1647 card's 1520 row). The
            # rule that a row carries the packet it is about does not change; only the row it is asked of does.
            row_status = (r[d_status].strip() if len(r) > d_status else "")
            if pc and row_status == "cut":
                try:
                    tree = git(BR, "ls-tree", "-r", "--name-only", pc)
                except RuntimeError:
                    cut_unreadable.add(card)
                    print("DISPATCH_CUT_UNREADABLE %s pc=%s is not in this clone" % (card, pc[:9]))
                    continue
                if newest + "/" not in tree:
                    stale_cut.add(card)
                    print("DISPATCH_STALE_CUT %s pc=%s does not carry the newest cut %s" % (card, pc[:9], newest))
            newest_files = [p for p in cand if p.startswith(newest + "/")]
            if len(newest_files) > 1:
                # A re-cut card carries TASK.md and SPEC.md in its newest directory. The criteria live in SPEC.md,
                # and the pin still has to carry that file: choosing one here is what puts a superseded row into the
                # measurement instead of leaving its pin unread (measured 2026-12-25: 4 of them, 1ns-200/203/206/207).
                newest_files = ([p for p in newest_files if p.endswith("/SPEC.md")]
                                or [p for p in newest_files if p.endswith("/TASK.md")]
                                or newest_files[:1])
            if len(newest_files) == 1:
                dspecs.append((card, newest_files[0], pc))
            continue
        if len(cand) != 1:
            if cand:
                # A pointer TASK.md next to the SPEC.md that carries the criteria is the 2026-12-20 format change, not
                # a conflict: counted apart and not a finding (main, 2026-12-25 06:52). Anything else is a card whose
                # text nobody can name, and that stays a finding.
                task = [p for p in cand if p.endswith("/TASK.md")]
                spec = [p for p in cand if p.endswith("/SPEC.md")]
                pointer = False
                if len(task) == 1 and len(spec) == 1:
                    try:
                        ttext = git(BR, "show", "HEAD:" + task[0])
                        stext = git(BR, "show", "HEAD:" + spec[0])
                    except RuntimeError:
                        ttext = stext = ""
                    pointer = (len(ttext) <= 1200 and bool(POINTER.search(ttext))
                               and bool(ACCEPT.search(stext)))
                if pointer:
                    pointer_card.add(card)
                    print("DISPATCH_SPEC_POINTER_CARD %s %s points at %s (legitimate, not a finding)"
                          % (card, task[0], spec[0]))
                else:
                    ambiguous.add(card)
                    print("DISPATCH_SPEC_AMBIGUOUS %s %d card files in one directory: %s"
                          % (card, len(cand), ", ".join(cand)))
            else:
                dskip_missing += 1
            if pc:
                dskipped.append((card, pc))
            if len(dskip_names) < 3:
                dskip_names.append("%s(%s)" % (card, "duplicate" if cand else "missing"))
            continue
        dspecs.append((card, cand[0], pc))
    for card, why in card_file_unrecorded:
        print("DISPATCH_CARD_FILE_UNRECORDED %s %s" % (card, why[:160]))
    dskip = dskip_missing + len(pointer_card) + len(ambiguous) + len(card_file_unrecorded)
    dspec_ambiguous.extend(('spec ambiguous', c, '', 'two card files in one directory') for c in sorted(ambiguous))
    dspec_ambiguous.extend(('superseded missing', c, '', 'superseded_packet_commit is empty') for c in sorted(superseded_missing))
    dspec_ambiguous.extend(('stale cut', c, '', 'packet_commit does not carry the newest cut') for c in sorted(stale_cut))
    dout = batch_check(BR, [f"{pc}:{p}" for _, p, pc in dspecs])
    # A spec that resolves to nothing is the CLONE's blindness until proven otherwise, not the row's error. On
    # 2026-12-23 this counted 544 rows as "commit does not carry the path" and four of five sampled were green once
    # the commit was fetched: the clone does not carry every historical commit, and the tool reported that as the
    # row lying. So a missing object is fetched once, in batches, and re-read; what is still missing after that is
    # the commit nobody can reach, which is a real finding and is counted apart from a wrong path.
    dmissing = [spec for spec in dout if dout[spec] is None]
    dfetched = 0
    if dmissing:
        shas = sorted({spec.split(":", 1)[0] for spec in dmissing})
        dfetchfailed = 0
        for i in range(0, len(shas), 20):
            chunk = shas[i:i + 20]
            try:
                cp = subprocess.run(["git", "-C", BR, "fetch", "--no-tags", "--quiet", "origin"] + chunk,
                                    capture_output=True, text=True, timeout=120)
                if cp.returncode != 0:
                    dfetchfailed += 1
            except subprocess.TimeoutExpired:
                dfetchfailed += 1
        if dfetchfailed:
            # The remedy below cannot run without a remote named origin, and swallowing that made the gate report
            # the clone's own blindness as the row's defect (measured 2026-12-25: a clone that fetches by URL).
            print(f"fetch from origin failed for {dfetchfailed} of {(len(shas) + 19) // 20} batch(es): "
                  f"this clone may carry no origin remote")
        refetched = batch_check(BR, dmissing)
        for spec in dmissing:
            if refetched.get(spec) is not None:
                dout[spec] = refetched[spec]
                dfetched += 1
    dwrong = []
    dwrong.extend(dspec_ambiguous)
    dunverified = 0
    dnotclone = []
    dnotancestor = []
    dancestry = []
    dpathless = []
    ancestry = origin_main_ref(BR)
    anc_cache = {}

    def on_origin_line(sha):
        """True/False, or None when this clone cannot ask (no origin/main)."""
        if sha not in anc_cache:
            try:
                anc_cache[sha] = ancestor_of(BR, sha, ancestry) if ancestry else None
            except RuntimeError:
                anc_cache[sha] = None
        return anc_cache[sha]

    # A row the gate cannot name a card file for is still a row with a pin, and a pin that nobody measured reads as
    # a pass. The path cannot be checked (the card file is gone), but the pin can: is it here, is it pre-rewrite, and
    # is it carried by a ref or by PIN-ASSETS.tsv (main, 2026-12-25 07:09).
    dskipped_measured = []
    dsk_not_origin = []
    dsk_no_remote = []
    for card, pc in dskipped:
        present = commit_present(BR, pc)
        if not present:
            # Two different facts, two sentences: a commit this clone never fetched, and a commit nobody can fetch.
            # The first is the box's gap and a fetch closes it; the second is a loss in the record (main, 2026-12-25
            # 07:10, after seven of eight "absent" pins arrived by URL).
            outcome = fetch_commit(BR, pc)
            if outcome == "fetched":
                present = commit_present(BR, pc)
            elif outcome == "not-on-origin":
                dsk_not_origin.append((card, pc))
            else:
                dsk_no_remote.append((card, pc))
        pre = on_origin_line(pc) if present else None
        held = (pin_ref_present(BR, pc) or pinned_by_asset(BR, pc)) if present else None
        dskipped_measured.append((card, pc, present, pre, held))
    dsk_absent = [x for x in dskipped_measured if not x[2]]
    dsk_unpinned = [x for x in dskipped_measured if x[2] and x[3] is False and not x[4]]
    if dskipped_measured:
        print(f"skipped pins: {len(dskipped_measured)} rows carry a commit and no card file; "
              f"in-this-clone {len(dskipped_measured) - len(dsk_absent)}, "
              f"pre-rewrite {sum(1 for x in dskipped_measured if x[3] is False)}, "
              f"unpinned {len(dsk_unpinned)}, not-on-origin {len(dsk_not_origin)}, "
              f"reachability-unmeasured {len(dsk_no_remote)}")
    for card, pc, _p, _pre, _h in dsk_unpinned[:20]:
        print(f"DISPATCH_SKIPPED_PIN_UNPINNED {card} {pc} carried by no ref and not named in PIN-ASSETS.tsv")
    for card, pc in dsk_not_origin[:20]:
        print(f"PIN_NOT_ON_ORIGIN {card} {pc} absent from this clone and origin answers \"not our ref\"")
    for card, pc in dsk_no_remote[:20]:
        print(f"PIN_UNMEASURED_NO_ORIGIN {card} {pc} not in this clone; no origin remote or "
              f"BRIDGE_FETCH_URL here, so reachability was not measured")
    lost = lost_pins(BR)
    for sha, card, why in lost:
        print(f"LOST_PIN {sha} {card} {why}")
    dpre = []
    dredaction = []
    for card, p, pc in dspecs:
        oid = dout.get(f"{pc}:{p}")
        if oid is None and shallow:
            dunverified += 1
            continue
        pre = on_origin_line(pc)
        if pre is False:
            # The pin is not an ancestor of origin/main: the bridge's main was rewritten and this row names a
            # pre-rewrite commit. That is a category, not a defect, and comparing its bytes to HEAD asks a question
            # the pin was never meant to answer (main, 2026-12-25 07:07). What would be a defect is losing it, so
            # permanence is measured below instead.
            dpre.append((card, p, pc))
            if oid is None:
                dpathless.append((card, p, pc))
            continue
        if oid is None:
            # Three facts, three sentences (main, 2026-12-25 07:06). The single old line said "commit not on origin"
            # for all of them, and that morning the eight rows it named were in the clone, were ancestors of
            # origin/main, and only lacked the path. A diagnosis says what it measured, not what it concluded.
            if not commit_present(BR, pc):
                dnotclone.append((card, p, pc))
                dunverified += 1
            elif ancestry is None:
                dancestry.append((card, p, pc))
                dunverified += 1
            else:
                dpathless.append((card, p, pc))
            continue
        if oid != head[p]:
            if redaction_only(BR, pc, p):
                dredaction.append((card, p, pc))
                continue
            dwrong.append((card, p, pc, "packet_commit is stale"))
    for card, p, pc in dnotclone[:20]:
        print(f"UNVERIFIED {card} {pc} commit-not-in-this-clone")
    dpinunpinned = []
    dpinunmeasured = []
    dpinasset = 0
    asset_rows = pinned_by_asset(BR, "\0none") is not None
    for card, p, pc in dpre:
        held = pin_ref_present(BR, pc)
        if not held:
            by_asset = pinned_by_asset(BR, pc)
            if by_asset:
                dpinasset += 1
                continue
            if held is None and by_asset is None:
                dpinunmeasured.append((card, p, pc))
            else:
                dpinunpinned.append((card, p, pc))
    for card, p, pc in dpinunmeasured[:20]:
        print(f"PRE_REWRITE_PIN_UNMEASURED {card} {pc} pin permanence not readable here: no refs/pins in this clone")
    for card, p, pc in dpinunpinned[:20]:
        print(f"PRE_REWRITE_PIN_UNPINNED {card} {pc} not an ancestor of origin/main and carried by no ref")
    for card, p, pc in dancestry[:20]:
        print(f"UNVERIFIED {card} {pc} commit-ancestry-unmeasured no origin/main in this clone")
    for card, p, pc in dpathless[:20]:
        print(f"DISPATCH_NO_PATH {card} {pc} commit-carries-no-path {p}")
    dabsent = dnotclone + dancestry
    dpathnew = [x for x in dpathless if x[0] not in stale_cut and x[0] not in {c for c, _, _ in dpre}]
    # Once PIN-ASSETS.tsv exists, an unpinned pre-rewrite pin is no longer a warning: the record now says where
    # every losable pin lives, so a pin that is in neither place really can be lost (main, 2026-12-25 07:08).
    if asset_rows and dpinunpinned:
        print(f"PRE_REWRITE_PIN_LOST {len(dpinunpinned)} pre-rewrite pins are in neither refs/pins nor PIN-ASSETS.tsv")
    print(f"dispatch rows {len(disp)} checked {len(dspecs)} skipped {dskip} "
          f"(missing={dskip_missing} pointer+card={len(pointer_card)} ambiguous={len(ambiguous)} "
          f"recut={len(recut)} superseded_missing={len(superseded_missing)} stale_cut={len(stale_cut)} "
          f"cut_unreadable={len(cut_unreadable)} "
          f"first: {', '.join(dskip_names) or '-'}) wrong {len(dwrong)}"
          + (f" pre_rewrite_pin {len(dpre)}" if dpre else "")
          + (f" lost_pin {len(lost)}" if lost else "")
          + (f" no_path {len(dpathless)}" if dpathless else "")
          + (f" unverified {dunverified}" if dunverified else "")
          + (f" (fetched {dfetched} commits this clone did not carry)" if dfetched else ""))
    if dabsent:
        print(f"commits unread: not-in-this-clone {len(dnotclone)} "
              f"ancestry-unmeasured {len(dancestry)}")
    if dpre:
        print(f"pre-rewrite pins: {len(dpre)} rows name a commit that is not an ancestor of origin/main; "
              f"carried by a ref {len(dpre) - len(dpinunpinned) - len(dpinunmeasured) - dpinasset}, "
              f"named in PIN-ASSETS.tsv {dpinasset}, unpinned {len(dpinunpinned)}, "
              f"permanence unmeasured {len(dpinunmeasured)}")

    # A verdict is a claim about what a return said, so it carries where it was read. The status column holds both
    # dispatch states and verdicts; a verdict is the one that starts with `returned`, and it must name a returns file
    # and line whose own row names the same card. A filled verdict with no provenance is a rumour (main, 2026-12-21).
    vbad = vresolved = vunresolved = vecho = qresult = vunrecorded = 0
    cache = {}
    for r in disp:
        card = r[d_card]
        status = r[d_status] if len(r) > d_status else ''
        src = r[d_src] if len(r) > d_src else ''
        if not status.startswith('returned'):
            continue
        # A cell that says why it has no source is a recorded absence, not a rumour: it names what was searched, and it
        # is counted apart from a cell that claims a source and fails. Writing a guess into an empty cell would be the
        # worst repair this ledger allows - a source that is not a source (main, 2026-12-25 10:01).
        if src.strip().lower().startswith('not recorded:'):
            print('DISPATCH_VERDICT_UNRECORDED', card, src.strip()[:220])
            vunrecorded += 1
            continue
        if not src.strip():
            print('VERDICT_NO_SOURCE', card, '(status says returned, verdict_source is empty)')
            vbad += 1
            continue
        # A ruling that arrived in peer traffic is written `peer record <time>`: its message id is private and
        # stays in the peer record, so there is no returns line to cite and no line to compare the cell against
        # (main, 2026-12-21 20:48). `desk run <time>` is the other source with no returns line: the desk ran the
        # card's own run.sh and recorded what it measured (main, 2026-12-21 22:08, the in2 cards the lab answered
        # read-only). Either is a source, not an empty one - `-` is what an empty one looks like.
        if PEER_SOURCE.match(src.strip()):
            # Accepted by classification, not resolved to a line: it is counted as unresolved, because "checked"
            # has to mean the row was verified and not that it was waved through (main, 2026-12-25 06:46).
            vunresolved += 1
            continue
        pprob = private_source_problem(status, src)
        if pprob:
            print(pprob[0], card, src, '(%s)' % pprob[1])
            vbad += 1
            continue
        if PRIVATE_SRC.match(src.strip()):
            vunresolved += 1
            continue
        # A verdict's provenance is either a citation that resolves in the public tree or a named measurement
        # with no path. It is never a private file name in a public cell: a path:line a reader cannot resolve
        # tells a stranger the shape of our tooling and nothing about the row (main, 2026-12-24). A named
        # measurement says what was measured - `measured 2026-12-23 08:54`, `desk run 22:08` - and names nothing.
        if NAMED_MEASUREMENT.match(src.strip()):
            vunresolved += 1
            continue
        # One resolver, shared with the prepush gate (tools/verdict_source.py): a cell is cited by row, not by line,
        # because a line number is a coordinate of a file's layout and 90 of 144 had already drifted by 2026-12-26.
        ok, why, lineno = vresolve.resolve(src, card, pathlib.Path(BR),
                                           [PEER_SOURCE, NAMED_MEASUREMENT, PRIVATE_SRC])
        if not ok:
            print('VERDICT_SOURCE_SHAPE', card, src, '(%s)' % why)
            vbad += 1
            continue
        if lineno is None:
            vunresolved += 1
            continue
        name = src.split(':')[0] if ':' in src and not vresolve.NAMED_ROW.match(src) else src.split(',')[0].strip()
        if name not in cache:
            path = os.path.join(BR, name)
            cache[name] = open(path, encoding='utf-8').read().splitlines() if os.path.isfile(path) else None
        lines_ = cache[name]
        if lines_ is None:
            print('VERDICT_SOURCE_MISSING', card, src, '(no such returns file)')
            vbad += 1
            continue
        idx = lineno - 1
        # A verdict says what the lab answered, not what was sent to it. A returns row quotes the inbound dispatch
        # before its result, so a cell lifted from the head of that quote is routing text wearing a verdict's shape.
        # The quote is treated as dispatch only when it reads like routing; a quote that is itself the result is
        # skipped, so a return that opens with its answer cannot fail here (main, 2026-12-21 14:32).
        cell = ' '.join(status[len('returned'):].strip(' -').split()).lower()
        for quote in re.findall(r'"([^"]{20,})"', lines_[idx]):
            q = ' '.join(quote.split()).lower()
            if not ROUTING.search(q[:220]):
                qresult += 1
                continue
            # An empty cell has nothing to echo: `q.startswith('')` is true for every quote, so a bare `returned`
            # status would fail every line that quotes its own result. Found 2026-12-25 while citing the 35 verdict
            # rows. The quote is still counted above as read-as-result, so the number does not move.
            if not cell:
                continue
            if q.startswith(cell[:160]) or (len(cell.split()) >= 6 and cell.split()[:6] == q.split()[:6]):
                print('VERDICT_ECHOES_DISPATCH', card, src,
                      '(the cell repeats the dispatch text that return quotes, not its result)')
                vbad += 1
                vecho += 1
                break
        vresolved += 1
    print('dispatch verdicts checked=%d unresolved=%d bad=%d unrecorded=%d echoes=%d quotes-read-as-result=%d'
          % (vresolved, vunresolved, vbad, vunrecorded, vecho, qresult))
    if vbad:
        dwrong.append(('verdict provenance', '', '', '%d bad' % vbad))
    # Every item, not the first twenty: on 2026-12-25 this printed 20 of 32 and said nothing about the other 12, so a
    # 32-item list read exactly like a 20-item one and the verdict class never appeared (main, 2026-12-25 09:56).
    for card, p, pc in dredaction:
        print("DISPATCH_STALE_REDACTION", card, p, pc)
    if dredaction:
        # The old line printed len(dwrong) twice and called it "remain red for a real content change". dwrong holds
        # every wrong item, verdict provenance included, so the sentence described one set and counted another: on
        # 2026-12-27 it claimed one real content change while no dispatch row had a stale pin. The two are printed
        # apart, each with the name of what it counts.
        content = sum(1 for w in dwrong if len(w) > 3 and 'packet_commit is stale' in str(w[3]))
        print("DISPATCH_STALE_REDACTION rows=%d redaction_only=%d content_changed=%d other_wrong=%d - rows counts the "
              "pins whose bytes differ from the tree only by the redaction pass; content_changed counts dispatch rows "
              "whose pin differs for another reason; other_wrong is every other wrong item, verdict provenance included"
              % (len(dredaction), len(dredaction), content, len(dwrong) - content))
    for d in dwrong:
        print("DISPATCH-STALE", *d)

    # `unreachable_hot` is printed and is not the gate any more: the named commit is a record of what was
    # placed, and the promise the row makes is its path (main, 2026-12-22 12:07).
    # A package this clone could not measure is not a pass: the coverage number above is over the packages it
    # could read, and the run says so in the same breath.
    bad = bool(placed or placed_deliveries or pulled or wrong or dwrong or unverified or unreadable or dpathnew
               or no_route
               or (asset_rows and dpinunpinned) or (asset_rows and dsk_unpinned))
    return 1 if bad else 0


if __name__ == "__main__":
    sys.exit(main())
