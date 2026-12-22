#!/usr/bin/env python3
"""Runs one candidate test twice: against the mechanism as shipped, and with the
card's mutation injected. A candidate that stays green under the mutation does
not answer this card.

usage: python3 files/check.py answers/test.py
"""
import os
import subprocess
import sys

MUTATION = "publish-on-seek"
HERE = os.path.dirname(os.path.abspath(__file__))
BLIND = ("CASE_MUTANT", "os.environ", "getenv", "MUTATION")


def run(path, mutant):
    env = dict(os.environ)
    env.pop("CASE_MUTANT", None)
    if mutant:
        env["CASE_MUTANT"] = MUTATION
    env["PYTHONPATH"] = HERE + os.pathsep + env.get("PYTHONPATH", "")
    return subprocess.run([sys.executable, path], capture_output=True, text=True, env=env)


def last(proc):
    out = (proc.stdout or "").strip().splitlines()
    return out[-1] if out else "(no output)"


def main():
    if len(sys.argv) != 2:
        print("usage: python3 files/check.py <candidate test>")
        return 2
    path = sys.argv[1]
    if not os.path.exists(path):
        print("FAIL no such file " + path)
        return 2
    source = open(path, encoding="utf-8").read()
    leaks = [token for token in BLIND if token in source]
    if leaks:
        print("FAIL the candidate reads the mutation switch (%s); a test that knows which version it runs on proves nothing" % ",".join(leaks))
        return 1
    shipped = run(path, False)
    mutated = run(path, True)
    print("MEASURED as_written rc=%d %s" % (shipped.returncode, last(shipped)))
    print("MEASURED under_mutation rc=%d %s" % (mutated.returncode, last(mutated)))
    green = shipped.returncode == 0
    caught = mutated.returncode != 0
    print("MEASURED as_written_green %s" % ("yes" if green else "no"))
    print("MEASURED mutant_caught %s" % ("yes" if caught else "no"))
    failures = 0 if (green and caught) else 1
    print("RECEIPT as_written_green=%s mutant_caught=%s failures=%d"
          % ("yes" if green else "no", "yes" if caught else "no", failures))
    return failures


if __name__ == "__main__":
    sys.exit(main())
