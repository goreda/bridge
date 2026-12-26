#!/usr/bin/env python3
"""The witness for implement-the-landing-helper-can-land-a-move.

It builds a scratch repository, copies `tools/land-patch.sh` out of this repository at the card's base, and lands the
shipped patches through the helper with --skip-push. Nothing here touches the real tree: every landing happens in a
temporary clone, so a red arm cannot leave a commit behind.

Usage: python3 files/check.py [--repo ROOT]
"""
import os
import shutil
import subprocess
import sys
import tempfile

HERE = os.path.dirname(os.path.abspath(__file__))
PKT = os.path.dirname(HERE)
REPO = os.path.abspath(os.path.join(PKT, "..", "..", ".."))
if "--repo" in sys.argv:
    REPO = sys.argv[sys.argv.index("--repo") + 1]
BASE = "ef06379ffaa06188b04da7fcadfb5595c9e8abb9"
checks = []


def check(name, ok, detail=""):
    checks.append((name, bool(ok), detail))


def run(args, cwd, **kw):
    return subprocess.run(args, cwd=cwd, capture_output=True, text=True, **kw)


def scratch(no_rename_detection=False):
    """A repository with the helper at the card's base, one committed file set, and nothing else."""
    d = tempfile.mkdtemp(prefix="landmove-")
    run(["git", "init", "-q", "."], d)
    run(["git", "config", "user.email", "desk@bridge"], d)
    run(["git", "config", "user.name", "desk"], d)
    if no_rename_detection:
        # the configuration the real landing hit on 2026-12-25: the staged side reports a move as a delete and an add,
        # so the patch side's one zero-line entry and the staged side's two entries describe the same patch differently.
        run(["git", "config", "diff.renames", "false"], d)
    os.makedirs(os.path.join(d, "d"), exist_ok=True)
    open(os.path.join(d, "d", "keep.txt"), "w").write("one\ntwo\nthree\n")
    open(os.path.join(d, "d", "mover.txt"), "w").write("a\nb\nc\nd\ne\nf\ng\nh\n")
    os.makedirs(os.path.join(d, "tools"), exist_ok=True)
    # The helper is read from the working tree, not from a fixed commit: a witness pinned to a base can only ever
    # measure the helper as it was at the cut, so it can never assert that the change landed. Read from the tree and the
    # same witness is red before the change and green after it (2026-12-26).
    helper_path = os.path.join(REPO, "tools", "land-patch.sh")
    if not os.path.exists(helper_path):
        return None, "the helper is not readable at %s" % helper_path
    open(os.path.join(d, "tools", "land-patch.sh"), "w").write(open(helper_path).read())
    run(["git", "add", "-A"], d)
    run(["git", "commit", "-qm", "base"], d)
    return d, ""


def land(d, patch_name, stage_extra=False):
    """Land one patch in a repository that has not landed anything yet.

    The patch and its message sit outside the repository: the helper stages `git add -A`, so a patch file inside the tree
    would be committed with the landing and every comparison would carry it.
    """
    outside = tempfile.mkdtemp(prefix="landmove-in-")
    dst = os.path.join(outside, patch_name)
    shutil.copyfile(os.path.join(HERE, "fixtures", patch_name), dst)
    if stage_extra:  # a genuinely mismatched landing: the index will carry a file the patch does not name
        open(os.path.join(d, "d", "stray.txt"), "w").write("stray\n")
    msg = os.path.join(outside, "msg.txt")
    open(msg, "w").write("land %s\n" % patch_name)
    r = run(["bash", "tools/land-patch.sh", dst, msg, "--skip-push"], d)
    out = (r.stdout + r.stderr).strip().split("\n")
    shutil.rmtree(outside, ignore_errors=True)
    return r.returncode, out


def main():
    def fresh(no_rename_detection=False):
        d, err = scratch(no_rename_detection)
        return d, err

    d, err = fresh()
    if d is None:
        for name in ("an-addition-lands", "a-modification-lands", "a-deletion-lands", "a-pure-move-lands",
                     "a-move-alongside-an-edit-lands", "a-move-lands-when-the-staged-side-cannot-see-the-rename",
                     "a-genuine-mismatch-is-still-refused"):
            check(name, False, err)
    else:
        rc, out = land(d, "add.patch")
        check("an-addition-lands", rc == 0, "rc=%d %s" % (rc, out[-1][:80]))
        shutil.rmtree(d, ignore_errors=True)

        d, _ = fresh(); rc, out = land(d, "modify.patch")
        check("a-modification-lands", rc == 0, "rc=%d %s" % (rc, out[-1][:80]))
        shutil.rmtree(d, ignore_errors=True)

        d, _ = fresh(); rc, out = land(d, "delete.patch")
        check("a-deletion-lands", rc == 0, "rc=%d %s" % (rc, out[-1][:80]))
        shutil.rmtree(d, ignore_errors=True)

        d, _ = fresh(); rc, out = land(d, "move.patch")
        moved = os.path.isfile(os.path.join(d, "e", "mover.txt")) and not os.path.isfile(os.path.join(d, "d", "mover.txt"))
        stat = run(["git", "show", "--stat", "--oneline", "HEAD"], d).stdout
        why = [l for l in out if "STAT-MISMATCH" in l or "index lines" in l or "PATCH-NOT-APPLIED" in l][:1]
        check("a-pure-move-lands", rc == 0 and moved and ("=>" in stat or "rename" in stat),
              "rc=%d moved=%s rename_in_commit=%s %s" % (rc, "yes" if moved else "no",
                                                         "yes" if ("=>" in stat or "rename" in stat) else "no", why))
        shutil.rmtree(d, ignore_errors=True)

        d, _ = fresh(); rc, out = land(d, "move-and-edit.patch")
        moved = os.path.isfile(os.path.join(d, "e", "mover.txt")) and not os.path.isfile(os.path.join(d, "d", "mover.txt"))
        why = [l for l in out if "STAT-MISMATCH" in l or "index lines" in l][:1]
        check("a-move-alongside-an-edit-lands", rc == 0 and moved, "rc=%d moved=%s %s" % (rc, "yes" if moved else "no", why))
        shutil.rmtree(d, ignore_errors=True)

        d, _ = fresh(no_rename_detection=True); rc, out = land(d, "move-and-edit.patch")
        moved = os.path.isfile(os.path.join(d, "e", "mover.txt")) and not os.path.isfile(os.path.join(d, "d", "mover.txt"))
        why = [l for l in out if "STAT-MISMATCH" in l][:1]
        check("a-move-lands-when-the-staged-side-cannot-see-the-rename", rc == 0 and moved,
              "rc=%d moved=%s %s" % (rc, "yes" if moved else "no", why))
        shutil.rmtree(d, ignore_errors=True)

        d, _ = fresh(); rc, out = land(d, "modify.patch", stage_extra=True)
        check("a-genuine-mismatch-is-still-refused", rc == 3 and any("STAT-MISMATCH" in l for l in out),
              "rc=%d %s" % (rc, [l for l in out if "STAT-MISMATCH" in l][:1]))
        shutil.rmtree(d, ignore_errors=True)

    for name, ok, detail in checks:
        print("CHECK %s %s %s" % (name, "PASS" if ok else "FAIL", detail))
    fails = sum(1 for _, ok, _ in checks if not ok)
    print("RECEIPT implement-the-landing-helper-can-land-a-move checks=%d fail=%d" % (len(checks), fails))
    return 0 if fails == 0 else 1


if __name__ == "__main__":
    sys.exit(main())
