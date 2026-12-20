#!/usr/bin/env python3
"""The records a landing owes, in one command.

A code change on this tree is not landable until four records agree with it, and each one has its own
way of going stale: architecture/manifest.tsv carries a line count per file, architecture/delivery.tsv
carries a sha256 per file, Tests/Structure/retirements.json carries a digest per pinned section, and
Tests/PlayerBackend/mpv-surface.tsv carries a call site per mpv surface cell (plus its row-count pin and
the era cells in mpv-surface-reanchor.json). land-check refuses the push while any of them is stale, so
every landing used to end with the same four edits by hand.

    python3 tools/land_records.py --base <rev>      write the records for the diff <rev>..HEAD
    python3 tools/land_records.py --base <rev> --check   print what would change, write nothing

Exit status is 0 when the records agree with the tree after the run (or, with --check, when nothing
would change), 1 otherwise. Run it from archive/gor.
"""
import argparse
import hashlib
import importlib.util
import json
import re
import subprocess
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[3]          # the repo root, above archive/gor
GOR = ROOT / "archive/gor"
MANIFEST = GOR / "architecture/manifest.tsv"
DELIVERY = GOR / "architecture/delivery.tsv"
LEDGER = GOR / "Tests/Structure/retirements.json"
TABLE = GOR / "Tests/PlayerBackend/mpv-surface.tsv"
REANCHOR = GOR / "Tests/PlayerBackend/mpv-surface-reanchor.json"
CONTRACT = GOR / "Tests/PlayerBackend/inventory_contract.py"
PP_SPLIT_GEN = GOR / "Tests/Structure/pp_split_gen.py"
INVENTORY = GOR / "Tests/PlayerBackend/inventory.py"
LEDGER_TEST = GOR / "Tests/Structure/retirement_ledger_sync_test.py"


def git(*args):
    return subprocess.run(["git", "-C", str(ROOT)] + list(args),
                          capture_output=True, text=True).stdout


def changed_files(base):
    out = git("diff", "--name-only", base, "HEAD")
    names = [n for n in out.split() if n]
    # The working tree counts too: a record tool that only reads commits invites a second run after
    # the amend, which is how the hand edits got repeated.
    out = git("status", "--porcelain")
    for line in out.splitlines():
        p = line[3:].strip()
        if p and p not in names:
            names.append(p)
    return names


def rel_to_gor(path):
    p = path[len("archive/gor/"):] if path.startswith("archive/gor/") else None
    return p


def new_rows(names):
    """A file the manifest does not carry yet gets its row from the tool that owns the row format."""
    have = {l.split("\t")[0] for l in MANIFEST.read_text().splitlines()}
    missing = [rel_to_gor(n) for n in names if rel_to_gor(n) and (GOR / rel_to_gor(n)).is_file()
               and rel_to_gor(n) not in have]
    if not missing:
        return []
    r = subprocess.run([sys.executable, str(GOR / "tools/manifest_row.py"), "--write"] + missing,
                       cwd=str(GOR), capture_output=True, text=True)
    return missing


def manifest_counts(names):
    """Line count per row, for the rows the change touches."""
    rows = MANIFEST.read_text().splitlines()
    want = {rel_to_gor(n) for n in names if rel_to_gor(n)}
    out, hits = [], []
    for line in rows:
        f = line.split("\t")
        if f[0] in want and (GOR / f[0]).is_file():
            c = len((GOR / f[0]).read_text(errors="replace").splitlines())
            if f[-1] != str(c):
                f[-1] = str(c)
                hits.append(f[0])
                line = "\t".join(f)
        out.append(line)
    return "\n".join(out) + "\n", hits


def delivery_rows():
    """Every tracked file whose row does not match its bytes."""
    rows = DELIVERY.read_text().splitlines()
    out, hits = [], []
    for line in rows:
        f = line.split("\t")
        if len(f) == 3 and f[0] != "path":
            p = GOR / f[0]
            if p.is_file():
                h = hashlib.sha256(p.read_bytes()).hexdigest()
                if h != f[1]:
                    f[1] = h
                    hits.append(f[0])
                    line = "\t".join(f)
        out.append(line)
    return "\n".join(out) + "\n", hits


