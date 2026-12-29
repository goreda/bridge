#!/usr/bin/env python3
"""Rule 189's own negative test: the same cut is red with an empty queue and green with the row."""
import datetime
import os
import pathlib
import subprocess
import subprocess as sp
import sys
import tempfile

HEAD = "card\tlab\tdispatched_at\tpacket_commit\tsuperseded_packet_commit\tstatus\tverdict_source\treturn_kind\tintegrator\ttarget_tree\tlanding_commit\tverified_at\tarms_present\tpin_update\n"


def case(with_row):
    with tempfile.TemporaryDirectory() as d:
        root = pathlib.Path(d)
        (root / "docs").mkdir()
        (root / "docs" / "DISPATCH.tsv").write_text(HEAD + "a-card\t1ns\t2026-12-23\tx\t\tdispatched\t\t\t\t\t\t\t\t\n", encoding="utf-8")
        stamp = datetime.datetime.now().strftime("%Y%m%d-%H%M")
        (root / "packets" / ("dia-" + stamp) / "a-card").mkdir(parents=True)
        (root / "packets" / ("dia-" + stamp) / "a-card" / "SPEC.md").write_text("# a-card\n", encoding="utf-8")
        (root / "QUEUE-1NS.md").write_text("# QUEUE-1NS\n\n" + ("| `a-card` | `packets/dia-%s/a-card` | `private` | ready |\n" % stamp if with_row else ""), encoding="utf-8")
        env = dict(os.environ, CUT_ROOT=str(root))
        return subprocess.run([sys.executable, str(pathlib.Path(__file__).resolve().parent / "check-cut-is-queued.py"), "packets/dia-%s" % stamp],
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
        stamp = datetime.datetime.now().strftime("%Y%m%d-%H%M")
        (root / "packets" / ("dia-" + stamp) / "a-card").mkdir(parents=True)
        (root / "packets" / ("dia-" + stamp) / "a-card" / "SPEC.md").write_text("# a-card\n", encoding="utf-8")
        if with_row:
            (root / "QUEUE-1NS.md").write_text("# QUEUE-1NS\n\n| `a-card` | `packets/dia-%s/a-card` | `private` | ready |\n" % stamp, encoding="utf-8")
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


def plain_row_case():
    """The card cell is written without backticks in both queue files: `| a-card | `open` | ...`.

    2026-12-25: ROW required a backtick right after the pipe, so no current row in either queue matched, and a
    window run reported cards as unqueued while their rows sat in the file.
    """
    with tempfile.TemporaryDirectory() as d:
        root = pathlib.Path(d)
        (root / "docs").mkdir()
        (root / "docs" / "DISPATCH.tsv").write_text(HEAD + "a-card\t1ns\t2026-12-23\tx\t\tdispatched\t\t\t\t\t\t\t\t\n", encoding="utf-8")
        (root / "packets" / "dia-20261223-0320" / "a-card").mkdir(parents=True)
        (root / "packets" / "dia-20261223-0320" / "a-card" / "SPEC.md").write_text("# a-card\n", encoding="utf-8")
        (root / "QUEUE-1NS.md").write_text("# QUEUE-1NS\n\n| a-card | `open` | cut 2026-12-23 | - |\n", encoding="utf-8")
        env = dict(os.environ, CUT_ROOT=str(root))
        return subprocess.run([sys.executable, str(pathlib.Path(__file__).resolve().parent / "check-cut-is-queued.py"), "packets/dia-20261223-0320"],
                              capture_output=True, text=True, env=env, cwd=str(root))


def desk_case(with_row):
    """A desk card is queued like any other: a row in QUEUE-DESK.md, or it is red.

    2026-12-25 (main): `desk` was a lab with no queue file, so the gate printed CUT_QUEUED_NO_LAB_QUEUE and counted
    the card as bridge-internal. That was true while the desk had no queue; QUEUE-DESK.md exists now, so the same card
    is red without its row and green with it - the exception was a fact about the tree, not a permanent shape.
    """
    with tempfile.TemporaryDirectory() as d:
        root = pathlib.Path(d)
        (root / "docs").mkdir()
        (root / "docs" / "DISPATCH.tsv").write_text(HEAD + "a-card\tdesk\t2026-12-25\tx\t\tunrecorded\t\t\t\t\t\t\t\n", encoding="utf-8")
        stamp = datetime.datetime.now().strftime("%Y%m%d-%H%M")
        (root / "packets" / ("dia-" + stamp) / "a-card").mkdir(parents=True)
        (root / "packets" / ("dia-" + stamp) / "a-card" / "SPEC.md").write_text("# a-card\n", encoding="utf-8")
        (root / "QUEUE-1NS.md").write_text("# QUEUE-1NS\n", encoding="utf-8")
        (root / "QUEUE-DESK.md").write_text("# QUEUE — desk\n\n" + ("| `a-card` | `desk` | cut | `packets/dia-%s/a-card` | `assert test x` | cut, not landed |\n" if with_row else ""), encoding="utf-8")
        env = dict(os.environ, CUT_ROOT=str(root))
        return subprocess.run([sys.executable, str(pathlib.Path(__file__).resolve().parent / "check-cut-is-queued.py"), "packets/dia-%s" % stamp],
                              capture_output=True, text=True, env=env, cwd=str(root))


def no_lab_queue_case(lab):
    """A lab with no queue file is bridge-internal, not unlabelled; a card with no row at all stays red.

    2026-12-25: the desk cut two bridge-internal cards, both with a DISPATCH row naming lab `desk`, and the gate
    called them CUT_QUEUED_UNLABELLED with the sentence "no DISPATCH row names a lab". The row did name a lab.
    """
    with tempfile.TemporaryDirectory() as d:
        root = pathlib.Path(d)
        (root / "docs").mkdir()
        row = "" if not lab else "a-card\t%s\t2026-12-25\tx\t\tunrecorded\t\t\t\t\t\t\t\n" % lab
        (root / "docs" / "DISPATCH.tsv").write_text(HEAD + row, encoding="utf-8")
        (root / "packets" / "dia-20261225-0320" / "a-card").mkdir(parents=True)
        (root / "packets" / "dia-20261225-0320" / "a-card" / "SPEC.md").write_text("# a-card\n", encoding="utf-8")
        (root / "QUEUE-1NS.md").write_text("# QUEUE-1NS\n", encoding="utf-8")
        env = dict(os.environ, CUT_ROOT=str(root))
        return subprocess.run([sys.executable, str(pathlib.Path(__file__).resolve().parent / "check-cut-is-queued.py"), "packets/dia-20261225-0320"],
                              capture_output=True, text=True, env=env, cwd=str(root))


def bad_dir_case():
    """A positional that is not a directory must be refused, not read as a cut that holds no cards."""
    with tempfile.TemporaryDirectory() as d:
        root = pathlib.Path(d)
        (root / "docs").mkdir()
        (root / "docs" / "DISPATCH.tsv").write_text(HEAD, encoding="utf-8")
        env = dict(os.environ, CUT_ROOT=str(root))
        return subprocess.run([sys.executable, str(pathlib.Path(__file__).resolve().parent / "check-cut-is-queued.py"), "HEAD"],
                              capture_output=True, text=True, env=env, cwd=str(root))


REDACTION_MARK = "[product source removed 2026-12-25: 2 lines of product code; BLOCK 2536(a)]"


def redaction_case(kind):
    """The redaction branch, three ways (main, 2026-12-27).

    The gate printed "REFUSED" and exited 0 on a real cut, so the word was on a line about a run that refused
    nothing. It refuses now, and the three arms are what keeps that from becoming a gate that refuses real work:
    a near-miss is red, a clean cut that removes nothing says nothing, a proper redaction passes.
    """
    with tempfile.TemporaryDirectory() as d:
        root = pathlib.Path(d)
        (root / "docs").mkdir()
        (root / "tools").mkdir()
        (root / "docs" / "DISPATCH.tsv").write_text(HEAD + "a-card\t1ns\t2026-12-27\tx\t\tdispatched\t\t\t\t\t\t\n", encoding="utf-8")
        (root / "tools" / "check-no-product-source.py").write_text('print("blocks=0")\n', encoding="utf-8")
        stamp = datetime.datetime.now().strftime("%Y%m%d-%H%M")
        card = root / "packets" / ("dia-" + stamp) / "a-card"
        card.mkdir(parents=True)
        (card / "SPEC.md").write_text("# a-card\n```\nproduct line one\nproduct line two\n```\n", encoding="utf-8")
        (root / "QUEUE-1NS.md").write_text("# QUEUE-1NS\n\n| `a-card` | `packets/dia-%s/a-card` | `private` | ready |\n" % stamp, encoding="utf-8")
        env = dict(os.environ, GIT_AUTHOR_NAME="t", GIT_AUTHOR_EMAIL="t@t", GIT_COMMITTER_NAME="t", GIT_COMMITTER_EMAIL="t@t")
        for cmd in (["git", "init", "-q", "-b", "main"], ["git", "add", "-A"], ["git", "commit", "-qm", "base"]):
            sp.run(cmd, cwd=str(root), env=env, check=True, capture_output=True)
        if kind == "nearmiss":
            (card / "SPEC.md").write_text("# a-card\n```\n%s\n```\nand a sentence the redaction had no business adding\n" % REDACTION_MARK, encoding="utf-8")
            msg = "purge"
        elif kind == "proper":
            (card / "SPEC.md").write_text("# a-card\n```\n%s\n```\n" % REDACTION_MARK, encoding="utf-8")
            msg = "purge\n\nREDACTION blocks=1 lines=2"
        else:
            (card / "SPEC.md").write_text("# a-card\n```\nproduct line one\nproduct line two\n```\na new card sentence\n", encoding="utf-8")
            msg = "cut"
        sp.run(["git", "add", "-A"], cwd=str(root), env=env, check=True, capture_output=True)
        sp.run(["git", "commit", "-qm", msg], cwd=str(root), env=env, check=True, capture_output=True)
        e = dict(env, CUT_ROOT=str(root), CUT_REF_RANGE="HEAD~1...HEAD")
        return sp.run([sys.executable, str(pathlib.Path(__file__).resolve().parent / "check-cut-is-queued.py"), "--ref"],
                      capture_output=True, text=True, env=e, cwd=str(root))


CORRECTION_OLD = "the base is the file at the pin 5cb5d9a"
CORRECTION_NEW = "the base is the file at the pin 5cb5d9a, and the packet does not ship it"


def correction_case(kind):
    """The declared-correction branch, four ways (main, 2026-12-29).

    The desk corrected `in2-185`'s base sentence - a fact about what the packet holds, not a new task - and the gate
    refused it as a cut. The exemption is one declared line, so the negative arms are what keep it from becoming a
    hole: a sentence nobody declared is still a cut, and a declaration that does not name this exact removed line is
    still a cut. The locator arm proves the rule that already existed still passes untouched.
    """
    with tempfile.TemporaryDirectory() as d:
        root = pathlib.Path(d)
        (root / "docs").mkdir()
        (root / "docs" / "DISPATCH.tsv").write_text(HEAD + "a-card\t1ns\t2026-12-29\tx\t\tdispatched\t\t\t\t\t\t\n", encoding="utf-8")
        stamp = datetime.datetime.now().strftime("%Y%m%d-%H%M")
        card = root / "packets" / ("dia-" + stamp) / "a-card"
        card.mkdir(parents=True)
        if kind == "locator":
            old, new = "the blob 1a2b3c4 sits at the path", "the blob [product blob] sits at the path"
        else:
            old, new = CORRECTION_OLD, CORRECTION_NEW
        (card / "TASK.md").write_text("# a-card\n%s\n" % old, encoding="utf-8")
        (root / "QUEUE-1NS.md").write_text("# QUEUE-1NS\n\n| `a-card` | `packets/dia-%s/a-card` | `private` | ready |\n" % stamp, encoding="utf-8")
        env = dict(os.environ, GIT_AUTHOR_NAME="t", GIT_AUTHOR_EMAIL="t@t", GIT_COMMITTER_NAME="t", GIT_COMMITTER_EMAIL="t@t")
        for cmd in (["git", "init", "-q", "-b", "main"], ["git", "add", "-A"], ["git", "commit", "-qm", "base"]):
            sp.run(cmd, cwd=str(root), env=env, check=True, capture_output=True)
        if kind in ("declared", "mismatch"):
            target = old if kind == "declared" else "a line this packet never carried"
            (root / "QUEUE-DESK.md").write_text(
                "# QUEUE-DESK\n\nCORRECTION packets/dia-%s/a-card line=\"%s\" :: the packet does not ship the export "
                "and the base is named by its pin\n" % (stamp, target), encoding="utf-8")
        (card / "TASK.md").write_text("# a-card\n%s\n" % new, encoding="utf-8")
        sp.run(["git", "add", "-A"], cwd=str(root), env=env, check=True, capture_output=True)
        sp.run(["git", "commit", "-qm", "correct"], cwd=str(root), env=env, check=True, capture_output=True)
        e = dict(env, CUT_ROOT=str(root), CUT_REF_RANGE="HEAD~1...HEAD")
        return sp.run([sys.executable, str(pathlib.Path(__file__).resolve().parent / "check-cut-is-queued.py"), "--ref"],
                      capture_output=True, text=True, env=e, cwd=str(root))


def main():
    red, green = case(False), case(True)
    c_red, c_green = committed_case(False), committed_case(True)
    c_ok = c_red.returncode == 1 and "CUT_QUEUED_MISSING" in c_red.stdout and c_green.returncode == 0
    print(("PASS" if c_ok else "FAIL") + f" committed-cut-without-row={c_red.returncode} ({c_red.stdout.strip().splitlines()[0] if c_red.stdout.strip() else ''}) committed-cut-with-row={c_green.returncode}")
    w_red, w_green = window_case(False), window_case(True)
    w_ok = w_red.returncode == 1 and "CUT_QUEUED_MISSING" in w_red.stdout and w_green.returncode == 0
    print(("PASS" if w_ok else "FAIL") + f" cut-on-main-without-row={w_red.returncode} with-row={w_green.returncode}")
    plain = plain_row_case()
    plain_ok = plain.returncode == 0 and "CUT_QUEUED_OK" in plain.stdout
    print(("PASS" if plain_ok else "FAIL") + f" plain-row-shape={plain.returncode} ({plain.stdout.strip().splitlines()[0] if plain.stdout.strip() else ''})")
    # 2026-12-25 (main): the desk's exception ended when QUEUE-DESK.md was created. A desk card without its row is red
    # now, and the no-queue branch is proven with a lab that genuinely has no queue file.
    desk_red = desk_case(False)
    desk_green = desk_case(True)
    desk_ok = (desk_red.returncode == 1 and "CUT_QUEUED_MISSING" in desk_red.stdout
               and desk_green.returncode == 0 and "CUT_QUEUED_OK" in desk_green.stdout)
    print(("PASS" if desk_ok else "FAIL") + f" desk-card-without-row={desk_red.returncode} with-row={desk_green.returncode}")
    noq = no_lab_queue_case("gor")
    noq_ok = noq.returncode == 0 and "CUT_QUEUED_NO_LAB_QUEUE" in noq.stdout
    print(("PASS" if noq_ok else "FAIL") + f" lab-with-no-queue-file={noq.returncode} ({noq.stdout.strip().splitlines()[0] if noq.stdout.strip() else ''})")
    none = no_lab_queue_case("")
    none_ok = none.returncode == 1 and "CUT_QUEUED_UNLABELLED" in none.stdout
    print(("PASS" if none_ok else "FAIL") + f" no-dispatch-row={none.returncode} ({none.stdout.strip().splitlines()[0] if none.stdout.strip() else ''})")
    b = bad_dir_case()
    b_ok = b.returncode != 0 and "CUT_QUEUED_BAD_DIR" in (b.stdout + b.stderr)
    print(("PASS" if b_ok else "FAIL") + f" positional-not-a-dir={b.returncode}")
    ok = red.returncode == 1 and "CUT_QUEUED_MISSING" in red.stdout and green.returncode == 0 and "CUT_QUEUED_OK" in green.stdout and c_ok and w_ok and b_ok and desk_ok and noq_ok and none_ok and plain_ok
    print(("PASS" if ok else "FAIL") + f" empty-queue={red.returncode} ({red.stdout.strip().splitlines()[0] if red.stdout.strip() else ''}) with-row={green.returncode}")
    near = redaction_case("nearmiss")
    near_ok = near.returncode != 0 and "CUT_QUEUED_REDACTION_REFUSED" in near.stdout
    print(("PASS" if near_ok else "FAIL") + f" redaction-near-miss-is-red={near.returncode}")
    clean = redaction_case("clean")
    clean_ok = clean.returncode == 0 and "REFUSED" not in clean.stdout
    print(("PASS" if clean_ok else "FAIL") + f" clean-cut-says-nothing={clean.returncode}")
    proper = redaction_case("proper")
    proper_ok = proper.returncode == 0 and "CUT_QUEUED_REDACTION blocks=1" in proper.stdout
    print(("PASS" if proper_ok else "FAIL") + f" proper-redaction-passes={proper.returncode}")
    ok = ok and near_ok and clean_ok and proper_ok
    loc = correction_case("locator")
    loc_ok = loc.returncode == 0 and "CUT_QUEUED_CORRECTION" in loc.stdout
    print(("PASS" if loc_ok else "FAIL") + f" correction-locator-substitution={loc.returncode}")
    und = correction_case("undeclared")
    und_ok = und.returncode != 0 and "CUT_QUEUED_CORRECTION_REFUSED" in und.stdout
    print(("PASS" if und_ok else "FAIL") + f" correction-undeclared-sentence-is-red={und.returncode}")
    dec = correction_case("declared")
    dec_ok = dec.returncode == 0 and "CUT_QUEUED_CORRECTION_DECLARED" in dec.stdout
    print(("PASS" if dec_ok else "FAIL") + f" correction-declared-sentence-passes={dec.returncode}")
    mis = correction_case("mismatch")
    mis_ok = mis.returncode != 0 and "CUT_QUEUED_CORRECTION_REFUSED" in mis.stdout
    print(("PASS" if mis_ok else "FAIL") + f" correction-declaration-that-names-another-line-is-red={mis.returncode}")
    ok = ok and loc_ok and und_ok and dec_ok and mis_ok
    print("TEST_CUT_QUEUED_" + ("OK" if ok else "FAILED"))
    return 0 if ok else 1


if __name__ == "__main__":
    sys.exit(main())
