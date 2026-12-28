#!/usr/bin/env python3
"""The intake gate's own two directions: a row in scope with no target is red, and the baseline lowers the named count
without ever turning a verdict.

The count is the point. Option (c) took the gate out of the business of failing old rows, and the price of that is that the
old rows must stay visible: the run prints how many live rows have no landing target whether or not the number moved. This
test fails if the line disappears, and it fails if the baseline stops doing anything measurable.
"""
import os
import pathlib
import re
import subprocess
import sys
import tempfile

CHECK = "tools/check-landing-target.py"
COUNT = re.compile(r"landing_target_named_without_a_target=(\d+)")


def run(args, env=None):
    e = dict(os.environ)
    e.pop("LANDING_IN_SCOPE_LINES", None)
    e.update(env or {})
    return subprocess.run([sys.executable, CHECK, *args], capture_output=True, text=True, env=e)


def count_of(red):
    m = COUNT.search(red.stdout)
    return int(m.group(1)) if m else None


def main():
    ok = True

    # Direction 1: a row written under the format, with no target, is red and named.
    with tempfile.TemporaryDirectory() as d:
        p = pathlib.Path(d) / "DISPATCH.tsv"
        p.write_text("card\tstatus\ttarget_tree\n"
                     "a-card-that-names-nothing\tdispatched 09:00, no target\t\n"
                     "a-card-that-names-a-target\tdispatched 09:01, Landing target: gorav "
                     "`Sources/GorAVNativeProbeKit/PacketFeedMachine.swift`, `feed`.\tgorav\n")
        red = run(["--dispatch", str(p), "--baseline", "/dev/null"], {"LANDING_IN_SCOPE_LINES": "2"})
        green = run(["--dispatch", str(p), "--baseline", "/dev/null"], {"LANDING_IN_SCOPE_LINES": "3"})
        named = "a-card-that-names-nothing" in red.stdout and "NO_LANDING_TARGET" in red.stdout
        step_ok = (red.returncode == 1 and "LANDING_TARGET_RED" in red.stdout and named
                   and green.returncode == 0 and "LANDING_TARGET_OK" in green.stdout)
        # the count prints in both, and it does not change when the scope does: the scope decides the verdict, not the number
        step_ok = step_ok and count_of(red) == 1 and count_of(green) == 1
        print(("PASS" if step_ok else "FAIL") + f" in-scope-row-without-a-target-is-red={red.returncode} "
              f"({count_of(red)}) in-scope-row-with-a-target-is-green={green.returncode} ({count_of(green)})")
        ok = ok and step_ok

    # Direction 2: on the real tree the baseline lowers the named count and the verdict is green either way.
    no_base = run(["--baseline", "/dev/null"])
    with_base = run([])
    a, b = count_of(no_base), count_of(with_base)
    # The verdict is the same with and without the baseline - that is the point - but which verdict it is belongs to the tree,
    # not to this test: on a tree whose ledger was re-dated the run is red for a scope it cannot compute, and the count still
    # has to move. So compare the two verdicts to each other rather than to a word.
    def verdict(out):
        # NOTHING_TO_MEASURE is a verdict too: the gate measured and the push scope held no landing row, which is
        # what tools/gate_line.py prints for every gate that shares it. The list is the gate's own vocabulary.
        for w in ("LANDING_TARGET_OK", "LANDING_TARGET_SCOPE_REDATED", "LANDING_TARGET_RED",
                  "LANDING_TARGET_NOTHING_TO_MEASURE"):
            if w in out:
                return w
        return None
    step_ok = (a is not None and b is not None and b < a
               and verdict(no_base.stdout) is not None and verdict(no_base.stdout) == verdict(with_base.stdout))
    print(("PASS" if step_ok else "FAIL") + f" baseline-lowers-the-count-without-a-verdict "
          f"no-baseline={a} with-baseline={b}")
    ok = ok and step_ok

    # Direction 3: a shape-2 reference resolves to a record that names its card, and fails when it does not.
    with tempfile.TemporaryDirectory() as d:
        recs = pathlib.Path(d) / "card-records"
        recs.mkdir()
        (recs / "a-card-with-a-record.md").write_text("card: a-card-with-a-record\nrepo: gorav\n")
        (recs / "a-card-with-a-stolen-record.md").write_text("card: some-other-card\nrepo: gorav\n")
        (recs / "a-card-in-the-wrong-tree.md").write_text("card: a-card-in-the-wrong-tree\nrepo: gor\n")
        p = pathlib.Path(d) / "DISPATCH.tsv"
        shape2 = "returned-accepted; landing target: private, held by the desk in `desk:card/%s`; reason: the landing is private"
        p.write_text("card\tstatus\ttarget_tree\n"
                     + "a-card-with-a-record\t" + (shape2 % "a-card-with-a-record") + "\tgorav\n"
                     + "a-card-with-a-stolen-record\t" + (shape2 % "a-card-with-a-stolen-record") + "\tgorav\n"
                     + "a-card-with-no-record\t" + (shape2 % "a-card-with-no-record") + "\tgorav\n"
                     + "a-card-in-the-wrong-tree\t" + (shape2 % "a-card-in-the-wrong-tree") + "\tgorav\n")
        env = {"DESK_CARD_RECORDS": str(recs), "LANDING_IN_SCOPE_LINES": "2 3 4 5"}
        red = run(["--dispatch", str(p), "--baseline", "/dev/null"], env)
        good = run(["--dispatch", str(p), "--baseline", "/dev/null"],
                   {"DESK_CARD_RECORDS": str(recs), "LANDING_IN_SCOPE_LINES": "2"})
        named = all(f"DESK_CARD_RECORD_UNRESOLVED {c}" in red.stdout
                    for c in ("a-card-with-a-stolen-record", "a-card-with-no-record", "a-card-in-the-wrong-tree")) \
                and "repo-mismatch" in red.stdout
        step_ok = (red.returncode == 1 and named and "a-card-with-a-record" not in red.stdout.split("landing_target live_rows")[0]
                   and good.returncode == 0 and "LANDING_TARGET_OK" in good.stdout)
        print(("PASS" if step_ok else "FAIL") + f" shape-2-record-resolves={red.returncode} ({count_of(red)}) with-record-green={good.returncode}")
        ok = ok and step_ok

    # Direction 5: a whole-file rewrite must not re-date every row into scope. Two rows, then a commit that adds a column to
    # both: blame puts every line on the rewrite, which is not the format commit, so the run says the scope is unresolved and
    # fails without naming a row. A gate that answered "332 rows without a target" there would be reporting its own blindness
    # as a finding.
    with tempfile.TemporaryDirectory() as d:
        def git(*a):
            subprocess.run(["git", "-C", d, *a], capture_output=True, text=True,
                           env={**os.environ, "GIT_AUTHOR_NAME": "t", "GIT_AUTHOR_EMAIL": "t@t",
                                "GIT_COMMITTER_NAME": "t", "GIT_COMMITTER_EMAIL": "t@t"})
        git("init", "-q", ".")
        f = pathlib.Path(d) / "DISPATCH.tsv"
        f.write_text("card\tstatus\ttarget_tree\n"
                     "card-a\tdispatched, no target\t\n"
                     "card-b\tdispatched, no target\t\n")
        git("add", "-A"); git("commit", "-qm", "rule 187 gets a private-landing shape")
        f.write_text("card\tstatus\ttarget_tree\tcleared_by\n"
                     "card-a\tdispatched, no target\t\t-\n"
                     "card-b\tdispatched, no target\t\t-\n")
        git("add", "-A"); git("commit", "-qm", "a column is added to every row")
        e = dict(os.environ); e.pop("LANDING_IN_SCOPE_LINES", None); e.pop("LANDING_FORMAT_COMMIT", None)
        e["LANDING_SCOPE_DECLARATIONS"] = str(pathlib.Path(d) / "no-declarations.tsv")
        r = subprocess.run([sys.executable, os.path.abspath(CHECK), "--dispatch", str(f), "--baseline", "/dev/null",
                            "--base", ""],
                           capture_output=True, text=True, env=e, cwd=d)
        step_ok = (r.returncode == 1 and "LANDING_TARGET_SCOPE_REDATED" in r.stdout
                   and "NO_LANDING_TARGET" not in r.stdout and "LANDING_TARGET_OK" not in r.stdout
                   and "landing_target_named_without_a_target=2" in r.stdout)
        print(("PASS" if step_ok else "FAIL") + f" a-rewrite-does-not-re-date-the-scope rc={r.returncode} "
              + ("redated" if "SCOPE_REDATED" in r.stdout else "not-redated")
              + (" rows-failed" if "NO_LANDING_TARGET" in r.stdout else " no-row-failed"))
        ok = ok and step_ok

    # Direction 6: the ruler is the push. A row this push changed is in scope and judged; a row it did not change is not,
    # even when it has no target. This is the difference between a gate that reports a push and one that reports history.
    with tempfile.TemporaryDirectory() as d:
        def git6(*a):
            subprocess.run(["git", "-C", d, *a], capture_output=True, text=True,
                           env={**os.environ, "GIT_AUTHOR_NAME": "t", "GIT_AUTHOR_EMAIL": "t@t",
                                "GIT_COMMITTER_NAME": "t", "GIT_COMMITTER_EMAIL": "t@t"})
        git6("init", "-q", ".")
        f = pathlib.Path(d) / "DISPATCH.tsv"
        f.write_text("card\tstatus\ttarget_tree\n"
                     "old-card-without-a-target\tdispatched, no target\t\n")
        git6("add", "-A"); git6("commit", "-qm", "rule 187 gets a private-landing shape")
        base = subprocess.run(["git", "-C", d, "rev-parse", "HEAD"], capture_output=True, text=True).stdout.strip()
        f.write_text("card\tstatus\ttarget_tree\n"
                     "old-card-without-a-target\tdispatched, no target\t\n"
                     "new-card-without-a-target\tdispatched, no target\t\n")
        git6("add", "-A"); git6("commit", "-qm", "a push adds one row")
        e = dict(os.environ); e.pop("LANDING_IN_SCOPE_LINES", None)
        e["LANDING_SCOPE_DECLARATIONS"] = str(pathlib.Path(d) / "no-declarations.tsv")
        r = subprocess.run([sys.executable, os.path.abspath(CHECK), "--dispatch", str(f), "--baseline", "/dev/null",
                            "--base", base], capture_output=True, text=True, env=e, cwd=d)
        named = [l for l in r.stdout.split("\n") if l.startswith("NO_LANDING_TARGET")]
        step_ok = (r.returncode == 1 and named == ["NO_LANDING_TARGET new-card-without-a-target"]
                   and "rows_in_scope=1" in r.stdout)
        print(("PASS" if step_ok else "FAIL") + f" scope-is-the-push rc={r.returncode} named={named} "
              + ("one-row-in-scope" if "rows_in_scope=1" in r.stdout else "scope-not-one-row"))
        ok = ok and step_ok

    # Direction 7: a declaration that omits a changed line is a red, and a declaration that merely outlived its push is not.
    # The two refusals look alike from outside and could not be more different: the first is a gate talked out of looking at
    # work, the second is a file the desk has not pruned. The verifier is the croupier's tool, so this fixture stands in for it
    # and checks only what this gate does with each verdict.
    with tempfile.TemporaryDirectory() as d:
        d = pathlib.Path(d)
        (d / "DISPATCH.tsv").write_text("card\tstatus\ttarget_tree\n"
                                        "a-card\tdispatched, no target\t\n")
        # The stale case falls back to the push diff, so the fixture needs a base that resolves.
        subprocess.run(["git", "-C", str(d), "init", "-q", "."], capture_output=True)
        subprocess.run(["git", "-C", str(d), "add", "-A"], capture_output=True)
        subprocess.run(["git", "-C", str(d), "-c", "user.name=t", "-c", "user.email=t@t", "commit", "-qm", "base"],
                       capture_output=True)
        (d / "decl.tsv").write_text("card\tpath\tline\tsha256\tdeclared_by\tdeclared_at\tnote\tbase_ref\n"
                                    "a-card\tdocs/DISPATCH.tsv\t2\tabc\tdesk\t2026-12-23\tx\torigin/main\n")
        fake_red = d / "verifier-red.py"
        fake_red.write_text("import sys\nprint('SCOPE_UNDECLARED_CHANGE docs/DISPATCH.tsv:2')\n"
                            "print('SCOPE_DECLARATION rows=1 declared=1 bad=1 base=x')\n"
                            "print('SCOPE_DECLARATION_RED')\nsys.exit(1)\n")
        fake_stale = d / "verifier-stale.py"
        fake_stale.write_text("import sys\nprint('SCOPE_DECLARATION_UNCHANGED docs/DISPATCH.tsv:2')\n"
                              "print('SCOPE_DECLARATION rows=1 declared=1 bad=1 base=x')\n"
                              "print('SCOPE_DECLARATION_RED')\nsys.exit(1)\n")
        fake_ok = d / "verifier-ok.py"
        fake_ok.write_text("import sys\nprint('SCOPE_DECLARATION rows=1 declared=1 bad=0 base=x')\n"
                           "print('SCOPE_DECLARATION_OK')\nsys.exit(0)\n")
        e = dict(os.environ); e.pop("LANDING_IN_SCOPE_LINES", None)
        e.update({"LANDING_SCOPE_DECLARATIONS": str(d / "decl.tsv")})
        red = subprocess.run([sys.executable, os.path.abspath(CHECK), "--dispatch", str(d / "DISPATCH.tsv"),
                              "--baseline", "/dev/null", "--base", "HEAD"],
                             capture_output=True, text=True, env={**e, "LANDING_SCOPE_CHECKER": str(fake_red)}, cwd=d)
        stale = subprocess.run([sys.executable, os.path.abspath(CHECK), "--dispatch", str(d / "DISPATCH.tsv"),
                                "--baseline", "/dev/null", "--base", "HEAD"],
                               capture_output=True, text=True, env={**e, "LANDING_SCOPE_CHECKER": str(fake_stale)}, cwd=d)
        good = subprocess.run([sys.executable, os.path.abspath(CHECK), "--dispatch", str(d / "DISPATCH.tsv"),
                               "--baseline", "/dev/null", "--base", "HEAD"],
                              capture_output=True, text=True, env={**e, "LANDING_SCOPE_CHECKER": str(fake_ok)}, cwd=d)
        step_ok = (red.returncode == 1 and "DECLARATION_REFUSED" in red.stdout
                   and stale.returncode == 0 and "STALE_IGNORED" in stale.stdout
                   and good.returncode == 0 and "state=declared" in good.stdout)
        print(("PASS" if step_ok else "FAIL") + f" a-declaration-that-omits-a-changed-line-is-red={red.returncode} "
              f"a-stale-declaration-is-not={stale.returncode} an-honest-declaration-is-used={good.returncode}")
        ok = ok and step_ok

    print("TEST_CHECK_LANDING_TARGET_" + ("OK" if ok else "FAILED"))
    return 0 if ok else 1


if __name__ == "__main__":
    sys.exit(main())
