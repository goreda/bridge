"""Regenerate pp-split-manifest.json from the files that are actually in this tree.

Re-runnable by design (owner 2026-12-17 10:38): the manifest is produced, never hand-edited, so it
cannot go stale without the generator changing too. Until a file is split, its parts are the MARK
sections of the file itself, recorded as line ranges; the verifier rebuilds the text from the ranges
and compares the sha256, so the manifest is only green when it describes the file on disk.
"""
import hashlib, json, pathlib, sys

ROOT = pathlib.Path(__file__).resolve().parents[2]
SOURCES = ROOT / "Sources/gor"
MANIFEST = ROOT / "Tests/Structure/pp-split-manifest.json"
TARGETS = ["Controller/PPController.swift"]

import re
_MARK = re.compile(r'^\s*// MARK: - (\S.*)$')

def sections(lines):
    """[(name, first_body_line_index)] for every `// MARK: - <name>`, indentation kept."""
    out = []
    for i, line in enumerate(lines):
        m = _MARK.match(line)
        if m and m.group(1).strip():
            out.append((m.group(1).strip(), i))
    return out

def entry_for(path):
    lines = path.read_text().split("\n")
    secs = sections(lines)
    if not secs:
        raise SystemExit("no MARK sections in " + str(path))
    preamble = lines[:secs[0][1]]
    parts = []
    for n, (name, start) in enumerate(secs):
        end = secs[n + 1][1] if n + 1 < len(secs) else len(lines)
        # A MARK header can already carry the extension (`// MARK: - PPController.swift`); appending
        # it again produced the unit name "PPController.swift.swift", which section_source then
        # refused with KeyError and the subtitle-sample-paused case died (owner 2026-12-17 12:02).
        unit = name if name.endswith(".swift") else name + ".swift"
        body = lines[start:end]
        # header_lines is recorded from the part's own content, never assumed: pp_split compares the
        # manifest against what the bytes say (owner 2026-12-17 13:47). A ranges part starts at its
        # MARK line, so the leading-import run is 0 today and the number stays honest if that changes.
        header = 0
        for line in body:
            if line.startswith("import "):
                header += 1
            else:
                break
        parts.append({"file": unit, "start": start, "body_lines": end - start, "header_lines": header})
    rebuilt = "\n".join(preamble + [l for p in parts for l in lines[p["start"]:p["start"] + p["body_lines"]]])
    raw = path.read_bytes()
    if rebuilt.encode() != raw:
        raise SystemExit("the section ranges do not rebuild " + path.name + " byte-exactly")
    return {"sha256": hashlib.sha256(raw).hexdigest(),
            "bytes": len(raw), "lines": len(raw.split(b"\n")) - 1,   # wc -l: the newline count the tree uses
            "mode": "ranges", "path": str(path.relative_to(SOURCES)),
            "preamble": preamble, "parts": parts}

def main():
    files = {}
    for rel in TARGETS:
        p = SOURCES / rel
        if not p.is_file():
            print("NOT_RUN %s is not in this tree" % rel)
            return 3
        files[p.name] = entry_for(p)
    MANIFEST.write_text(json.dumps({"version": 2, "files": files}, indent=1) + "\n")
    for name, e in files.items():
        print("WROTE %s: %d lines, %d parts, sha256 %s" % (name, e["lines"], len(e["parts"]), e["sha256"][:16]))
    return 0

if __name__ == "__main__":
    sys.exit(main())
