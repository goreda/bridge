#!/usr/bin/env python3
# layer_check.py r3 (lane in2-14, fixes from returns/1ns-5/REVIEW.md points 1-5): gorav layer check. Python 3 standard library
# only, Linux. Rule (gorav PLAN.md v6 addendum): L0 core | L1 media | L2
# playback | L3 render | L4 output | L5 host; dependencies point DOWN only.
# Every file carries "// Uses: ..." and "// Layer: Lx" headers.
#
# Usage: layer_check.py ROOT [--package PATH] [--layer-map FILE] [--report-only]
#   ROOT     gorav tree root (scans Sources/*/ and Tests/*/ for *.swift)
#   --package  Package.swift path (default ROOT/Package.swift)
#   --layer-map FILE  architect target map (LAYER-MAP.md); table comes from it
#   --report-only  print the FAIL list but exit 0 (CI report step)
# Exit 1 on any upward edge (Package.swift target dependencies or a file
# whose "// Uses:" names a type declared in a higher layer). Files with no
# "// Layer:" header are WARN, not FAIL. Prints a count per layer and the
# offending edges as file:line.
#
# r3 parser (Package.swift): a balanced-bracket scan of the top-level
# "targets: [ ... ]" array, skipping string literals and // comments. Each
# element ".executableTarget(...)", ".testTarget(...)", ".target(...)",
# ".systemLibrary(...)" gives (kind, name, dependencies). Dependencies are
# every item of the "dependencies: [...]" array: a plain "Name", a
# ".target(name: "Name", condition: ...)" (condition kept, edge counted on
# every platform), or ".byName(name: "Name")". ".product(...)" items are
# external packages and are not edges. Nested brackets such as
# ".when(platforms: [.macOS])" no longer truncate the list (r2 stopped at
# the first "]", which dropped every dependency after a conditioned one).
#
# r3 rules (1ns-5 review):
#  1. ALIASES maps Package target names that differ from the map's names
#     (GorAVAudioClockSwift -> L2).
#  2. executableTarget and testTarget are exempt from the upward rule (their
#     own layer is not applied as an edge source) and never WARN as
#     unmapped; only unmapped LIBRARY targets (.target/.systemLibrary) WARN.
#     A dependency on an unmapped target is covered by that target's own WARN.
#  3. Edges to a mapped target from a mapped library target count whether or
#     not they carry a platform condition; conditioned edges are marked [cond].
#  4. IGNORED_TARGETS (GorAVLab) is dropped from the table until it exists in
#     Package.swift; an INFO line says so.
#  5. --report-only prints every FAIL and exits 0.
import re
import sys
from pathlib import Path

LAYERS = ["L0", "L1", "L2", "L3", "L4", "L5"]
ALIASES = {"GorAVAudioClockSwift": "L2"}      # r3.1: Package name differs from the map's GorAVAudioClock
IGNORED_TARGETS = {"GorAVLab"}                # r3.4: in the map prose, not in Package.swift yet
EXEMPT_KINDS = {"executableTarget", "testTarget"}  # r3.2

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
NAME_RE = re.compile(r'name:\s*"([^"]+)"')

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

def _skip_atom(t: str, i: int) -> int:
    """Index after a string literal or comment starting at i, else i."""
    if t[i] == '"':
        j = i + 1
        while j < len(t) and t[j] != '"':
            j += 2 if t[j] == "\\" else 1
        return j + 1
    if t.startswith("//", i):
        j = t.find("\n", i)
        return len(t) if j < 0 else j
    return i

def _match(t: str, i: int) -> int:
    """t[i] is '(' or '['; return the index of its matching closer."""
    pairs = {"(": ")", "[": "]"}
    stack = [pairs[t[i]]]
    j = i + 1
    while j < len(t) and stack:
        k = _skip_atom(t, j)
        if k != j:
            j = k
            continue
        c = t[j]
        if c in pairs:
            stack.append(pairs[c])
        elif c == stack[-1]:
            stack.pop()
        j += 1
    return j - 1

