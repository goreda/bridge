"""Validate a manifest against the rules. Returns reason codes, never prose.

A caller asserts on codes, so the packet never predicts a diagnostic sentence: the code is the
contract, the sentence is presentation. An empty list means the manifest is accepted.
"""
import hashlib
import os
import sys

import rules

CODES = {
    "MANIFEST_COLUMNS",
    "ROW_COUNT",
    "DUPLICATE_ROW_ID",
    "ROW_NO_SPEC",
    "UNKNOWN_RULE",
    "FIXTURE_MISSING",
    "FIXTURE_SHA_MISMATCH",
    "INPUT_NOT_IN_FIXTURE",
    "VALUE_EXPECTED_BUT_REFUSED",
    "REFUSAL_EXPECTED_BUT_VALUE",
    "ROW_VALUE_MISMATCH",
}

COLUMNS = ["id", "rule", "fixture", "input", "expected", "spec"]


def load(path):
    body = []
    declared = None
    for ln in open(path, encoding="utf-8").read().split("\n"):
        if ln.startswith("# rows:"):
            declared = int(ln.split(":", 1)[1].strip())
            continue
        if ln.strip():
            body.append(ln)
    if not body:
        return None, "MANIFEST_COLUMNS"
    header = body[0].split("\t")
    if [c for c in COLUMNS if c not in header]:
        return None, "MANIFEST_COLUMNS"
    rows = []
    for ln in body[1:]:
        cells = ln.split("\t")
        rows.append({c: (cells[i] if i < len(cells) else "") for i, c in enumerate(header)})
    return (rows, declared), None


def check(manifest_path, fixtures_dir):
    loaded, code = load(manifest_path)
    if code:
        return [code]
    rows, declared = loaded
    codes = []
    if declared is not None and declared != len(rows):
        codes.append("ROW_COUNT")
    ids = [r["id"] for r in rows]
    if len(set(ids)) != len(ids):
        codes.append("DUPLICATE_ROW_ID")
    declared_sha = {}
    sha_path = os.path.join(fixtures_dir, "..", "fixtures.sha256")
    if os.path.isfile(sha_path):
        for ln in open(sha_path, encoding="utf-8").read().split("\n"):
            if ln.strip():
                name, sha = ln.split()
                declared_sha[name] = sha
    for r in rows:
        if not r["spec"].strip():
            codes.append("ROW_NO_SPEC")
            continue
        fn = rules.RULES.get(r["rule"])
        if fn is None:
            codes.append("UNKNOWN_RULE")
            continue
        fp = os.path.join(fixtures_dir, r["fixture"])
        if not os.path.isfile(fp):
            codes.append("FIXTURE_MISSING")
            continue
        raw = open(fp, encoding="utf-8").read()
        if r["fixture"] in declared_sha:
            if hashlib.sha256(raw.encode("utf-8")).hexdigest() != declared_sha[r["fixture"]]:
                codes.append("FIXTURE_SHA_MISMATCH")
                continue
        got = fn(raw, r["input"])
        if got is KeyError:
            codes.append("INPUT_NOT_IN_FIXTURE")
            continue
        want = r["expected"]
        if want == "refuse":
            if got is not None:
                codes.append("REFUSAL_EXPECTED_BUT_VALUE")
            continue
        if got is None:
            codes.append("VALUE_EXPECTED_BUT_REFUSED")
            continue
        want = want.replace("\\n", "\n")
        try:
            want_v = float(want)
        except ValueError:
            if str(got) != want:
                codes.append("ROW_VALUE_MISMATCH")
            continue
        if abs(float(got) - want_v) > 1e-9:
            codes.append("ROW_VALUE_MISMATCH")
    return sorted(set(codes))


def main(argv):
    if len(argv) != 3:
        print("usage: python3 check.py <manifest.tsv> <fixtures-dir>")
        return 2
    codes = check(argv[1], argv[2])
    for c in codes:
        print("MANIFEST_REFUSED " + c)
    print("MANIFEST_OK" if not codes else "MANIFEST_REFUSED %d reason(s)" % len(codes))
    return 0 if not codes else 1


if __name__ == "__main__":
    sys.exit(main(sys.argv))
