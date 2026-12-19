"""Every case must land on its expected answer, every name token must be known, and every name must be
a claim its probe meets. Codes only, never printed prose."""
import os
import sys

import rules

HERE = os.path.dirname(os.path.abspath(__file__))
TIMELINES = os.path.join(HERE, "timelines")

passed = 0
failed = 0
answered = 0
named = 0


def record(name, ok, detail=""):
    global passed, failed
    if ok:
        passed += 1
        print("PASS %s" % name)
    else:
        failed += 1
        print("FAIL %s %s" % (name, detail))


def main():
    global answered, named
    rows = [ln.split("\t") for ln in open(os.path.join(HERE, "cases.tsv"), encoding="utf-8").read().split("\n")
            if ln.strip() and not ln.startswith("case\t")]
    for case, rule, timeline, arg, expected, spec in rows:
        text = open(os.path.join(TIMELINES, timeline), encoding="utf-8").read()
        is_point = rule in rules.POINT_RULES
        got = rules.RULES[rule](text, float(arg)) if is_point else rules.RULES[rule](text, arg)
        record("case %s answers %s" % (case, expected), str(got) == expected, "got %r" % (got,))
        answered += 1
        unknown = rules.unknown_tokens(case)
        record("case %s uses only known name tokens" % case, not unknown, "NAME_MISMATCH_unknown %s" % unknown)
        claimed = [t for t in case.split("-") if t in rules.REGIONS]
        record("case %s name carries a region" % case, bool(claimed), "no region token in the name")
        named += 1 if claimed else 0
        for token in claimed:
            record("case %s probe sits in %s" % (case, token),
                   rules.region_ok(token, text, arg, is_point), "NAME_MISMATCH_%s" % token)
    record("every case names a rule the harness implements",
           {r[1] for r in rows} <= set(rules.RULES), str({r[1] for r in rows} - set(rules.RULES)))
    record("every case names a timeline the packet carries",
           {r[2] for r in rows} <= set(os.listdir(TIMELINES)), str({r[2] for r in rows} - set(os.listdir(TIMELINES))))
    record("the vocabulary is one list and it does not overlap itself",
           not (set(rules.REGIONS) & set(rules.NAME_WORDS)), str(set(rules.REGIONS) & set(rules.NAME_WORDS)))
    record("an unrecognised token is refused rather than ignored",
           rules.unknown_tokens("active-crossed3-5.0") == ["crossed3"]
           and rules.unknown_tokens("active-covered-crossed-5.0") == [],
           "UNKNOWN_TOKEN_NOT_REFUSED")
    record("every case was answered and every name carried a region",
           answered == len(rows) and named == len(rows),
           "answered %d named %d of %d" % (answered, named, len(rows)))
    if failed:
        print("CHECKS_FAILED n=%d" % failed)
        return 1
    print("ALL_CHECKS_PASS n=%d" % passed)
    return 0


if __name__ == "__main__":
    sys.exit(main())
