"""Compare the engine against the independent reference over the whole corpus, point by point.

The comparison is only evidence while the two implementations share nothing. This script asserts that:
the reference module must not import the engine, and the engine module must not import the reference.

A mismatch prints DIFFERENTIAL_MISMATCH with the timeline, the probe, both answers, and the total, and
exits 1.
"""
import ast
import sys

import corpus
import engine
import reference

passed = 0
failed = 0


def record(name, ok, detail=""):
    global passed, failed
    if ok:
        passed += 1
        print("PASS %s" % name)
    else:
        failed += 1
        print("FAIL %s %s" % (name, detail))


def imports_of(module):
    """The module names a file actually imports, read from its syntax tree, not from its text: a
    docstring that mentions a name is not a dependency and a comment is not a dependency either."""
    tree = ast.parse(open(module.__file__, encoding="utf-8").read())
    names = set()
    for node in ast.walk(tree):
        if isinstance(node, ast.Import):
            names.update(alias.name.split(".")[0] for alias in node.names)
        elif isinstance(node, ast.ImportFrom):
            names.add((node.module or "").split(".")[0])
    return names


def main():
    record("the reference does not import the engine",
           "engine" not in imports_of(reference), "SHARED_DEPENDENCY %s" % sorted(imports_of(reference)))
    record("the engine does not import the reference",
           "reference" not in imports_of(engine), "SHARED_DEPENDENCY %s" % sorted(imports_of(engine)))
    rows = 0
    mismatches = 0
    for name, cues in sorted(corpus.corpus().items()):
        for pts in corpus.probes(cues):
            rows += 1
            got = engine.answer(cues, pts)
            want = reference.reference_answer(cues, pts)
            if got != want:
                mismatches += 1
                print("DIFFERENTIAL_MISMATCH %s pts=%s engine=%r reference=%r" % (name, pts, got, want))
    allcues = [c for cues in corpus.corpus().values() for c in cues]
    record("the corpus carries a zero-length cue", any(c[1] == c[2] for c in allcues), "NO_ZERO_LENGTH")
    record("the corpus carries a crossed arrangement",
           any(a[0] > b[0] and a[1] < b[1] for a in allcues for b in allcues), "NO_CROSSED")
    record("a hand-checked pair agrees in both implementations",
           engine.answer(corpus.TIMELINES["overlap"], 3.5) == ("late", "early")
           and reference.reference_answer(corpus.TIMELINES["overlap"], 3.5) == ("late", "early"),
           "GOLDEN_PAIR_DISAGREES")
    record("every corpus point answered by both implementations", rows > 0, "rows=%d" % rows)
    record("the two implementations agree at every point", mismatches == 0, "mismatches=%d" % mismatches)
    if failed:
        print("CHECKS_FAILED n=%d" % failed)
        print("DIFFERENTIAL rows=%d mismatches=%d" % (rows, mismatches))
        return 1
    print("DIFFERENTIAL rows=%d mismatches=0" % rows)
    print("ALL_CHECKS_PASS n=%d" % passed)
    return 0


if __name__ == "__main__":
    sys.exit(main())
