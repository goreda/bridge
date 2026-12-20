#!/usr/bin/env python3
"""Three ways into sync-gorav-vendor.py must reach the same verdict on the same tree.

--check, a plain refresh, and a refresh with --preserve all have to answer the drift question the same
way: does this tree match what its records say it should be. Before 2026-12-14 the check read the pin and
the refresh compared the whole tree to the lock, so on a tree carrying declared adaptations the check said
clean while the refresh said "unrecorded vendor drift", with or without --preserve. A gate whose two halves
disagree is not a gate, because you cannot tell which half to believe.

One difference is intentional and asserted as such: a refresh also asks whether an overlay may be carried
forward, and it has the upstream tree to ask that with, while the check does not. A lock hand-edited to
record overlay bytes with no preserved_local and no pin entry is refused by the refresh and passed by the
check, and the case below says so in its own row rather than hiding in an average.

Usage: python3 test_sync-gorav-vendor-paths.py [path-to-sync-gorav-vendor.py]
"""
import hashlib, json, subprocess, sys, tempfile
from pathlib import Path

HERE = Path(__file__).resolve().parent
TOOL = Path(sys.argv[1]).resolve() if len(sys.argv) > 1 else HERE / "sync-gorav-vendor.py"

A = b"// A original\n"
A_EDITED = b"// A written by a landing\n"
A_UPSTREAM = b"// A changed upstream\n"
B = b"// B\n"
NEW = b"// new file\n"


def sha(b):
    return hashlib.sha256(b).hexdigest()


def git(repo, *args):
    return subprocess.run(["git", "-C", str(repo), *args], capture_output=True, text=True, check=True)


def make_source(root):
    src = root / "source"
    (src / "Sources").mkdir(parents=True)
    (src / "Sources" / "A.swift").write_bytes(A)
    (src / "Sources" / "B.swift").write_bytes(B)
    git(src, "init", "-q")
    git(src, "add", "-A")
    git(src, "-c", "user.email=t@t", "-c", "user.name=t", "commit", "-qm", "engine")
    first = git(src, "rev-parse", "HEAD").stdout.strip()
    (src / "Sources" / "A.swift").write_bytes(A_UPSTREAM)
    git(src, "add", "-A")
    git(src, "-c", "user.email=t@t", "-c", "user.name=t", "commit", "-qm", "engine moves A")
    return src, first, git(src, "rev-parse", "HEAD").stdout.strip()


def make_dest(root, files, lock, pin, revision, preserved=None):
    dest = root / "Packages" / "gorav"
    dest.mkdir(parents=True)
    for rel, data in files.items():
        p = dest / rel
        p.parent.mkdir(parents=True, exist_ok=True)
        p.write_bytes(data)
    body = {"repository": "goreda/gorav", "revision": revision, "files": lock}
    if preserved:
        body["preserved_local"] = {"base_revision": revision, "files": preserved}
    (dest / "source-lock.json").write_text(json.dumps(body, indent=2, sort_keys=True))
    if pin is not None:
        (root / "gorav-197d-pin.json").write_text(json.dumps(pin, indent=2, sort_keys=True))
    return dest


def run(*args):
    r = subprocess.run([sys.executable, str(TOOL), *args], capture_output=True, text=True)
    return r.returncode, (r.stdout + r.stderr).strip().splitlines()[:1]


def case(name, files, lock, pin, expected, root, src, revision, preserved=None, refresh_rev="HEAD"):
    dest = make_dest(root, files, lock, pin, revision, preserved)
    rc_check, out_check = run("--check", "--dest", str(dest))
    rc_refresh, out_refresh = run("--source-repo", str(src), "--revision", refresh_rev, "--dest", str(dest))
    preserve = []
    for p in ((pin or {}).get("declared_adaptations") or []):
        preserve += ["--preserve", p]
    rc_preserve, out_preserve = run("--source-repo", str(src), "--revision", refresh_rev,
                                    "--dest", str(dest), *preserve)
    if isinstance(expected, tuple):
        want_check, want_rest = expected
        ok = rc_check == want_check and rc_refresh == rc_preserve == want_rest
        shape = "check=%d refresh=preserve=%d" % (want_check, want_rest)
    else:
        ok = rc_check == rc_refresh == rc_preserve == expected
        shape = "all=%d" % expected
    print("%-58s check=%d refresh=%d preserve=%d expected %s %s" % (
        name, rc_check, rc_refresh, rc_preserve, shape, "ok" if ok else "MISMATCH"))
    if not ok:
        for label, out in (("check", out_check), ("refresh", out_refresh), ("preserve", out_preserve)):
            print("    %-8s: %s" % (label, out[0] if out else ""))
    return ok


