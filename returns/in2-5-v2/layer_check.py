#!/usr/bin/env python3
# layer_check.py (lane in2-5): gorav layer check. Python 3 standard library
# only, Linux. Rule (gorav PLAN.md v6 addendum): L0 core | L1 media | L2
# playback | L3 render | L4 output | L5 host; dependencies point DOWN only.
# Every file carries "// Uses: ..." and "// Layer: Lx" headers.
#
# Usage: layer_check.py ROOT [--package PATH]
#   ROOT     gorav tree root (scans Sources/*/ and Tests/*/ for *.swift)
#   --package  Package.swift path (default ROOT/Package.swift)
# Exit 1 on any upward edge (Package.swift target dependencies or a file
# whose "// Uses:" names a type declared in a higher layer). Files with no
# "// Layer:" header are WARN, not FAIL. Prints a count per layer and the
# offending edges as file:line.
#
# Parser assumptions (stated): "// Layer:" and "// Uses:" are line comments;
# "// Uses:" lists comma-separated type names on one line. Target
# dependencies are read from Package.swift ".target"/".executableTarget"/
# ".testTarget" entries: the target name is the first name: "..." after the
# entry keyword and its dependencies are the first dependencies: [...]
# bracket group inside the same entry (string literals and .target(name:)
# forms both read). Conditional .target(name:, condition:) entries are read
# as dependencies on every platform (the Linux CI failure is an upward edge
# regardless of platform conditions).
import re
import sys
from pathlib import Path

LAYERS = ["L0", "L1", "L2", "L3", "L4", "L5"]

# LAYER-MAP mode (in2-5 continuation, gorav 48ebddc): the gorav tree carries
# NO "// Layer:" headers (0 of 445 files; "// Uses:" lines are free-text
# prose). The target->layer table comes from the architect's map
# (LAYER-MAP.md, PLAN.md v6 lines 15-16 verbatim): one line per layer,
# "Lx TargetA, TargetB, ...". Targets the map does not list are WARN
# "unmapped". The file-level // Uses: check is WARN-only (prose headers);
# Package.swift target dependencies are the FAIL source.
def load_layer_map(path: Path):
    # Architect's map format (PLAN.md v6 lines 15-16 verbatim): the
    # "Target map ...:" line holds pipe-separated "Lx Name, Name, ..."
    # segments; a segment's target list ends at the first "." (prose after
    # it is commentary, e.g. the Lab*.swift note naming GorAVPlaybackCore,
    # which must NOT remap it). An entry may be prose naming the target in
    # parentheses ("the embedded session target (GorAVEmbeddedShell ...)").
    # A token counts as a target name when it starts uppercase or carries an
    # uppercase/digit after the first char (excludes prose words).
    table = {}
    for line in path.read_text(encoding="utf-8").splitlines():
        if "Target map" not in line:
            continue
        body = line.split(":", 1)[1]
        for seg in body.split("|"):
            m = re.match(r"^\s*(L[0-5])\s+(.*)$", seg)
            if not m:
                continue
            layer, rest = m.group(1), m.group(2).split(".", 1)[0]
            for tok in re.split(r"[,\s]+", rest):
                n = tok.strip().strip("().")
                if re.fullmatch(r"[A-Za-z][A-Za-z0-9_-]*", n) and (
                        n[0].isupper() or any(c.isupper() or c.isdigit() for c in n[1:])):
                    table[n] = layer
    return table

LAYER_RE = re.compile(r"^//\s*Layer:\s*(L[0-5])\s*$", re.M)
USES_RE = re.compile(r"^//\s*Uses:\s*(.+)$", re.M)
TYPE_RE = re.compile(r"\b(?:struct|class|enum|actor|protocol)\s+([A-Za-z_]\w*)")
ENTRY_RE = re.compile(r"\.(?:executableTarget|testTarget|target)\s*\((.*?)\)\s*,", re.S)
NAME_RE = re.compile(r'name:\s*"([^"]+)"')
DEPS_RE = re.compile(r"dependencies:\s*\[(.*?)\]", re.S)
DEP_STR_RE = re.compile(r'"([^"]+)"')

def scan_sources(root: Path):
    files = []          # (path, layer or None, uses list, line of layer header)
    type_layer = {}     # type name -> layer (first declaration wins; dupes reported)
    dupes = []
    for base in (root / "Sources", root / "Tests"):
        if not base.is_dir():
            continue
        for p in sorted(base.rglob("*.swift")):
            text = p.read_text(encoding="utf-8", errors="replace")
            m = LAYER_RE.search(text)
            layer = m.group(1) if m else None
            uses = []
            um = USES_RE.search(text)
            if um:
                uses = [u.strip() for u in um.group(1).split(",") if u.strip()]
            files.append((p, layer, uses))
            for tm in TYPE_RE.finditer(text):
                name = tm.group(1)
                if layer is not None:
                    if name in type_layer and type_layer[name] != layer:
                        dupes.append((name, type_layer[name], layer, str(p)))
                    else:
                        type_layer.setdefault(name, layer)
    return files, type_layer, dupes

