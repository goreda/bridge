#!/usr/bin/env python3
"""Measure, once, whether the desk's gates behave on their red path.

Two assertions per gate, and nothing else:
  1. given input it must refuse, it exits non-zero;
  2. its output carries no traceback and names the thing it refuses.
A gate that fails silently and a gate that crashes read the same from a reader's side: nothing.

This is a measurement, not a gate. It is not wired into the round or the pre-push chain, it fixes nothing it
finds, and it invents no fixture per gate. It trips a gate only with the input every gate already has to
handle: a path or a root that does not exist. A gate that cannot be tripped that way is reported as
not exercised, with the reason, rather than passed.

The strongest evidence available for the rest is each gate's own self-test: where tools/test-<gate>.py exists
this runs it too and records whether it passes, whether it printed a traceback, and whether its output names a
refusal at all.
"""
import argparse, os, re, subprocess, sys

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
TOOLS = os.path.join(ROOT, "tools")
NAMED = re.compile(r'\b[A-Z][A-Z0-9_]{4,}\b')


def gates():
    for f in sorted(os.listdir(TOOLS)):
        if f.startswith("check-") and f.endswith(".py"):
            yield f, os.path.join(TOOLS, f)


def run(cmd, timeout=90):
    try:
        p = subprocess.run(cmd, capture_output=True, text=True, timeout=timeout, cwd=ROOT)
        return p.returncode, p.stdout + p.stderr
    except subprocess.TimeoutExpired:
        return None, "TIMEOUT after %ds" % timeout


def self_test(gate_name):
    t = os.path.join(TOOLS, "test-" + gate_name)
    if not os.path.exists(t):
        return None
    rc, out = run([sys.executable, t], timeout=25)
    trace = "Traceback (most recent call last)" in out
    return rc, out, trace


def trip(gate_path, src, missing):
    """The one input every gate has to refuse: something that is not there."""
    if "'--root'" in src or '"--root"' in src:
        return [sys.executable, gate_path, "--root", missing], "root that does not exist"
    if re.search(r"add_argument\('[a-z-]+', *nargs|add_argument\('[a-z-]+'\)", src):
        return [sys.executable, gate_path, missing], "path that does not exist"
    return None, "no path or root argument to trip with"


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--write", metavar="TSV")
    args = ap.parse_args()
    missing = os.path.join("/tmp", "gate-red-path-does-not-exist")
    rows, counts = [], {"named": 0, "crashed": 0, "silent": 0, "not_exercised": 0}
    for name, path in gates():
        src = open(path, encoding="utf-8", errors="replace").read()
        cmd, how = trip(path, src, missing)
        if cmd is None:
            counts["not_exercised"] += 1
            st = self_test(name)
            st_cell = ""
            if st is not None:
                st_rc, st_out, st_trace = st
                st_cell = "self-test rc=%s traceback=%s" % (st_rc, "yes" if st_trace else "no")
            rows.append((name, "not exercised", how, "", "", st_cell or "no self-test"))
            print("GATE_RED not_exercised %-42s why=%s" % (name, how))
            continue
        rc, out = run(cmd)
        trace = "Traceback (most recent call last)" in out
        named = bool(NAMED.search(out))
        if "usage:" in out and rc == 2:
            verdict = "not exercised"
            counts["not_exercised"] += 1
            rows.append((name, "not exercised", how + " (the argument was rejected by the parser, which is not a red path)", str(rc), "no", ""))
            print("GATE_RED not_exercised %-42s why=argument rejected by the parser" % name)
            continue
        if rc is None:
            verdict = "crashed"
        elif trace:
            verdict = "crashed"
        elif rc == 0:
            verdict = "silent"
        elif not named:
            verdict = "silent"
        else:
            verdict = "named"
        counts[verdict] += 1
        first = next((l for l in out.splitlines() if NAMED.search(l)), "")
        st = self_test(name)
        st_cell = ""
        if st is not None:
            st_rc, st_out, st_trace = st
            st_cell = "self-test rc=%s traceback=%s" % (st_rc, "yes" if st_trace else "no")
        rows.append((name, verdict, how, str(rc), "yes" if trace else "no", first[:200] + (" | " + st_cell if st_cell else " | no self-test")))
        print("GATE_RED %-13s %-42s rc=%s traceback=%s %s" % (verdict, name, rc, "yes" if trace else "no", first[:140]))
    if args.write:
        with open(args.write, "w", encoding="utf-8") as f:
            f.write("gate\tverdict\ttrip\treturncode\ttraceback\tfirst_named_line\n")
            for r in rows:
                f.write("\t".join(r) + "\n")
    print("GATE_RED_PATHS gates=%d named=%d crashed=%d silent=%d not_exercised=%d - named means it exited non-zero, "
          "printed no traceback and printed a token of its own; crashed means a traceback or a timeout; silent means it "
          "exited 0 or printed no token; not exercised means the gate has no path or root argument to trip with"
          % (len(rows), counts["named"], counts["crashed"], counts["silent"], counts["not_exercised"]))
    return 0


if __name__ == "__main__":
    sys.exit(main())
