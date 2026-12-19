#!/usr/bin/env python3
"""Does the exit code table cover every exit site, and does every row stand for a site?

The table (docs/EXIT-CODES.md) is a row per file, symbol, code and meaning, with no line numbers, because a
line number goes stale the next time a patch moves a line. So the comparison here is on symbols, never on line
numbers: a row claims a site when the file matches and the row's symbol is the site's own symbol.

Two tables are read, because the file has two: the direct exit sites, and the codes that arrive through a
variable rather than a literal.

  - a direct row claims a site when the row's file matches and the row's symbol (the last dotted component,
    with the type checked when the row writes one) equals the symbol the site sits in;
  - a variable row claims a site when the row's file matches and the row's entry-point name appears on the
    site's own source line, which is how `if let code = PrepareWorker.cli(...) { exit(code) }` is claimed by the
    `PrepareWorker.cli` row;
  - a site's symbol comes from the pinned bytes, or from held/SYMBOLS.tsv when the file is not disclosed whole
    (five files carry a private runtime id and are held as windows around their exit sites).

The tool does not decide whether a code's meaning is right, and it does not read the code's value out of a
helper's return statements. It answers two questions: is there a site with no row, and is there a row with no
site. Plus one count the table itself makes checkable: of the six variable sites, how many have their codes
enumerated in the table and how many say olculmedi.

Standard library only: hashlib, re, sys.
"""
import hashlib
import os
import re
import sys

APP = "archive/gor/Sources/gor/"
BACKTICK = re.compile(r"`([^`]+)`")
DECL = re.compile(r"^\s*(?:@\w+\s+)*(?:(?:public|private|internal|fileprivate|open|static|final|class|"
                  r"override|mutating|nonisolated|convenience|required)\s+)*"
                  r"(?:func|var|let)\s+([A-Za-z_]\w*)")
TYPE = re.compile(r"^\s*(?:@\w+\s+)*(?:(?:public|private|internal|fileprivate|open|final)\s+)*"
                  r"(?:struct|class|enum|extension|protocol|actor)\s+([A-Za-z_]\w*)")
UNMEASURED = ("olculmedi", "whatever")
DIGITS = re.compile(r"\b(\d+)\b")


def read_lines(path):
    with open(path, encoding="utf-8", errors="replace") as fh:
        return fh.read().split("\n")


def sections(lines):
    """Split the table into its two tables, keyed by heading."""
    out, current = {}, None
    for line in lines:
        if line.startswith("## "):
            current = line[3:].strip().lower()
            out[current] = []
            continue
        if current is not None:
            out[current].append(line)
    return out


def rows(section):
    """The table rows of a section: a line starting with a pipe whose first cell is a backticked value.

    The header and separator lines are skipped by their first cell: a header says "file" or "entry point", a
    separator is made of dashes.
    """
    out = []
    for line in section:
        if not line.startswith("|"):
            continue
        cells = [c.strip() for c in line.strip().strip("|").split("|")]
        if len(cells) < 3:
            continue
        if not BACKTICK.search(cells[0]):
            continue
        head = cells[0].strip("` ").lower()
        if head in ("file", "entry point") or head.startswith("entry point"):
            continue
        if set(cells[0]) <= set("-| "):
            continue
        out.append(cells)
    return out


def bare(cell):
    """A cell's text with backticks removed."""
    return cell.replace("`", "").strip()


def parse_table(path):
    text = "\n".join(read_lines(path))
    sha = hashlib.sha256(text.encode("utf-8")).hexdigest()
    sec = sections(text.split("\n"))
    direct, variable = [], []
    for name, body in sec.items():
        if name.startswith("direct exit sites"):
            for cells in rows(body):
                # file | symbol | code | meaning. A symbol cell can read "top-level, `--bootcheck`": the
                # symbol is the part before the comma, and the rest is the entry point it serves.
                symbol_cell = bare(cells[1])
                symbol = symbol_cell.split(",")[0].strip()
                direct.append({"file": bare(cells[0]), "symbol": symbol,
                               "entry": symbol_cell, "codes": cells[2]})
        elif name.startswith("codes that arrive through a variable"):
            for cells in rows(body):
                # entry point | the symbol that returns the code | codes it can return. The first cell may
                # carry a file and a symbol in one cell (`Export/UI.swift` `runIfRequested`).
                first = BACKTICK.findall(cells[0])
                second = BACKTICK.findall(cells[1])
                if len(first) >= 2:
                    file_name, entry = first[0], first[1]
                else:
                    entry = first[0] if first else bare(cells[0])
                    file_name = entry if "/" in entry else "App/main.swift"
                variable.append({"file": file_name, "entry": entry,
                                 "site_symbol": entry if len(first) >= 2 else "",
                                 "symbol": second[0] if second else bare(cells[1]),
                                 "codes": cells[2]})
    return direct, variable, sha


def parse_sites(path):
    out = []
    for i, line in enumerate(read_lines(path)):
        if i == 0 or not line.strip():
            continue
        f = line.split("\t")
        out.append({"path": f[0], "line": int(f[1]), "kind": f[2], "expression": f[3],
                    "codes": f[4] if len(f) > 4 else ""})
    return out