def target_of(root: Path, p: Path) -> str:
    rel = p.relative_to(root)
    return rel.parts[1] if len(rel.parts) > 1 else rel.parts[0]

def parse_package(pkg: Path):
    entries = []  # (name, [deps])
    text = pkg.read_text(encoding="utf-8", errors="replace")
    for em in ENTRY_RE.finditer(text):
        body = em.group(1)
        nm = NAME_RE.search(body)
        if not nm:
            continue
        deps = []
        dm = DEPS_RE.search(body)
        if dm:
            deps = DEP_STR_RE.findall(dm.group(1))
        entries.append((nm.group(1), deps))
    return entries

def main():
    args = sys.argv[1:]
    if not args:
        print(__doc__)
        return 2
    root = Path(args[0]).resolve()
    pkg = Path(args[args.index("--package") + 1]).resolve() if "--package" in args else root / "Package.swift"
    map_table = None
    if "--layer-map" in args:
        map_table = load_layer_map(Path(args[args.index("--layer-map") + 1]).resolve())
        print(f"LAYER-MAP MODE: {len(map_table)} mapped targets from {args[args.index('--layer-map') + 1]}")
        print("  // Uses: file-level check downgraded to WARN (prose headers); Package.swift edges are the FAIL source")

    files, type_layer, dupes = scan_sources(root)

    # (1) target -> layer, derived from the declared file headers; conflicts
    # reported, most common layer wins.
    target_layers = {}
    for p, layer, _ in files:
        if layer is None:
            continue
        t = target_of(root, p)
        target_layers.setdefault(t, {})[layer] = target_layers.get(t, {}).get(layer, 0) + 1
    table = {}
    for t, counts in sorted(target_layers.items()):
        layer = max(counts, key=lambda k: counts[k])
        table[t] = layer
        if len(counts) > 1:
            print(f"WARN target {t}: mixed layer headers {dict(sorted(counts.items()))}; using {layer}")
    if map_table is not None:
        table = dict(map_table)
        print("TARGET-LAYER TABLE (from the architect's layer map):")
    else:
        print("TARGET-LAYER TABLE (derived from // Layer: headers):")
    for t, layer in sorted(table.items()):
        print(f"  {t}: {layer}")

    fails = []
    warns = []
    unmapped = set()

    # (2a) upward edges in Package.swift target dependencies.
    edge_list = []
    if pkg.is_file():
        for name, deps in parse_package(pkg):
            src_layer = table.get(name)
            for d in deps:
                dst_layer = table.get(d)
                edge_list.append(f"{name}({src_layer or '?'}) -> {d}({dst_layer or '?'})")
                if map_table is not None:
                    if src_layer is None:
                        unmapped.add(f"unmapped target {name}")
                    if dst_layer is None:
                        unmapped.add(f"unmapped dependency target {d} (of {name})")
                if src_layer and dst_layer and LAYERS.index(dst_layer) > LAYERS.index(src_layer):
                    fails.append(f"{pkg}:1: upward Package.swift edge {name}({src_layer}) -> {d}({dst_layer})")
    else:
        warns.append(f"{pkg}: not found; Package.swift edges not checked")
    print("PACKAGE TARGET EDGES:")
    for e in edge_list:
        print(f"  {e}")

    # (2b) files whose // Uses: names a type from a higher layer.
    for p, layer, uses in files:
        if layer is None:
            if map_table is None:
                warns.append(f"{p}:1: no // Layer: header")
            continue
        for u in uses:
            dst = type_layer.get(u)
            if dst and LAYERS.index(dst) > LAYERS.index(layer):
                msg = f"{p}:1: // Uses: {u} declared in higher layer {dst} (file is {layer})"
                if map_table is not None:
                    warns.append(msg + " [prose header: WARN-only in layer-map mode]")
                else:
                    fails.append(msg)

    # (3/4) counts per layer + report.
    counts = {l: 0 for l in LAYERS}
    for _, layer, _ in files:
        if layer:
            counts[layer] += 1
    if map_table is not None:
        # Per-layer file counts follow the target map (headers carry none).
        counts = {l: 0 for l in LAYERS}
        unmapped_files = 0
        for p, _, _ in files:
            tl = table.get(target_of(root, p))
            if tl:
                counts[tl] += 1
            else:
                unmapped_files += 1
        print(f"INFO files with no // Layer: header: {len(files)} (expected in layer-map mode; the tree carries none)")
        print(f"INFO files in unmapped targets: {unmapped_files}")
    print("FILES PER LAYER:")
    for l in LAYERS:
        print(f"  {l}: {counts[l]}")
    for u in sorted(unmapped):
        warns.append(f"{pkg}:1: {u}")
    for name, old, new, path in dupes:
        warns.append(f"{path}:1: type {name} declared in both {old} and {new}; first wins")
    for w in warns:
        print(f"WARN {w}")
    for f in fails:
        print(f"FAIL {f}")
    print(f"SUMMARY files={len(files)} targets={len(table)} packageEdges={len(edge_list)} WARN={len(warns)} FAIL={len(fails)}")
    return 1 if fails else 0

if __name__ == "__main__":
    sys.exit(main())
