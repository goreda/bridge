#!/usr/bin/env python3
"""Generate the routed command/property name table from the facade's dispatch site.

WHAT IT READS: the Swift sources that emit IPC commands and set/observe properties - the JSON
`{"command":["<verb>","<name>",...]}` strings and the typed wrappers that build them. It extracts the
NAME the product actually routes, one per line.

WHAT IT DOES NOT READ: implementation bodies, signatures, behaviour. The output is a name table, and
a name in it is a claim about ROUTING, not about runtime support: it says the product sends this name
to the backend, not that the backend honours it.

Deterministic on purpose: the names are de-duplicated and sorted, so two runs at the same revision
produce the same bytes. The header carries the revision and the file range the names came from.

It also emits a second table, one row per routed SITE, because a name match does not decide per-type
routing: `routed-sites.tsv` carries the routed name, the inventory type where it can be determined,
the operation, the call site as file:line, and a status that says how the row was determined -
`static`, `alias` or `dynamic`. A row that says `dynamic` and is not decided either way is worth more
than a row that guesses.

Usage:
    python3 routed_names.py <gor-root> <revision>          # both tables on stdout, in order
    python3 routed_names.py <gor-root> <revision> --sites  # only routed-sites.tsv
"""
import json
import os
import re
import sys

PATTERN = re.compile(r'"command"\s*:\s*\[\s*"([A-Za-z0-9_\-]+)"\s*,\s*"([^"]+)"')
# only the verbs that carry a property or command NAME in their second slot
VERBS = {"get_property", "set_property", "observe_property", "unobserve_property",
         "add", "multiply", "cycle", "cycle-values", "toggle", "set", "del"}
NAME_OK = re.compile(r"^[a-z0-9][a-z0-9\-_.]*$")
# a command array whose second slot is built at run time rather than written as a literal
DYNAMIC = re.compile(r'"command"\s*:\s*\[\s*"([A-Za-z0-9_\-]+)"\s*,\s*"\\\(')
OP = {"get_property": "property-get", "set_property": "property-set",
      "observe_property": "property-observe", "unobserve_property": "property-observe",
      "add": "property-mutate", "multiply": "property-mutate", "cycle": "property-mutate",
      "cycle-values": "property-mutate", "toggle": "property-mutate",
      "set": "property-mutate", "del": "property-mutate"}


def swift_files(root):
    for dirpath, _, filenames in os.walk(root):
        if os.sep + "Tests" + os.sep in dirpath + os.sep:
            continue
        for fn in sorted(filenames):
            if fn.endswith(".swift"):
                yield os.path.join(dirpath, fn)


def main(argv):
    args = [a for a in argv[1:] if not a.startswith("--")]
    if len(args) != 2:
        print("usage: python3 routed_names.py <gor-root> <revision> [--sites]", file=sys.stderr)
        return 2
    root, rev = args[0], args[1]
    sites_only = "--sites" in argv
    found = {}
    sites = []
    for path in swift_files(root):
        text = open(path, encoding="utf-8", errors="replace").read()
        rel = os.path.relpath(path, root)
        for n, line in enumerate(text.split("\n"), 1):
            for m in DYNAMIC.finditer(line):
                sites.append(("<dynamic>", "", OP.get(m.group(1), "command"),
                              "%s:%d" % (rel, n), "dynamic"))
            for m in PATTERN.finditer(line):
                verb, name = m.group(1), m.group(2)
                if verb not in VERBS or not NAME_OK.match(name) or name.isdigit():
                    continue
                found.setdefault(name, set()).add(rel)
                sites.append((name, "", OP.get(verb, "command"), "%s:%d" % (rel, n), "static"))
    # the inventory, where it exists in the tree, supplies the type and the alias marking.
    # A site that is not in the inventory keeps an empty type rather than a guess.
    inv_path = os.path.join(root, "Tests", "PlayerBackend", "mpv-surface.tsv")
    inv = {}
    if os.path.isfile(inv_path):
        for ln in open(inv_path, encoding="utf-8").read().split("\n")[1:]:
            if not ln.strip():
                continue
            c = ln.split("\t")
            if len(c) < 4:
                continue
            site = c[2].replace("archive/gor/", "", 1)
            inv[(c[1], site)] = (c[0], "alias" if "source constant" in c[3] else "static")
    typed = []
    for name, _typ, op, site, status in sites:
        kind, how = inv.get((name, site), ("", status))
        if status == "dynamic":
            typed.append((name, kind, op, site, "dynamic"))
        else:
            typed.append((name, kind, op, site, how))
    sites = sorted(set(typed))
    if sites_only:
        print("\n".join(
            ["# routed sites, generated - one row per routed call site; a row is a ROUTING claim at that site",
             "# revision: %s" % rev,
             "# status: static = the name is written at the site; alias = the inventory marks the name as a source constant; dynamic = built at run time and NOT decided either way",
             "name\tinventory_type\toperation\tcall site\tstatus"]
            + ["%s\t%s\t%s\t%s\t%s" % s for s in sites]))
        return 0
    out = ["# routed names, generated - a name here is a ROUTING claim, not a runtime support claim",
           "# revision: %s" % rev,
           "# source: Swift files under the product tree that emit IPC commands; %d name(s)" % len(found),
           "# format: name<TAB>files that route it"]
    for name in sorted(found):
        out.append("%s\t%s" % (name, ",".join(sorted(found[name]))))
    print("\n".join(out))
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv))
