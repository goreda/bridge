#!/usr/bin/env python3
"""Measure a capture of implement-scale-refusal-names-which-bound against the shape the owner decided: the public
Double? keeps its behaviour over an internal typed result, the four refusals are ordered, and a non-finite target from
two finite inputs has its own reason."""
import math
import re
import sys

NAMES = [
    'the-four-refusals-name-their-reason',
    'the-computed-target-has-its-own-reason',
    'the-public-surface-is-unchanged',
    'reset-and-the-constants-are-unchanged',
    'the-test-is-red-then-green',
    'the-capture-counts-and-names-its-own-checks',
]
ORDER = 'nonfinite-input,target-nonfinite,below-min,above-max'


def measure(path):
    lines = open(path, encoding="utf-8").read().splitlines()
    ev = [l for l in lines if l.startswith("EVIDENCE ")]
    claim = [l for l in lines if l.startswith("CLAIM ")]
    case = [l for l in lines if l.startswith("CASE ")]
    checks = [l for l in lines if l.startswith("CHECK ")]
    body = claim[0] if len(claim) == 1 else ""

    def has(field, value, text=None):
        text = body if text is None else text
        return re.search(rf"(?<!\S){re.escape(field)}={re.escape(value)}(?!\S)", text) is not None

    out = {}
    out[NAMES[0]] = (has("site", "SubtitleTypography.swift:20") and has("additions", "boundnamed")
                     and has("reason-order", ORDER),
                     "claim names the site, the addition and the four reasons in order")
    case_ok, why = False, "no single CASE line"
    if len(case) == 1:
        c = case[0]
        try:
            cur = float(re.search(r"(?<!\S)current=(\S+)", c).group(1))
            dlt = float(re.search(r"(?<!\S)delta=(\S+)", c).group(1))
            inputs_finite = math.isfinite(cur) and math.isfinite(dlt)
        except Exception:
            inputs_finite = False
        named = has("name", "computed-target-nonfinite", c)
        target_inf = has("target", "inf", c) or has("target", "-inf", c)
        reason = (re.search(r"(?<!\S)reason=(\d+)", c) or [None, None])[1]
        case_ok = named and inputs_finite and target_inf and reason == "2"
        why = f"named={named} inputs_finite={inputs_finite} target_inf={target_inf} reason={reason}"
    out[NAMES[1]] = (case_ok, why)
    out[NAMES[2]] = (has("public-surface", "unchanged") and has("typed-path", "internal"),
                     "claim says the public surface is unchanged and the typed result is internal")
    out[NAMES[3]] = (has("reset", "finite-only") and has("constants", "1.0/0.1/10.0"),
                     "claim says reset answers only for finite inputs and the constants are unchanged")
    out[NAMES[4]] = (has("red-on-base", "yes") and has("green-with-patch", "yes"),
                     "claim says the test is red on the base and green with the patch")
    declared = None
    if len(ev) == 1:
        m = re.fullmatch(r"EVIDENCE n=(\d+)", ev[0].strip())
        declared = int(m.group(1)) if m else None
    names = [m.group(1) for l in checks for m in [re.search(r"\bname=(\S+)", l)] if m]
    fields_once = all(len(re.findall(rf"\b{f}=", l)) == 1 for l in checks for f in ("name", "result"))
    out[NAMES[5]] = (declared == len(checks) and len(names) == len(set(names)) and fields_once,
                     f"declared={declared} checks={len(checks)} names={len(set(names))} fields_once={fields_once}")
    fails = 0
    for n in NAMES:
        ok, why = out[n]
        print(f"CHECK {n} " + ("PASS" if ok else f"FAIL {why}"))
        fails += 0 if ok else 1
    return 1 if fails else 0


if __name__ == "__main__":
    sys.exit(measure(sys.argv[1]))
