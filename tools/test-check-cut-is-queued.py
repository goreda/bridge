#!/usr/bin/env python3
"""Rule 189's own negative test: the same cut is red with an empty queue and green with the row."""
import os
import pathlib
import subprocess
import sys
import tempfile

HEAD = "card\tlab\tdispatched_at\tpacket_commit\tsuperseded_packet_commit\tstatus\tverdict_source\treturn_kind\tintegrator\ttarget_tree\tlanding_commit\tverified_at\tarms_present\tpin_update\n"


def case(with_row):
    with tempfile.TemporaryDirectory() as d:
        root = pathlib.Path(d)
        (root / "docs").mkdir()
        (root / "docs" / "DISPATCH.tsv").write_text(HEAD + "a-card\t1ns\t2026-12-23\tx\t\tdispatched\t\t\t\t\t\t\t\t\n", encoding="utf-8")
        (root / "packets" / "dia-20261223-0320" / "a-card").mkdir(parents=True)
        (root / "QUEUE-1NS.md").write_text("# QUEUE-1NS\n\n" + ("| `a-card` | `packets/dia-20261223-0320/a-card` | `private` | ready |\n" if with_row else ""), encoding="utf-8")
        env = dict(os.environ, CUT_ROOT=str(root))
        return subprocess.run([sys.executable, str(pathlib.Path(__file__).resolve().parent / "check-cut-is-queued.py"), "packets/dia-20261223-0320"],
                              capture_output=True, text=True, env=env, cwd=str(root))


def committed_case(with_row):
    """A cut committed on the branch, so only the --ref mode can see it."""
    import subprocess as sp
    with tempfile.TemporaryDirectory() as d:
        root = pathlib.Path(d)
        (root / "docs").mkdir()
        (root / "docs" / "DISPATCH.tsv").write_text(HEAD + "a-card\t1ns\t2026-12-23\tx\t\tdispatched\t\t\t\t\t\t\t\t\n", encoding="utf-8")
        (root / "QUEUE-1NS.md").write_text("# QUEUE-1NS\n", encoding="utf-8")
        env = dict(os.environ, GIT_AUTHOR_NAME="t", GIT_AUTHOR_EMAIL="t@t", GIT_COMMITTER_NAME="t", GIT_COMMITTER_EMAIL="t@t")
        for cmd in (["git", "init", "-q", "-b", "main"], ["git", "add", "-A"], ["git", "commit", "-qm", "base"]):
            sp.run(cmd, cwd=str(root), env=env, check=True, capture_output=True)
        (root / "packets" / "dia-20261223-0330" / "a-card").mkdir(parents=True)
        (root / "packets" / "dia-20261223-0330" / "a-card" / "SPEC.md").write_text("# a-card\n", encoding="utf-8")
        if with_row:
            (root / "QUEUE-1NS.md").write_text("# QUEUE-1NS\n\n| `a-card` | `packets/dia-20261223-0330/a-card` | `private` | ready |\n", encoding="utf-8")
        sp.run(["git", "add", "-A"], cwd=str(root), env=env, check=True, capture_output=True)
        sp.run(["git", "commit", "-qm", "cut"], cwd=str(root), env=env, check=True, capture_output=True)
        e = dict(env, CUT_ROOT=str(root), CUT_REF_RANGE="HEAD~1...HEAD")
        return sp.run([sys.executable, str(pathlib.Path(__file__).resolve().parent / "check-cut-is-queued.py"), "--ref"], capture_output=True, text=True, env=e, cwd=str(root))