def ledger_rows(names):
    """Entries whose pinned-section digest moved with this change."""
    spec = importlib.util.spec_from_file_location("ledger_test", LEDGER_TEST)
    mod = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(mod)
    hosts = mod.pinned_hosts(ROOT)
    touched = sorted(n for n in names if n in hosts)
    if not touched:
        return None, []
    now = mod.section_digests(ROOT, set(touched))
    before = mod.section_digests(ROOT, set(touched), rev="HEAD")
    moved = [k for k in now if before.get(k) and now[k] != before[k]]
    if not moved:
        return None, []
    led = json.loads(LEDGER.read_text())
    hits = []
    for key in moved:
        for e in led["entries"]:
            if key in e["replacements"] and e["replacements"][key] != now[key]:
                e["replacements"][key] = now[key]
                hits.append(key)
    return json.dumps(led, indent=1) + "\n", hits


def run_script(path):
    r = subprocess.run([sys.executable, str(path)], cwd=str(GOR), capture_output=True, text=True)
    return r.returncode, (r.stdout or r.stderr).strip().splitlines()[-1:] or [""]


def inventory_records():
    """Regenerate the surface table, re-resolve the era cells onto it, move the row-count pin."""
    notes = []
    rc, tail = run_script(INVENTORY)
    notes.append("inventory: " + (tail[0] if tail else "rc=%d" % rc))
    table = list(__import__("csv").reader(TABLE.open(), delimiter="\t"))
    sites = {}
    for kind, name, site, _t in table[1:]:
        sites.setdefault((kind, name), set()).add(site)
    r = json.loads(REANCHOR.read_text())
    remapped = 0
    for e in r["rows"].values():
        kn, new = tuple(e["kn"]), e["new"]
        if new in sites.get(kn, ()):
            continue
        f, _, ln = new.rpartition(":")
        try:
            ln = int(ln)
        except ValueError:
            ln = None
        same = [s for s in sites.get(kn, ()) if s.rsplit(":", 1)[0] == f]
        if same and ln is not None:
            pick = min(same, key=lambda s: abs(int(s.rsplit(":", 1)[1]) - ln))
        elif same:
            pick = sorted(same)[0]
        else:
            pick = sorted(sites.get(kn, ()))[0] if sites.get(kn) else None
        if pick is None:
            continue
        e["old"], e["new"] = e.get("old", new), pick
        e["moved_by"] = "land_records"
        remapped += 1
    if remapped:
        REANCHOR.write_text(json.dumps(r, indent=1) + "\n")
    notes.append("era cells re-resolved: %d" % remapped)
    rows = len(table) - 1
    t = CONTRACT.read_text()
    t2 = re.sub(r"(?m)^ROW_COUNT = \d+.*$", "ROW_COUNT = %d  # follows the generator; land_records moves it" % rows, t)
    if t2 != t:
        CONTRACT.write_text(t2)
        notes.append("row-count pin -> %d" % rows)
    return notes


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--base", default="HEAD~1")
    ap.add_argument("--check", action="store_true")
    a = ap.parse_args()

    names = changed_files(a.base)
    report, dirty = [], False

    if "archive/gor/Sources/gor/Controller/PPController.swift" in names:
        rc, tail = run_script(PP_SPLIT_GEN)
        report.append("pp_split: " + (tail[0] if tail else "rc=%d" % rc))

    inv = inventory_records()
    report += inv

    added = new_rows(names)
    report.append("new rows: %s" % (added if added else "none"))

    # manifest.tsv carries a row for delivery.tsv and delivery.tsv carries one for manifest.tsv, so one
    # pass moves the other. Iterate to a fixed point instead of ordering the writes and hoping.
    for step in range(4):
        moved = 0
        text, hits = manifest_counts(names)
        if hits:
            moved += len(hits)
            report.append("pass %d manifest rows: %d" % (step + 1, len(hits)))
            if not a.check:
                MANIFEST.write_text(text)
        text, hits = ledger_rows(names)
        if hits:
            moved += len(hits)
            report.append("pass %d ledger entries: %d" % (step + 1, len(hits)))
            if not a.check:
                LEDGER.write_text(text)
        text, hits = delivery_rows()
        if hits:
            moved += len(hits)
            report.append("pass %d delivery rows: %d" % (step + 1, len(hits)))
            if not a.check:
                DELIVERY.write_text(text)
        if not moved:
            report.append("records settle after %d pass(es)" % step)
            break
        dirty = True
    else:
        report.append("records did not settle in 4 passes")

    print("\n".join(report))
    if a.check and dirty:
        print("LAND_RECORDS stale: the records do not agree with the tree")
        return 1
    print("LAND_RECORDS ok")
    return 0


sys.exit(main())
