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

Usage: python3 routed_names.py <gor-root> <revision> > routed-names.tsv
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


def swift_files(root):
    for dirpath, _, filenames in os.walk(root):
        if os.sep + "Tests" + os.sep in dirpath + os.sep:
            continue
        for fn in sorted(filenames):
            if fn.endswith(".swift"):
                yield os.path.join(dirpath, fn)


def main(argv):
    if len(argv) != 3:
        print("usage: python3 routed_names.py <gor-root> <revision>", file=sys.stderr)
        return 2
    root, rev = argv[1], argv[2]
    found = {}
    lo, hi = None, None
    for path in swift_files(root):
        text = open(path, encoding="utf-8", errors="replace").read()
        for n, line in enumerate(text.split("\n"), 1):
            for m in PATTERN.finditer(line):
                verb, name = m.group(1), m.group(2)
                if verb not in VERBS or not NAME_OK.match(name) or name.isdigit():
                    continue
                rel = os.path.relpath(path, root)
                found.setdefault(name, set()).add(rel)
                lo = n if lo is None else min(lo, n)
                hi = n if hi is None else max(hi, n)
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