def main():
    lock_clean = {"Sources/A.swift": sha(A), "Sources/B.swift": sha(B)}
    pin_ok = {"declared_adaptations": ["Sources/A.swift"],
              "adaptation_digests": {"Sources/A.swift": sha(A_EDITED)}}
    pin_nodigit = {"declared_adaptations": ["Sources/A.swift"], "adaptation_digests": {}}
    pin_new = {"declared_adaptations": ["Sources/New.swift"],
               "adaptation_digests": {"Sources/New.swift": sha(NEW)}}
    pin_added = {"added_files": {"Sources/New.swift": sha(NEW)}}
    pin_added_row = {"added_files": {"Sources/A.swift": sha(A_EDITED)}}
    merge = {"Sources/A.swift": {"base": sha(A), "upstream": sha(A_UPSTREAM), "merged": sha(A_EDITED),
                                 "reason": "the landing's bytes kept over the engine's, reviewed"}}
    pin_merged = dict(pin_ok, reviewed_merges=merge)
    stale = {"Sources/A.swift": {"base": sha(A_EDITED), "upstream": sha(A_UPSTREAM), "merged": sha(A_EDITED),
                                 "reason": "names an older base"}}
    pin_merged_stale = dict(pin_ok, reviewed_merges=stale)
    lock_edited = {"Sources/A.swift": sha(A_EDITED), "Sources/B.swift": sha(B)}
    cases = [
        ("clean tree, no pin", {"Sources/A.swift": A, "Sources/B.swift": B}, lock_clean, None, 0, None),
        ("landing wrote the tree, lock stale, pin silent",
         {"Sources/A.swift": A_EDITED, "Sources/B.swift": B}, lock_clean, None, 1, None),
        ("same, pin declares the new bytes",
         {"Sources/A.swift": A_EDITED, "Sources/B.swift": B}, lock_clean, pin_ok, 0, None),
        ("declared, then the bytes moved again",
         {"Sources/A.swift": A_EDITED + b"// again\n", "Sources/B.swift": B}, lock_clean, pin_ok, 1, None),
        ("declared with no digest recorded",
         {"Sources/A.swift": A_EDITED, "Sources/B.swift": B}, lock_clean, pin_nodigit, 1, None),
        ("overlay carried by an earlier refresh, pin silent",
         {"Sources/A.swift": A_EDITED, "Sources/B.swift": B}, lock_edited, None, 0,
         {"Sources/A.swift": sha(A_EDITED)}),
        ("lock hand-edited to tree bytes, no preserved_local, no pin",
         {"Sources/A.swift": A_EDITED, "Sources/B.swift": B}, lock_edited, None, (0, 1), None),
        ("new eligible file the lock lacks, pin silent",
         {"Sources/A.swift": A, "Sources/B.swift": B, "Sources/New.swift": NEW}, lock_clean, None, 1, None),
        ("new eligible file declared with its bytes",
         {"Sources/A.swift": A, "Sources/B.swift": B, "Sources/New.swift": NEW}, lock_clean, pin_new, 0, None),
        ("added file declared in added_files, absent from the lock",
         {"Sources/A.swift": A, "Sources/B.swift": B, "Sources/New.swift": NEW}, lock_clean, pin_added, 0, None),
        ("added file declared in added_files, the lock has a row for it",
         {"Sources/A.swift": A_EDITED, "Sources/B.swift": B}, lock_clean, pin_added_row, 0, None),
        ("non-eligible file written into the tree",
         {"Sources/A.swift": A, "Sources/B.swift": B, "NOTES.md": b"# notes\n"}, lock_clean, None, 0, None),
        # A pin-declared adaptation whose file also changed upstream: the tool's 2026-12-16 refusal.
        # The owner's vendor refresh to gorav dc5a15bb hit exactly this on Package.swift.
        ("adapted file changed upstream, no reviewed merge recorded",
         {"Sources/A.swift": A_EDITED, "Sources/B.swift": B}, lock_clean, pin_ok, (0, 1), None,
         {"refresh_rev": "second"}),
        ("adapted file changed upstream, reviewed merge recorded",
         {"Sources/A.swift": A_EDITED, "Sources/B.swift": B}, lock_clean, pin_merged, 0, None,
         {"refresh_rev": "second"}),
        ("reviewed merge recorded for a different transition",
         {"Sources/A.swift": A_EDITED, "Sources/B.swift": B}, lock_clean, pin_merged_stale, (0, 1), None,
         {"refresh_rev": "second"}),
    ]
    results = []
    with tempfile.TemporaryDirectory() as tmp:
        base = Path(tmp)
        src, first, head = make_source(base)
        for i, row in enumerate(cases):
            name, files, lock, pin, expected, preserved = row[:6]
            extra = row[6] if len(row) > 6 else {}
            root = base / ("case%d" % i)
            root.mkdir()
            lock_rev = first
            results.append(case(name, files, lock, pin, expected, root, src, lock_rev, preserved,
                                refresh_rev=head if extra.get("refresh_rev") == "second" else first))
    bad = results.count(False)
    print("FAILURES: %d of %d" % (bad, len(results)))
    return 1 if bad else 0


if __name__ == "__main__":
    sys.exit(main())