def _split_top(t: str):
    """Split on commas at depth 0 (strings and comments skipped)."""
    out, depth, cur, j = [], 0, 0, 0
    while j < len(t):
        k = _skip_atom(t, j)
        if k != j:
            j = k
            continue
        c = t[j]
        if c in "([":
            depth += 1
        elif c in ")]":
            depth -= 1
        elif c == "," and depth == 0:
            out.append(t[cur:j])
            cur = j + 1
        j += 1
    out.append(t[cur:])
    return [x.strip() for x in out if x.strip()]

KIND_RE = re.compile(r"^\.(executableTarget|testTarget|target|systemLibrary)\s*\(", re.S)

def parse_package(pkg: Path):
    """-> [(name, kind, [(dep, conditioned)])] in file order."""
    text = pkg.read_text(encoding="utf-8", errors="replace")
    m = re.search(r"^\s*targets:\s*\[", text, re.M)
    if not m:
        return []
    start = m.end() - 1
    end = _match(text, start)
    entries = []
    for el in _split_top(text[start + 1:end]):
        # leading // comment lines before an element belong to it, not to its kind
        el = re.sub(r"^(?:\s*//[^\n]*\n)+", "", el).strip()
        km = KIND_RE.match(el)
        if not km:
            continue
        kind = km.group(1)
        body = el[km.end():el.rindex(")")]
        nm = NAME_RE.search(body)
        if not nm:
            continue
        deps = []
        dm = re.search(r"dependencies:\s*\[", body)
        if dm:
            ds = dm.end() - 1
            de = _match(body, ds)
            for item in _split_top(body[ds + 1:de]):
                if item.startswith('"'):
                    deps.append((item.strip('"'), False))
                elif item.startswith(".target(") or item.startswith(".byName("):
                    n = NAME_RE.search(item)
                    if n:
                        deps.append((n.group(1), "condition:" in item.replace(" ", "")))
        entries.append((nm.group(1), kind, deps))
    return entries

def main():
    args = sys.argv[1:]
    if not args:
        print(__doc__)
        return 2
    root = Path(args[0]).resolve()
    pkg = Path(args[args.index("--package") + 1]).resolve() if "--package" in args else root / "Package.swift"
    map_table = None
    report_only = "--report-only" in args
    if "--layer-map" in args:
        map_table = load_layer_map(Path(args[args.index("--layer-map") + 1]).resolve())
        for ig in sorted(IGNORED_TARGETS & set(map_table)):
            del map_table[ig]
        for al, lay in ALIASES.items():
            map_table.setdefault(al, lay)
        print(f"INFO ignored until present in Package.swift: {', '.join(sorted(IGNORED_TARGETS))}; aliases: "
              + ", ".join(f"{k}->{v}" for k, v in sorted(ALIASES.items())))
        print(f"INFO report-only: {report_only}")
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
    n_cond = 0
    if pkg.is_file():
        for name, kind, deps in parse_package(pkg):
            exempt = kind in EXEMPT_KINDS
            src_layer = None if exempt and map_table is not None else table.get(name)
            if map_table is not None and not exempt and name not in table and name not in IGNORED_TARGETS:
                unmapped.add(f"unmapped library target {name} ({kind})")
            for d, cond in deps:
                dst_layer = table.get(d)
                n_cond += 1 if cond else 0
                tag = (" [cond]" if cond else "") + (" [exempt " + kind + "]" if exempt and map_table is not None else "")
                edge_list.append(f"{name}({src_layer or '?'}) -> {d}({dst_layer or '?'}){tag}")
                if src_layer and dst_layer and LAYERS.index(dst_layer) > LAYERS.index(src_layer):
                    fails.append(f"{pkg}:1: upward Package.swift edge {name}({src_layer}) -> {d}({dst_layer})" + (" [conditioned]" if cond else ""))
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
    print(f"SUMMARY files={len(files)} targets={len(table)} packageEdges={len(edge_list)} conditionedEdges={n_cond} WARN={len(warns)} FAIL={len(fails)}")
    if report_only and fails:
        print(f"REPORT-ONLY: {len(fails)} FAIL listed above, exit 0")
        return 0
    return 1 if fails else 0

if __name__ == "__main__":
    sys.exit(main())
