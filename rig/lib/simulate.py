#!/usr/bin/env python3
"""simulate.py — run scenario files against the behaviour corpus.

A scenario is one surface plus the range we expect it to land in. Three states:

  PASS  a record exists and every selected record sits inside the range
  RED   a record exists and it falls outside the range (our belief is wrong)
  GAP   no record at all: no coverage (never counted as green, never guessed)

  python3 tools/simulate.py                      # all scenarios, latest record per surface
  python3 tools/simulate.py --all                # every record, not only the latest
  python3 tools/simulate.py scenarios/export.json
  python3 tools/simulate.py --coverage           # coverage table only

Exit: 0 all pass, 1 any RED, 2 any GAP (no red), 3 both.

Boundary: the simulator speaks from recorded observations; it is not Apple's behaviour.
"""

from __future__ import annotations

import argparse
import glob
import json
import os
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(HERE)
BOUNDARY = "the simulator speaks from recorded observations; it is not Apple's behaviour."


def load_corpus(corpus_dir):
    path = os.path.join(corpus_dir, "records.jsonl")
    rows = []
    if not os.path.exists(path):
        return rows
    with open(path) as fh:
        for line in fh:
            line = line.strip()
            if not line:
                continue
            try:
                rows.append(json.loads(line))
            except json.JSONDecodeError:
                continue
    return rows


def by_surface(rows):
    out = {}
    for rec in rows:
        out.setdefault(rec["surface"], []).append(rec)
    for recs in out.values():
        recs.sort(key=lambda r: (r.get("ts") or "", r.get("source") or ""))
    return out


def check(rec, expect):
    """Returns (ok, observed_text)."""
    value = rec.get("observed", {}).get("value")
    unit = rec.get("observed", {}).get("unit")
    if "equals" in expect:
        want = expect["equals"]
        ok = str(value).lower() == str(want).lower()
        return ok, f"{value} {unit}"
    if "one_of" in expect:
        ok = str(value).lower() in [str(x).lower() for x in expect["one_of"]]
        return ok, f"{value} {unit}"
    if "contains" in expect:
        ok = str(expect["contains"]).lower() in str(value).lower()
        return ok, f"{value} {unit}"
    if isinstance(value, (int, float)):
        lo = expect.get("min")
        hi = expect.get("max")
        ok = (lo is None or value >= lo) and (hi is None or value <= hi)
        return ok, f"{value:g} {unit}"
    return None, f"{value} {unit}"


def run_scenarios(scenarios, index, use_all):
    results = []
    for sc in scenarios:
        surface = sc["surface"]
        recs = index.get(surface, [])
        if not recs:
            results.append({"id": sc.get("id", surface), "surface": surface,
                            "state": "GAP", "detail": "no coverage", "scenario": sc,
                            "expect": sc.get("expect", {})})
            continue
        if use_all:
            selected = recs
        elif sc.get("per_session"):
            latest = {}
            for rec in recs:
                latest[rec.get("session")] = rec
            selected = list(latest.values())
        else:
            selected = [recs[-1]]
        states = []
        for rec in selected:
            ok, text = check(rec, sc.get("expect", {}))
            states.append((ok, text, rec))
        bad = [s for s in states if s[0] is False]
        state = "RED" if bad else ("PASS" if all(s[0] for s in states) else "GAP")
        rec = bad[0][2] if bad else selected[-1]
        detail = bad[0][1] if bad else states[-1][1]
        results.append({
            "id": sc.get("id", surface), "surface": surface, "state": state,
            "detail": detail, "session": rec.get("session"), "build": rec.get("build"),
            "source": rec.get("source"), "scenario": sc,
            "expect": sc.get("expect", {}),
        })
    return results


def coverage(index, scenario_surfaces):
    surfaces = set(index) | set(scenario_surfaces)
    rows = []
    for surface in sorted(surfaces):
        recs = index.get(surface, [])
        rows.append({
            "surface": surface,
            "records": len(recs),
            "last": recs[-1].get("ts") if recs else None,
            "builds": sorted({r.get("build") for r in recs if r.get("build")}),
            "sessions": len({r.get("session") for r in recs if r.get("session")}),
        })
    return rows


def main(argv=None):
    ap = argparse.ArgumentParser(description="Run behaviour scenarios against the recorded corpus.")
    ap.add_argument("scenarios", nargs="*", help="scenario json files (default: scenarios/*.json)")
    ap.add_argument("--corpus-dir", default=os.path.join(ROOT, "corpus"))
    ap.add_argument("--all", action="store_true", help="check every record, not only the latest")
    ap.add_argument("--coverage", action="store_true", help="print the coverage table only")
    ap.add_argument("--json", action="store_true")
    args = ap.parse_args(argv)

    rows = load_corpus(args.corpus_dir)
    index = by_surface(rows)

    files = args.scenarios or sorted(glob.glob(os.path.join(ROOT, "scenarios", "*.json")))
    scenarios = []
    for path in files:
        with open(path) as fh:
            data = json.load(fh)
        if isinstance(data, dict):
            data = data.get("scenarios", [])
        scenarios.extend(data)

    results = [] if args.coverage else run_scenarios(scenarios, index, args.all)
    cov = coverage(index, [s["surface"] for s in scenarios])

    if args.json:
        print(json.dumps({"results": results, "coverage": cov, "boundary": BOUNDARY}, indent=2))
    else:
        if results:
            width = max(len(r["id"]) for r in results)
            for r in results:
                mark = {"PASS": "PASS", "RED": "RED ", "GAP": "GAP "}[r["state"]]
                want = r.get("expect", {})
                if "min" in want or "max" in want:
                    rng = f"in [{want.get('min', '-')}, {want.get('max', '-')}]"
                elif "contains" in want:
                    rng = f"has {want['contains']}"
                else:
                    rng = f"== {want.get('equals') or want.get('one_of')}"
                print(f"{mark} {r['id']:<{width}}  {r['detail']:<22} {rng:<20} "
                      f"{r.get('session') or '-'} {r.get('source') or ''}")
        print()
        print(f"{'surface':<34} {'records':>7}  {'last':<25} builds")
        for row in cov:
            builds = ",".join(row["builds"]) or "-"
            print(f"{row['surface']:<34} {row['records']:>7}  {row['last'] or '-':<25} {builds}")
        print()
        print(f"boundary: {BOUNDARY}")
        if results:
            red = sum(1 for r in results if r["state"] == "RED")
            gap = sum(1 for r in results if r["state"] == "GAP")
            print(f"scenarios {len(results)}  pass {len(results) - red - gap}  red {red}  no coverage {gap}")

    red = any(r["state"] == "RED" for r in results)
    gap = any(r["state"] == "GAP" for r in results)
    return 3 if (red and gap) else 1 if red else 2 if gap else 0


if __name__ == "__main__":
    sys.exit(main())
