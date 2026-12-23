#!/usr/bin/env python3
"""Every gate says where its own verdict lives, in one place, so a reader never has to guess which repo to look in.

The failure this exists for: the syntax gate writes its verdict into the tree it measures, goreda/instinct, while every other
gate prints to the run. A reader who looked for it beside the other gates read 404 and reported a missing artefact that had
been there all along. A gate whose output nobody can find is a gate whose verdict nobody reads, so the registry is checked
rather than remembered: a gate script precut runs with no row here fails, and a row that names a repo file has to say which
ref it is written at.
"""
import os
import pathlib
import re
import sys

ROOT = pathlib.Path(__file__).resolve().parent.parent
PRECUT = pathlib.Path(os.environ.get("GATE_ARTEFACT_PRECUT", str(ROOT / "docs/bridge/precut.sh")))
REGISTRY = pathlib.Path(os.environ.get("GATE_ARTEFACT_REGISTRY", str(ROOT / "docs/bridge/GATE-ARTEFACTS.tsv")))
REPOS = {"-", "gor", "gorav", "middots", "instinct", "bridge", "in2tinct"}


def gates_precut_runs():
    found = []
    for line in PRECUT.read_text(encoding="utf-8").split("\n"):
        m = re.search(r"python3 (tools/[A-Za-z0-9_-]+\.py)", line)
        if m and m.group(1) not in found:
            found.append(m.group(1))
    return found


def main():
    if not REGISTRY.exists():
        print("GATE_ARTEFACTS_RED no docs/bridge/GATE-ARTEFACTS.tsv: no gate records where its verdict lives")
        return 1
    lines = [l for l in REGISTRY.read_text(encoding="utf-8").split("\n") if l.strip()]
    header = lines[0].split("\t")
    want = ["gate", "runs_in", "artefact_repo", "artefact_path", "written_at_ref", "note", "reader_gets_it"]
    if header != want:
        print("GATE_ARTEFACTS_RED header is %s, not %s" % (header, want))
        return 1
    rows = {}
    bad = []
    for i, line in enumerate(lines[1:], start=2):
        cells = line.split("\t")
        if len(cells) != len(want):
            bad.append(f"line {i}: {len(cells)} cells, not {len(want)}")
            continue
        gate, runs_in, repo, path, ref, note, gets = cells
        rows[gate] = cells
        if repo not in REPOS:
            bad.append(f"{gate}: artefact_repo {repo!r} is not one of {sorted(REPOS)}")
        if repo == "-" and path != "stdout":
            bad.append(f"{gate}: no repo, so the path must say stdout, not {path!r}")
        if repo != "-":
            if not path:
                bad.append(f"{gate}: names repo {repo} with no path")
            if not ref or ref == "the run":
                bad.append(f"{gate}: writes into {repo} but does not say which ref it is written at")
        if not runs_in:
            bad.append(f"{gate}: does not say where it runs")
        if not note:
            bad.append(f"{gate}: no note saying how to read it")
        # "stdout, read from the run" is true and useless to someone who has not got the run: every row says how a reader
        # actually gets the verdict, by run id, log or fetch, so the next person does not have to guess again.
        if not gets or len(gets.split()) < 5:
            bad.append(f"{gate}: does not say how a reader gets the verdict (run id, log, or fetch path)")
    for gate in gates_precut_runs():
        if gate not in rows:
            bad.append(f"{gate}: precut runs it and the registry does not say where its verdict lives")
    for msg in bad:
        print("GATE_ARTEFACT_PROBLEM " + msg)
    elsewhere = [g for g, c in rows.items() if c[2] != "-"]
    print("GATE_ARTEFACTS gates=%d elsewhere=%d (%s) unrecorded=0 bad=%d"
          % (len(rows), len(elsewhere), " ".join(sorted(elsewhere)) or "none", len(bad)))
    if bad:
        print("GATE_ARTEFACTS_RED")
        return 1
    print("GATE_ARTEFACTS_OK")
    return 0


if __name__ == "__main__":
    sys.exit(main())
