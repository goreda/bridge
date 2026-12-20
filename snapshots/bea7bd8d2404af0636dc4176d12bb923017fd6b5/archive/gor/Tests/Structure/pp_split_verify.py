"""Gate for the PPController split manifest: exit 0 PASS, 1 FAIL, 3 NOT_RUN with the reason.

It measures exactly three things and nothing else:
  1. the manifest is in this tree                     -> NOT_RUN when it is not
  2. the file it describes is in this tree            -> NOT_RUN when it is not
  3. rebuilding from the recorded ranges reproduces it -> FAIL when the sha256 differs, PASS when it matches
There is no parts branch: the parts are not committed (owner 2026-12-17 10:39), so a branch that reads
part files would never run in this tree and would report a measurement it never made.
"""
import hashlib, json, pathlib, sys

ROOT = pathlib.Path(__file__).resolve().parents[2]
MANIFEST = ROOT / "Tests/Structure/pp-split-manifest.json"
SOURCES = ROOT / "Sources/gor"

def rebuild(entry):
    """preamble + the recorded MARK-section ranges, byte for byte."""
    p = SOURCES / entry["path"]
    lines = p.read_text().split("\n")
    out = list(entry["preamble"])
    for part in entry["parts"]:
        body = lines[part["start"]:part["start"] + part["body_lines"]]
        if len(body) != part["body_lines"]:
            raise ValueError("%s: %d body lines recorded, %d present" % (part["file"], part["body_lines"], len(body)))
        out += body
    return "\n".join(out)

def consumer_check():
    """The manifest is a claim about the delivered file; verify it through the consumer path too.

    The verifier rebuilt from the ranges and passed while every harness that called pp_split.text()
    died on ('PPController.swift', 3546, 21) - the rebuild was right and the resolution was wrong
    (owner 2026-12-17 13:47). So the gate measures what the harnesses call: pp_split.check() derives
    every part's body and header lines from the bytes, and text() must equal the delivered file.
    """
    import importlib.util
    spec = importlib.util.spec_from_file_location("pp_split", ROOT / "Tests/Structure/pp_split.py")
    pp = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(pp)
    names = json.loads(MANIFEST.read_text()).get("files", {})
    problems = []
    for name in names:
        ok, probs = pp.check(ROOT, name)
        if not ok:
            problems += ["%s: %s" % (name, p) for p in probs]
            continue
        delivered = (ROOT / "Sources/gor" / names[name]["path"]).read_text()
        try:
            if pp.text(ROOT, name) != delivered:
                problems.append("%s: pp_split.text() is not the delivered file" % name)
        except Exception as exc:
            problems.append("%s: pp_split.text() raised %s: %s" % (name, type(exc).__name__, exc))
    return problems


def main():
    if not MANIFEST.is_file():
        print("NOT_RUN: no Tests/Structure/pp-split-manifest.json in this tree")
        return 3
    files = json.loads(MANIFEST.read_text()).get("files", {})
    if not files:
        print("NOT_RUN: the manifest lists no files")
        return 3
    ok, bad, missing = [], [], []
    for name, entry in files.items():
        target = SOURCES / entry["path"]
        if not target.is_file():
            missing.append("%s: %s is not in this tree" % (name, entry["path"]))
            continue
        for part in entry["parts"]:
            f = part["file"]
            if not f.endswith(".swift") or f.count(".swift") != 1 or f.startswith("/") or ".." in f:
                bad.append("%s: part name %r is not a single .swift unit name" % (name, f))
        if any(b.startswith(name + ": part name") for b in bad):
            continue
        try:
            text = rebuild(entry)
        except Exception as exc:
            bad.append("%s: rebuild failed (%s: %s)" % (name, type(exc).__name__, exc))
            continue
        got = hashlib.sha256(text.encode()).hexdigest()
        if got != entry["sha256"]:
            bad.append("%s: rebuilt sha256 %s != manifest %s" % (name, got[:16], entry["sha256"][:16]))
        else:
            ok.append("%s (%d lines, %d parts)" % (name, entry["lines"], len(entry["parts"])))
    # The consumer path: what every harness actually calls (owner 2026-12-17 13:47).
    consumer = consumer_check() if not missing else []
    bad += consumer
    for line in ok:
        print("PASS %s: rebuilt byte-exactly" % line)
    if not consumer and ok:
        print("PASS consumer: pp_split.text() equals the delivered file and every part's body/header lines match its bytes")
    for line in bad:
        print("FAIL %s" % line)
    for line in missing:
        print("NOT_RUN %s" % line)
    if bad:
        return 1
    if missing or not ok:
        return 3
    return 0
if __name__ == "__main__":
    sys.exit(main())
