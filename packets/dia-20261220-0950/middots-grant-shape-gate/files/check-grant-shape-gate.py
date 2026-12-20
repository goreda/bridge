#!/usr/bin/env python3
# middots-grant-shape-gate: a grant token is accepted only as wg1. plus 43 base64url characters, the registry digest is
# keyed over the part after the prefix, and a malformed grant is refused before the registry is read.
import re, sys
from pathlib import Path

SHAPE = r"/\^wg1\\\.\[A-Za-z0-9_-\]\{43\}\$/"

def body(text, start_pat):
    m = re.search(start_pat, text)
    if not m:
        return None
    i = text.find("{", m.end())
    if i < 0:
        return None
    depth = 0
    for j in range(i, len(text)):
        if text[j] == "{":
            depth += 1
        elif text[j] == "}":
            depth -= 1
            if depth == 0:
                return text[i:j + 1]
    return None

def main(tree):
    src = Path(tree) / "service/src/magic-link-routes.mjs"
    t = src.read_text(encoding="utf-8", errors="replace")
    checks = []
    def check(name, ok, detail=""):
        checks.append((name, ok))
        print("CHECK %s %s%s" % (name, "PASS" if ok else "FAIL", (" " + detail) if detail else ""))
    print("CHECK source_present %s path=service/src/magic-link-routes.mjs" % ("PASS" if src.is_file() else "FAIL"))
    if not src.is_file():
        return 1
    body_site = re.search(r"if\(typeof body\.grant!=='string'\|\|!(/\^wg1\\\.\[A-Za-z0-9_-\]\{43\}\$/)\.test\(body\.grant\)\)return reply\(\{error:'bad request'\},400\);", t)
    check("body_grant_shape_test", body_site is not None, "shape tested at the request boundary")
    rg = body(t, r"async function readGrant\(env,token\)")
    check("readgrant_shape_test", bool(rg) and re.search(r"if\(typeof token!=='string'\|\|!/\^wg1\\\.\[A-Za-z0-9_-\]\{43\}\$/\.test\(token\)\)return null;", rg) is not None,
          "shape tested inside readGrant")
    check("digest_over_suffix", bool(rg) and "keyedDigest(env.AUTH_INDEX_SECRET,'session-v1',token.slice(4))" in rg,
          "digest keyed over the part after the prefix")
    if rg:
        gate = rg.find("return null;")
        reg = rg.find("registry(env,'/grant'")
        check("refuse_before_registry", gate >= 0 and reg > gate, "shape test precedes the registry read")
    else:
        check("refuse_before_registry", False, "readGrant not found")
    callers = re.findall(r"await readGrant\(env,", t)
    check("every_entry_goes_through_readgrant", len(callers) == 4, "readGrant call sites=%d" % len(callers))
    passed = sum(1 for _, ok in checks if ok)
    print("CHECKS %s checks=%d pass=%d fail=%d" % ("middots-grant-shape-gate", len(checks), passed, len(checks) - passed))
    return 0 if passed == len(checks) else 1

if __name__ == "__main__":
    sys.exit(main(sys.argv[1]))
