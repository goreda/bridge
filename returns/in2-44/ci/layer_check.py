#!/usr/bin/env python3
# layer_check.py r4 (lane in2-36, fixes F1 F2 F3 F8 F9 from returns/1ns-5/REVIEW-r2.md; r3 was lane in2-14, fixes from returns/1ns-5/REVIEW.md points 1-5): gorav layer check. Python 3 standard library
# only, Linux. Rule (gorav PLAN.md v6 addendum): L0 core | L1 media | L2
# playback | L3 render | L4 output | L5 host; dependencies point DOWN only.
# Every file carries "// Uses: ..." and "// Layer: Lx" headers.
#
# Usage: layer_check.py ROOT [--package PATH] [--layer-map FILE] [--report-only]
#   ROOT     gorav tree root (scans Sources/*/ and Tests/*/ for *.swift)
#   --package  Package.swift path (default ROOT/Package.swift)
#   --layer-map FILE  architect target map (LAYER-MAP.md); table comes from it
#   --report-only  print the FAIL list but exit 0 (CI report step)
#   --read-plugin-binary  read .plugin and .binaryTarget elements (default off; r5 in2-44)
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
# r4 (in2-36), exit codes: 0 ran, no FAIL (or FAIL under --report-only); 1 FAIL; 2 the Package.swift parse
# gave nothing usable (zero parsed edges or skipped elements: WARN lines say why; also under --report-only);
# 3 the script crashed (one line on stderr). F4 (layer of BridgeDemux and StereoLookNativeContract) is NOT
# decided here: both stay unmapped (WARN).
#  F2: skipped elements and zero parsed edges are WARN and exit 2, so a silent parse never reads as green.
#  F3: the "targets:" array is the argument of "let package = Package(" at depth 1 (not the first line that
#      starts with "targets:"), so a reformatted products array cannot be taken for it.
#  F8: FAIL and WARN lines cite the real Package.swift line (the dependency item, or the target element).
#  F9: main() is wrapped; an uncaught exception prints one line to stderr and exits 3.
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

def _split_top_pos(t: str):
    """Like _split_top but returns (start, end) offsets of each non-empty item in t, whitespace trimmed."""
    spans, depth, cur, j = [], 0, 0, 0
    def add(a, b):
        seg = t[a:b]
        lead = len(seg) - len(seg.lstrip())
        txt = seg.strip()
        if txt:
            spans.append((a + lead, a + lead + len(txt)))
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
            add(cur, j)
            cur = j + 1
        j += 1
    add(cur, len(t))
    return spans

def _line_of(text: str, offset: int) -> int:
    return text.count("\n", 0, offset) + 1

KIND_RE = re.compile(r"^\.(executableTarget|testTarget|target|systemLibrary)\s*\(", re.S)
# r5 (in2-44): --read-plugin-binary makes .plugin and .binaryTarget readable elements (default OFF: they are skipped,
# WARN, exit 2, as in r4). When on they are read like any element: name, dependencies, edges checked if both ends are mapped.
# They are not exempt: an unmapped one gives the usual "unmapped library target" WARN (no exit change). How to treat them is for goreda.
KIND_RE_EXT = re.compile(r"^\.(executableTarget|testTarget|target|systemLibrary|plugin|binaryTarget)\s*\(", re.S)
READ_PLUGIN_BINARY = False

COMMENT_LEAD_RE = re.compile(r"^(?:\s*//[^\n]*\n)+")

def _targets_array(text: str):
    """Offsets (start, end) of the '[' and matching ']' of the targets argument of Package(...), or None.
    The argument is found among the depth-1 arguments of 'let package = Package(', so a products array
    laid out over several lines cannot be mistaken for it (F3)."""
    pm = re.search(r"\bPackage\s*\(", text)
    if not pm:
        return None
    p0 = pm.end() - 1
    p1 = _match(text, p0)
    for a, b in _split_top_pos(text[p0 + 1:p1]):
        arg = text[p0 + 1 + a:p0 + 1 + b]
        m = re.match(r"^(?:\s*//[^\n]*\n)*\s*targets\s*:\s*\[", arg)
        if m:
            start = p0 + 1 + a + m.end() - 1
            return start, _match(text, start)
    return None