def parse_held(path):
    out = {}
    for i, line in enumerate(read_lines(path)):
        if i == 0 or not line.strip():
            continue
        f = line.split("\t")
        out[(f[0], int(f[1]))] = {"symbol": f[2], "type": f[3]}
    return out


def symbol_at(tree, path, lineno):
    full = os.path.join(tree, path)
    if not os.path.exists(full):
        return None
    lines = read_lines(full)
    stack = []
    depth = 0
    found = []
    for i, line in enumerate(lines, start=1):
        m = DECL.match(line) or TYPE.match(line)
        if m:
            stack.append([m.re is TYPE, m.group(1), i, depth])
        depth += line.count("{") - line.count("}")
        while stack and depth <= stack[-1][3]:
            is_type, name, start, d = stack.pop()
            found.append((is_type, name, start, i))
    inside = [f for f in found if f[2] <= lineno <= f[3]]
    inside.sort(key=lambda f: (f[2], -f[3]))
    types = [f for f in inside if f[0]]
    decls = [f for f in inside if not f[0]]
    type_name = types[-1][1] if types else ""
    decl_name = decls[-1][1] if decls else ""
    return {"symbol": decl_name or "top-level", "type": type_name}


def line_text(tree, path, lineno):
    full = os.path.join(tree, path)
    if not os.path.exists(full):
        return ""
    lines = read_lines(full)
    return lines[lineno - 1] if 0 < lineno <= len(lines) else ""


def short(path):
    return path[len(APP):] if path.startswith(APP) else path


def check_tree(tree, files_tsv, sites, held_path):
    """Do the site files in this tree carry the bytes the pin recorded?

    A symbol resolved against the wrong revision is a symbol for a different file. The table's rows name
    symbols, so the bytes behind those symbols are checked before anything is claimed.
    """
    want = {}
    for i, line in enumerate(read_lines(files_tsv)):
        if i == 0 or not line.strip():
            continue
        f = line.split("\t")
        want[f[0]] = (f[1], int(f[2]))
    held = parse_held(held_path)
    held_paths = {p for (p, _line) in held}
    seen, held_seen, bad = 0, 0, []
    for path in sorted({s["path"] for s in sites}):
        if path in held_paths:
            # A held file is not in the package at all: its symbol comes from held/SYMBOLS.tsv, which the
            # package cut from the same bytes, so there is nothing here to compare.
            held_seen += 1
            continue
        full = os.path.join(tree, path)
        if not os.path.exists(full):
            bad.append("%s missing" % short(path))
            continue
        with open(full, "rb") as fh:
            data = fh.read()
        got = hashlib.sha256(data).hexdigest()
        if path not in want:
            bad.append("%s not in FILES.tsv" % short(path))
            continue
        if got != want[path][0] or len(data) != want[path][1]:
            bad.append("%s sha/size %s/%d != %s/%d" % (short(path), got[:12], len(data),
                                                       want[path][0][:12], want[path][1]))
        seen += 1
    print("TREE files=%d held=%d mismatched=%d %s" % (seen, held_seen, len(bad), "; ".join(bad) or "none"))
    return 0 if not bad else 1


