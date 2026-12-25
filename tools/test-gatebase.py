#!/usr/bin/env python3
"""Controls for gatebase: a base that cannot be resolved is red and carries no count.

Measured 2026-12-25: check-packet-carries-base.py read RED files=11 violations=11 with the base and GREEN files=0
violations=0 without it, and five more gates changed colour or went silent the same way. The fix is only worth
anything if the refusal can be shown to happen, so this file builds the two states in a scratch repository and
asserts the outcome of each.
"""
import os
import pathlib
import subprocess
import sys
import tempfile

sys.path.insert(0, str(pathlib.Path(__file__).resolve().parent))
import gatebase  # noqa: E402

FAIL = []


def check(name, cond, detail=""):
    print(("ok   " if cond else "FAIL ") + name + (("  " + detail) if detail and not cond else ""))
    if not cond:
        FAIL.append(name)


def git(repo, *args):
    return subprocess.run(["git", "-C", str(repo), *args], capture_output=True, text=True)


def main():
    tmp = pathlib.Path(tempfile.mkdtemp())
    repo = tmp / "r"
    repo.mkdir()
    git(repo, "init", "-q")
    git(repo, "config", "user.email", "t@t")
    git(repo, "config", "user.name", "t")
    (repo / "a").write_text("1\n")
    git(repo, "add", "a")
    git(repo, "commit", "-qm", "one")
    head = git(repo, "rev-parse", "HEAD").stdout.strip()

    # 1. a ref that does not resolve raises, and says which name failed
    for k in ("GATE_BASE_SHA", "CUT_REF_RANGE", "GATE_BASE_REF"):
        os.environ.pop(k, None)
    try:
        gatebase.resolve("origin/main", root=repo)
        check("a missing base raises BaseUnresolved", False)
    except gatebase.BaseUnresolved as exc:
        check("a missing base raises BaseUnresolved", "origin/main" in str(exc), str(exc))

    # 2. a ref that does resolve comes back as a sha, not as the name
    git(repo, "update-ref", "refs/remotes/origin/main", head)
    sha = gatebase.resolve("origin/main", root=repo)
    check("a resolving base comes back as a sha", sha == head and sha != "origin/main", sha)

    # 3. GATE_BASE_SHA wins over the ref name: prepush resolved once and the gates beside each other must agree
    os.environ["GATE_BASE_SHA"] = "0" * 40
    try:
        gatebase.resolve("origin/main", root=repo)
        check("a GATE_BASE_SHA that is not a commit raises", False)
    except gatebase.BaseUnresolved:
        check("a GATE_BASE_SHA that is not a commit raises", True)
    os.environ["GATE_BASE_SHA"] = head
    check("GATE_BASE_SHA is used as given", gatebase.resolve("nonsense-ref", root=repo) == head)

    # 4. CUT_REF_RANGE's left side is the base, and a range whose left side does not resolve raises
    del os.environ["GATE_BASE_SHA"]
    os.environ["CUT_REF_RANGE"] = head + "...HEAD"
    check("CUT_REF_RANGE's left side is the base", gatebase.resolve(root=repo) == head)
    os.environ["CUT_REF_RANGE"] = "deadbeef...HEAD"
    try:
        gatebase.resolve(root=repo)
        check("a CUT_REF_RANGE with an unresolvable left side raises", False)
    except gatebase.BaseUnresolved:
        check("a CUT_REF_RANGE with an unresolvable left side raises", True)

    # 5. the refusal prints two lines, names the gate, carries no count, and returns non-zero
    del os.environ["CUT_REF_RANGE"]
    p = subprocess.run([sys.executable, "-c",
                        "import sys; sys.path.insert(0, %r); import gatebase;"
                        "sys.exit(gatebase.refuse('g.py', gatebase.BaseUnresolved('x does not resolve')))"
                        % str(pathlib.Path(__file__).resolve().parent)],
                       capture_output=True, text=True)
    out = p.stdout
    check("the refusal exits non-zero", p.returncode == 1, str(p.returncode))
    check("the refusal names the gate", "gate=g.py" in out, out)
    check("the refusal prints BASE_UNRESOLVED and a red", "BASE_UNRESOLVED " in out and "BASE_UNRESOLVED_RED" in out, out)
    check("the refusal carries no count", "files=" not in out and "rows=" not in out and "=" not in out.split("no count")[0].replace("gate=g.py", "").replace("BASE_UNRESOLVED ", ""), out)

    print("gatebase_fail=%d" % len(FAIL))
    print("GATEBASE_OK" if not FAIL else "GATEBASE_RED " + ", ".join(FAIL))
    return 1 if FAIL else 0


if __name__ == "__main__":
    sys.exit(main())
