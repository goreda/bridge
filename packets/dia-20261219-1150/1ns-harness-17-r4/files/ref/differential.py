"""Compare the engine against the independent reference over the whole corpus, point by point.

What this file checks, and why each check is written the way it is:

- the two implementations share nothing, checked as transitive import sets rather than direct imports:
  a third module imported by both would be shared code even though neither names the other;
- the number of comparisons is pinned to an exact count. "greater than zero" would let the corpus
  shrink silently and leave the gate green;
- the properties the corpus is supposed to carry are checked per fixture, not in aggregate: a named
  fixture that loses its crossed arrangement or its zero-length cue is red even when the rest of the
  corpus still has one;
- a hand-checked pair and a same-track suppression pair pin the rule itself, because agreement between
  two implementations cannot prove the rule is right.

A mismatch prints DIFFERENTIAL_MISMATCH with the timeline, the probe, both answers and the total.
"""
import ast
import os
import sys

import corpus
import engine
import reference

EXPECTED_COMPARISONS = 754

# Named fixtures whose name is a claim about the corpus.
CROSSED_FIXTURES = ("crossed", "crossed3")
ZERO_FIXTURES = ("zero", "distractor", "latezero")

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


def direct_imports(path):
    tree = ast.parse(open(path, encoding="utf-8").read())
    names = set()
    for node in ast.walk(tree):
        if isinstance(node, ast.Import):
            names.update(alias.name.split(".")[0] for alias in node.names)
        elif isinstance(node, ast.ImportFrom):
            names.add((node.module or "").split(".")[0])
    return names


def transitive_imports(path, here):
    """Every local module reachable from a file's imports, following local files only."""
    seen = set()
    stack = [path]
    while stack:
        current = stack.pop()
        for name in direct_imports(current):
            candidate = os.path.join(here, name + ".py")
            if os.path.isfile(candidate) and candidate not in seen:
                seen.add(candidate)
                stack.append(candidate)
    return seen


def crossed(cues):
    """True when some probe has two or more covering cues and the latest-starting one is not the
    lowest track: the arrangement where a rule using track order instead of start order would answer
    differently. Checked at the corpus probes rather than by a pairwise shape test, because the
    pairwise shape misses the arrangement where the lower track starts first."""
    for pts in corpus.probes(cues):
        cs = engine.covering(cues, pts)
        if len(cs) < 2 or len({c[0] for c in cs}) < 2:
            continue
        lowest = min(cs, key=lambda c: (c[0], cues.index(c)))
        if engine.winner_of(cs) is not lowest:
            return True
    return False


def main():
    here = os.path.dirname(os.path.abspath(__file__))
    ref_set = transitive_imports(reference.__file__, here)
    eng_set = transitive_imports(engine.__file__, here)
    record("the reference and the engine share no local module, transitively",
           not (ref_set & eng_set),
           "SHARED_DEPENDENCY %s" % sorted(os.path.basename(p) for p in ref_set & eng_set))

    timelines = corpus.corpus()
    for name in CROSSED_FIXTURES:
        record("fixture %s still carries a crossed arrangement" % name, crossed(timelines[name]), "NO_CROSSED")
    for name in ZERO_FIXTURES:
        record("fixture %s still carries a zero-length cue" % name,
               any(c[1] == c[2] for c in timelines[name]), "NO_ZERO_LENGTH")

    record("a hand-checked overlap pair agrees in both implementations",
           engine.answer(corpus.TIMELINES["overlap"], 3.5) == ("late", "early")
           and reference.reference_answer(corpus.TIMELINES["overlap"], 3.5) == ("late", "early"),
           "GOLDEN_PAIR_DISAGREES")
    record("losers on the same track are named in file order, not in name order or start order",
           engine.answer(corpus.TIMELINES["sametrack"], 6.0) == ("top1", "zulu|alpha|mike")
           and reference.reference_answer(corpus.TIMELINES["sametrack"], 6.0) == ("top1", "zulu|alpha|mike"),
           "SAMETRACK_ORDER_DISAGREES")
    losers = [c for c in corpus.TIMELINES["sametrack"] if c[0] == 0]
    file_order = "|".join(c[3] for c in losers)
    name_order = "|".join(sorted(c[3] for c in losers))
    start_order = "|".join(c[3] for c in sorted(losers, key=lambda c: c[1]))
    record("the same-track fixture tells file order from name order",
           file_order != name_order and engine.answer(corpus.TIMELINES["sametrack"], 6.0)[1] != name_order,
           "FIXTURE_NOT_DISCRIMINATING_NAME")
    record("the same-track fixture tells file order from start order",
           file_order != start_order and engine.answer(corpus.TIMELINES["sametrack"], 6.0)[1] != start_order,
           "FIXTURE_NOT_DISCRIMINATING_START")

    rows = 0
    mismatches = 0
    for name, cues in sorted(timelines.items()):
        for pts in corpus.probes(cues):
            rows += 1
            got = engine.answer(cues, pts)
            want = reference.reference_answer(cues, pts)
            if got != want:
                mismatches += 1
                print("DIFFERENTIAL_MISMATCH %s pts=%s engine=%r reference=%r" % (name, pts, got, want))
    record("the comparison count is exactly %d" % EXPECTED_COMPARISONS, rows == EXPECTED_COMPARISONS,
           "rows=%d" % rows)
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