def parse_package(pkg: Path):
    """-> (entries, skipped, found). entries: [(name, kind, [(dep, conditioned, line)], line)] in file order.
    skipped: [(line, why)] for every array element that was not read. found: False when no targets array."""
    text = pkg.read_text(encoding="utf-8", errors="replace")
    arr = _targets_array(text)
    if arr is None:
        return [], [], False
    start, end = arr
    entries, skipped = [], []
    inner = text[start + 1:end]
    for a, b in _split_top_pos(inner):
        el_abs = start + 1 + a
        el = text[el_abs:start + 1 + b]
        # leading // comment lines before an element belong to it, not to its kind
        cm = COMMENT_LEAD_RE.match(el)
        if cm:
            el_abs += cm.end()
            el = el[cm.end():]
        lead = len(el) - len(el.lstrip())
        el_abs += lead
        el = el.strip()
        line = _line_of(text, el_abs)
        km = (KIND_RE_EXT if READ_PLUGIN_BINARY else KIND_RE).match(el)
        if not km:
            skipped.append((line, "element not read (kind not one of target, executableTarget, testTarget, systemLibrary): " + " ".join(el[:40].split())))
            continue
        kind = km.group(1)
        body_start = km.end()
        body = el[body_start:el.rindex(")")]
        nm = NAME_RE.search(body)
        if not nm:
            skipped.append((line, f"{kind} element not read (no name)"))
            continue
        deps = []
        dm = re.search(r"dependencies:\s*\[", body)
        if dm:
            ds = dm.end() - 1
            de = _match(body, ds)
            dep_text = body[ds + 1:de]
            for da, db in _split_top_pos(dep_text):
                item = dep_text[da:db]
                dline = _line_of(text, el_abs + body_start + ds + 1 + da)
                if item.startswith('"'):
                    deps.append((item.strip('"'), False, dline))
                elif item.startswith(".target(") or item.startswith(".byName("):
                    n = NAME_RE.search(item)
                    if n:
                        deps.append((n.group(1), "condition:" in item.replace(" ", ""), dline))
        entries.append((nm.group(1), kind, deps, line))
    return entries, skipped, True

def main():
    global READ_PLUGIN_BINARY
    args = sys.argv[1:]
    READ_PLUGIN_BINARY = "--read-plugin-binary" in args
    args = [a for a in args if a != "--read-plugin-binary"] if False else args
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
    skipped = []

    # (2a) upward edges in Package.swift target dependencies.
    edge_list = []
    n_cond = 0
    parse_problem = False
    if pkg.is_file():
        entries, skipped, found = parse_package(pkg)
        if not found:
            warns.append(f"{pkg}:1: parse: no targets array found in Package(...); no edges were read")
        for sl, why in skipped:
            warns.append(f"{pkg}:{sl}: parse: {why}")
        for name, kind, deps, eline in entries:
            exempt = kind in EXEMPT_KINDS
            src_layer = None if exempt and map_table is not None else table.get(name)
            if map_table is not None and not exempt and name not in table and name not in IGNORED_TARGETS:
                unmapped.add((eline, f"unmapped library target {name} ({kind})"))
            for d, cond, dline in deps:
                dst_layer = table.get(d)
                n_cond += 1 if cond else 0
                tag = (" [cond]" if cond else "") + (" [exempt " + kind + "]" if exempt and map_table is not None else "")
                edge_list.append(f"{name}({src_layer or '?'}) -> {d}({dst_layer or '?'}){tag}")
                if src_layer and dst_layer and LAYERS.index(dst_layer) > LAYERS.index(src_layer):
                    fails.append(f"{pkg}:{dline}: upward Package.swift edge {name}({src_layer}) -> {d}({dst_layer})" + (" [conditioned]" if cond else ""))
        if not edge_list or skipped:
            parse_problem = True
            if not edge_list:
                warns.append(f"{pkg}:1: parse: zero Package.swift edges parsed; a result of FAIL=0 would not mean a clean tree")
    else:
        warns.append(f"{pkg}: not found; Package.swift edges not checked")
        if map_table is not None:
            parse_problem = True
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
    for ul, u in sorted(unmapped):
        warns.append(f"{pkg}:{ul}: {u}")
    for name, old, new, path in dupes:
        warns.append(f"{path}:1: type {name} declared in both {old} and {new}; first wins")
    for w in warns:
        print(f"WARN {w}")
    for f in fails:
        print(f"FAIL {f}")
    print(f"SUMMARY files={len(files)} targets={len(table)} packageEdges={len(edge_list)} conditionedEdges={n_cond} WARN={len(warns)} FAIL={len(fails)}")
    if parse_problem:
        print("PARSE-PROBLEM: the Package.swift read was empty or incomplete (see the parse: WARN lines), exit 2")
        return 2
    if report_only and fails:
        print(f"REPORT-ONLY: {len(fails)} FAIL listed above, exit 0")
        return 0
    return 1 if fails else 0

if __name__ == "__main__":
    try:
        rc = main()
    except SystemExit:
        raise
    except Exception as exc:                       # F9: a crash is exit 3, not the FAIL code 1
        print(f"layer_check: crashed: {type(exc).__name__}: {exc}", file=sys.stderr)
        sys.exit(3)
    sys.exit(rc)