def main(argv):
    tree = None
    check = False
    table_path = os.path.join(os.path.dirname(os.path.abspath(__file__)), "EXIT-CODES.md")
    sites_path = os.path.join(os.path.dirname(os.path.abspath(__file__)), "SITES.tsv")
    held_path = os.path.join(os.path.dirname(os.path.abspath(__file__)), "held", "SYMBOLS.tsv")
    i = 1
    while i < len(argv):
        a = argv[i]
        if a == "--tree":
            tree = argv[i + 1]
            i += 2
            continue
        if a == "--check-tree":
            check = True
            i += 1
            continue
        if a == "--table":
            table_path = argv[i + 1]
            i += 2
            continue
        print("usage: table_audit.py --tree <dir containing archive/> [--table PATH]")
        return 2
    direct, variable, sha = parse_table(table_path)
    sites = parse_sites(sites_path)
    if check:
        return check_tree(tree, os.path.join(os.path.dirname(os.path.abspath(__file__)), "FILES.tsv"),
                          sites, held_path)
    held = parse_held(held_path)

    for s in sites:
        if (s["path"], s["line"]) in held:
            s["symbol"] = held[(s["path"], s["line"])]["symbol"]
            s["type"] = held[(s["path"], s["line"])]["type"]
            s["from"] = "held"
        elif tree:
            got = symbol_at(tree, s["path"], s["line"])
            s["symbol"] = got["symbol"] if got else None
            s["type"] = got["type"] if got else ""
            s["from"] = "bytes"
        else:
            s["symbol"], s["type"], s["from"] = None, "", "no_tree"
        s["text"] = line_text(tree, s["path"], s["line"]) if tree else ""

    def site_name(s):
        return "%s:%s" % (short(s["path"]), s["symbol"] or "?")

    # Direct rows claim sites by file and symbol.
    claimed = {}
    for ri, r in enumerate(direct):
        for s in sites:
            if short(s["path"]) != r["file"] or s["symbol"] is None:
                continue
            row_sym = r["symbol"].split(".")[-1]
            row_type = r["symbol"].split(".")[0] if "." in r["symbol"] else ""
            # A row whose symbol cell names an entry point after the comma ("top-level, --bootcheck") claims
            # only the site whose own line carries that entry point. Without this a single "top-level" row
            # would claim all six top-level sites in App/main.swift, five of which it does not describe.
            entry = r["entry"].split(",", 1)[1].strip() if "," in r["entry"] else ""
            if entry and entry not in (s["text"] or ""):
                continue
            if row_sym == s["symbol"] and (not row_type or row_type == s["type"]):
                claimed.setdefault(id(s), []).append("direct:%d:%s" % (ri, r["symbol"]))
    # A variable row is matched to a site by its file and either the site symbol it names in its first cell,
    # or the entry point's head appearing on the site's own line, which is how
    # `if let code = PrepareWorker.cli(...) { exit(code) }` is matched.
    for ri, r in enumerate(variable):
        for s in sites:
            if short(s["path"]) != r["file"]:
                continue
            head = r["entry"].split(".")[0].strip()
            text = s["text"] or s["expression"]
            if r["site_symbol"] and r["site_symbol"] == s["symbol"]:
                claimed.setdefault(id(s), []).append("variable:%d:%s" % (ri, r["entry"]))
            elif head and head in text:
                claimed.setdefault(id(s), []).append("variable:%d:%s" % (ri, r["entry"]))

    unclaimed = [s for s in sites if id(s) not in claimed]
    used = set()
    for s in sites:
        for tag in claimed.get(id(s), []):
            used.add(tag)
    extra = []
    for ri, r in enumerate(direct):
        if "direct:%d:%s" % (ri, r["symbol"]) not in used:
            extra.append("%s %s" % (r["file"], r["symbol"]))
    for ri, r in enumerate(variable):
        if "variable:%d:%s" % (ri, r["entry"]) not in used:
            extra.append("%s %s" % (r["file"], r["entry"]))

    unresolved = [s for s in sites if s["symbol"] is None]
    var_sites = [s for s in sites if s["kind"] == "variable"]
    enumerated = 0
    unmeasured = 0
    for s in var_sites:
        tags = claimed.get(id(s), [])
        row = None
        for ri, r in enumerate(variable):
            if "variable:%d:%s" % (ri, r["entry"]) in tags:
                row = r
                break
        if row is None:
            continue
        if any(w in row["codes"].lower() for w in UNMEASURED):
            unmeasured += 1
        else:
            enumerated += 1

    # The codes a row lists against the codes its site can yield, for the sites that yield a fixed set.
    code_mismatch = []
    for s in sites:
        if s["kind"] not in ("literal", "ternary") or not s["codes"]:
            continue
        tags = claimed.get(id(s), [])
        for ri, r in enumerate(direct):
            if "direct:%d:%s" % (ri, r["symbol"]) in tags:
                want = sorted({int(x) for x in DIGITS.findall(r["codes"])})
                have = sorted({int(x) for x in re.findall(r"\d+", s["codes"])})
                if want and want != have:
                    code_mismatch.append("%s:%d table=%s site=%s"
                                         % (short(s["path"]), s["line"], want, have))
                break
    for s in sites:
        print("SITE %s:%d kind=%s symbol=%s type=%s from=%s claims=%s"
              % (short(s["path"]), s["line"], s["kind"], s["symbol"], s["type"] or "-", s["from"],
                 ",".join(claimed.get(id(s), [])) or "NONE"))
    print("TABLE rows=%d direct=%d variable=%d" % (len(direct) + len(variable), len(direct), len(variable)))
    print("SITES total=%d resolved=%d unresolved=%d" % (len(sites), len(sites) - len(unresolved),
                                                        len(unresolved)))
    print("CLAIM claimed=%d unclaimed=%d extra=%d" % (len(sites) - len(unclaimed), len(unclaimed), len(extra)))
    print("VARIABLE sites=%d enumerated=%d unmeasured=%d" % (len(var_sites), enumerated, unmeasured))
    print("CODES mismatched=%d %s" % (len(code_mismatch), "; ".join(code_mismatch) or "none"))
    print("MISSING %s" % ("; ".join(site_name(s) for s in unclaimed) or "none"))
    print("EXTRA %s" % ("; ".join(extra) or "none"))
    verdict = "PASS" if (not unclaimed and not extra and not unresolved and not code_mismatch) else "FAIL"
    print("EXIT_TABLE verdict=%s rows=%d sites=%d claimed=%d unclaimed=%d extra=%d variable_sites=%d "
          "enumerated=%d unmeasured=%d code_mismatches=%d sha256=%s"
          % (verdict, len(direct) + len(variable), len(sites), len(sites) - len(unclaimed), len(unclaimed),
             len(extra), len(var_sites), enumerated, unmeasured, len(code_mismatch), sha))
    return 0 if verdict == "PASS" else 1


if __name__ == "__main__":
    sys.exit(main(sys.argv))