def window_case(with_row):
    """A cut committed straight to main, with no branch diff for --ref to read: only --window can see it.

    2026-12-23: the desk commits its cuts to main, so origin/main...HEAD is empty and the gate printed
    CUT_QUEUED_NO_CUT - green about a cut it never read. The window is the shape that finds it.
    """
    import datetime
    import subprocess as sp
    with tempfile.TemporaryDirectory() as d:
        root = pathlib.Path(d)
        (root / "docs").mkdir()
        (root / "docs" / "DISPATCH.tsv").write_text(HEAD + "a-card\t1ns\t2026-12-23\tx\t\tdispatched\t\t\t\t\t\t\t\t\n", encoding="utf-8")
        (root / "QUEUE-1NS.md").write_text("# QUEUE-1NS\n", encoding="utf-8")
        env = dict(os.environ, GIT_AUTHOR_NAME="t", GIT_AUTHOR_EMAIL="t@t", GIT_COMMITTER_NAME="t", GIT_COMMITTER_EMAIL="t@t")
        for cmd in (["git", "init", "-q", "-b", "main"], ["git", "add", "-A"], ["git", "commit", "-qm", "base"]):
            sp.run(cmd, cwd=str(root), env=env, check=True, capture_output=True)
        stamp = datetime.datetime.now().strftime("%Y%m%d-%H%M")
        (root / "packets" / ("dia-" + stamp) / "a-card").mkdir(parents=True)
        (root / "packets" / ("dia-" + stamp) / "a-card" / "SPEC.md").write_text("# a-card\n", encoding="utf-8")
        if with_row:
            (root / "QUEUE-1NS.md").write_text("# QUEUE-1NS\n\n| `a-card` | `packets/dia-%s/a-card` | `private` | ready |\n" % stamp, encoding="utf-8")
        sp.run(["git", "add", "-A"], cwd=str(root), env=env, check=True, capture_output=True)
        sp.run(["git", "commit", "-qm", "cut on main"], cwd=str(root), env=env, check=True, capture_output=True)
        e = dict(env, CUT_ROOT=str(root), CUT_REF_RANGE="HEAD~1...HEAD")
        return sp.run([sys.executable, str(pathlib.Path(__file__).resolve().parent / "check-cut-is-queued.py"), "--window", "1"],
                      capture_output=True, text=True, env=e, cwd=str(root))


def bad_dir_case():
    """A positional that is not a directory must be refused, not read as a cut that holds no cards."""
    with tempfile.TemporaryDirectory() as d:
        root = pathlib.Path(d)
        (root / "docs").mkdir()
        (root / "docs" / "DISPATCH.tsv").write_text(HEAD, encoding="utf-8")
        env = dict(os.environ, CUT_ROOT=str(root))
        return subprocess.run([sys.executable, str(pathlib.Path(__file__).resolve().parent / "check-cut-is-queued.py"), "HEAD"],
                              capture_output=True, text=True, env=env, cwd=str(root))


def main():
    red, green = case(False), case(True)
    c_red, c_green = committed_case(False), committed_case(True)
    c_ok = c_red.returncode == 1 and "CUT_QUEUED_MISSING" in c_red.stdout and c_green.returncode == 0
    print(("PASS" if c_ok else "FAIL") + f" committed-cut-without-row={c_red.returncode} ({c_red.stdout.strip().splitlines()[0] if c_red.stdout.strip() else ''}) committed-cut-with-row={c_green.returncode}")
    w_red, w_green = window_case(False), window_case(True)
    w_ok = w_red.returncode == 1 and "CUT_QUEUED_MISSING" in w_red.stdout and w_green.returncode == 0
    print(("PASS" if w_ok else "FAIL") + f" cut-on-main-without-row={w_red.returncode} with-row={w_green.returncode}")
    b = bad_dir_case()
    b_ok = b.returncode != 0 and "CUT_QUEUED_BAD_DIR" in (b.stdout + b.stderr)
    print(("PASS" if b_ok else "FAIL") + f" positional-not-a-dir={b.returncode}")
    ok = red.returncode == 1 and "CUT_QUEUED_MISSING" in red.stdout and green.returncode == 0 and "CUT_QUEUED_OK" in green.stdout and c_ok and w_ok and b_ok
    print(("PASS" if ok else "FAIL") + f" empty-queue={red.returncode} ({red.stdout.strip().splitlines()[0] if red.stdout.strip() else ''}) with-row={green.returncode}")
    print("TEST_CUT_QUEUED_" + ("OK" if ok else "FAILED"))
    return 0 if ok else 1


if __name__ == "__main__":
    sys.exit(main())
