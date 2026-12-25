#!/usr/bin/env python3
"""Every packet carries a landing assertion: what the landing step must make true in the tree.

Why this exists (2026-12-25, main): the returns seat could not answer "how many cards are in the product but not
recorded as landed", because for 50 of 115 rows the packet never says what would count as landed - 23 name no
machine-readable target at all and others name a capture shape rather than a product symbol. Its harness got a quarter
of the known rows wrong for that reason alone. A return carries what the lab measured, not an assertion the landing
step can be held to; that is the defect, and it is not the labs' fault.

So the packet names the assertion when it is cut, and the landing cell becomes checkable by machine.

LANDING.txt, one line:
    assert symbol <name>        a product symbol that must exist in the tree after landing
    assert test <command>       a test that must pass
    assert file <path>          a file the landing must create or change
    none - <reason>             the card genuinely cannot name one; the reason is required, so the absence is a
                                decision rather than an omission

Usage: check-packet-landing.py [--all] [packet ...]
Exit 0 green, 1 red. A packet cut before this rule is listed in tools/landing-baseline.txt and is counted, not failed.
"""
import pathlib
import sys

ROOT = pathlib.Path(__file__).resolve().parent.parent
BASELINE = ROOT / "tools" / "landing-baseline.txt"
KINDS = ("symbol", "test", "file")


def baseline():
    """(paths, ceiling). The ceiling is the count the file declares, and it may only fall.

    A baseline is a debt, not an amnesty (main, 2026-12-25): if a packet cut without LANDING.txt can be added to this
    file, the gate goes green and the defect it exists to catch is inside the gate. So the file carries its own count
    and the gate fails when the list grows past it.
    """
    if not BASELINE.is_file():
        return set(), 0
    lines = BASELINE.read_text(encoding="utf-8").splitlines()
    ceiling = 0
    for l in lines:
        if l.startswith("# count="):
            try:
                ceiling = int(l.split("=", 1)[1].strip())
            except ValueError:
                ceiling = -1
    paths = {l.strip() for l in lines if l.strip() and not l.startswith("#")}
    return paths, ceiling


def read_assertion(packet):
    f = packet / "LANDING.txt"
    if not f.is_file():
        return None, "no LANDING.txt"
    lines = [l.strip() for l in f.read_text(encoding="utf-8").splitlines() if l.strip() and not l.startswith("#")]
    if not lines:
        return None, "LANDING.txt holds no assertion"
    if len(lines) > 1:
        return None, "LANDING.txt holds %d lines; one assertion per packet" % len(lines)
    line = lines[0]
    if line.startswith("none"):
        rest = line[4:].lstrip(" -")
        if not rest:
            return None, "`none` with no reason: the absence has to be a decision"
        return ("none", rest), ""
    parts = line.split(None, 2)
    if len(parts) < 3 or parts[0] != "assert" or parts[1] not in KINDS:
        return None, "unreadable assertion %r (want `assert symbol|test|file <value>` or `none - <reason>`)" % line
    return (parts[1], parts[2]), ""


def main(argv):
    bad = argv and [a for a in argv if a.startswith("--") and a != "--all"]
    if bad:
        print("BAD_ARG check-packet-landing.py does not understand %s, so it did not run" % ", ".join(bad))
        return 2
    named = [pathlib.Path(a) for a in argv if not a.startswith("--")]
    packets = named or sorted(p for p in (ROOT / "packets").glob("dia-*/*") if p.is_dir())
    rc = 0
    base, ceiling = baseline()
    if ceiling and len(base) > ceiling:
        print("LANDING_BASELINE_GREW %d names against a declared ceiling of %d: a packet was added to the baseline "
              "instead of carrying an assertion" % (len(base), ceiling))
        rc = 1
    kinds, exempt, missing = {}, 0, []
    for p in packets:
        rel = str(p.relative_to(ROOT)) if str(p).startswith(str(ROOT)) else str(p)
        got, why = read_assertion(p)
        if got is None:
            if rel in base:
                exempt += 1
                continue
            print("LANDING_MISSING %s %s" % (rel, why))
            missing.append(rel)
            rc = 1
            continue
        kinds[got[0]] = kinds.get(got[0], 0) + 1
    print("packet_landing packets=%d asserted=%d none=%d baselined=%d missing=%d"
          % (len(packets), sum(v for k, v in kinds.items() if k != "none"), kinds.get("none", 0), exempt, len(missing)))
    for k in sorted(kinds):
        print("LANDING_KIND %s %d" % (k, kinds[k]))
    print(("LANDING_RED packets=%d missing=%d" % (len(packets), len(missing))) if rc
          else ("LANDING_OK packets=%d missing=0" % len(packets)))
    return rc


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
