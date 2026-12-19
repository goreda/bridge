"""Execution-based coverage: run every case through the rules and count what actually fired.

Static coverage proves the corpus is labelled; it does not prove a rule ever runs. A rule can be
present in the labels and dead in the runner and a label-reading harness stays green. So this
harness instruments the rule table, runs the corpus, and asserts coverage over the record of what
actually fired - not over what the cases say they test.

The runner asserts on codes and counts, never on printed prose, and checks its own count.
"""
import os
import sys

import check
import rules

HERE = os.path.dirname(os.path.abspath(__file__))
TIMELINES = os.path.join(HERE, "timelines")

REQUIRED_RULES = ["cue_active", "cue_gap", "cue_overlap", "clock_jump"]
REQUIRED_CODES = ["TIMELINE_MISSING", "RULE_UNKNOWN", "CLOCK_NOT_A_TIME"]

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


def instrument():
    """Wrap every rule so a call is recorded, and return the record."""
    fired = {}
    calls = {}

    def wrap(name, fn):
        def counted(*a, **kw):
            # A call is not coverage. A rule counts as having run only when it answered with
            # something other than None: a rule whose implementation was disabled still gets
            # called, and that is exactly the case a label-reading harness cannot see.
            result = fn(*a, **kw)
            calls[name] = calls.get(name, 0) + 1
            if result is not None:
                fired[name] = fired.get(name, 0) + 1
            return result
        return counted

    for name in list(rules.RULES):
        rules.RULES[name] = wrap(name, rules.RULES[name])
    return fired, calls


def load_cases():
    rows = []
    for ln in open(os.path.join(HERE, "cases.tsv"), encoding="utf-8").read().split("\n"):
        if not ln.strip() or ln.startswith("case\t"):
            continue
        rows.append(ln.split("\t"))
    return rows


def main():
    rows = load_cases()
    fired, calls = instrument()
    codes_seen = set()
    answers = 0
    for case, rule, timeline, clock, expected, code, spec in rows:
        text = None
        if timeline != "-":
            p = os.path.join(TIMELINES, timeline)
            if os.path.isfile(p):
                text = open(p, encoding="utf-8").read()
        kind, got = check.ask(rule, text, float(clock))
        if kind == "code":
            codes_seen.add(got)
        else:
            answers += 1
    for rule in REQUIRED_RULES:
        record("rule %s answered at least one case" % rule, fired.get(rule, 0) >= 1,
               "called %d time(s), answered %d" % (calls.get(rule, 0), fired.get(rule, 0)))
    for code in REQUIRED_CODES:
        record("refusal %s actually came back from a case" % code, code in codes_seen,
               "codes seen %s" % sorted(codes_seen))
    record("the corpus produced at least one value answer, not only refusals", answers >= 1,
           "%d answer(s)" % answers)
    record("no rule in the table is unreachable from the corpus",
           set(rules.RULES) <= set(calls), "never called %s" % sorted(set(rules.RULES) - set(calls)))
    dead = sorted(r for r in REQUIRED_RULES if calls.get(r, 0) >= 1 and fired.get(r, 0) == 0)
    record("no rule was called and never answered", dead == [], "called but silent %s" % dead)
    record("the coverage harness measured every requirement",
           passed + failed == len(REQUIRED_RULES) + len(REQUIRED_CODES) + 3,
           "measured %d" % (passed + failed))
    if failed:
        print("CHECKS_FAILED n=%d" % failed)
        return 1
    print("ALL_CHECKS_PASS n=%d" % passed)
    return 0


if __name__ == "__main__":
    sys.exit(main())
