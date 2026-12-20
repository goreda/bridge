#!/usr/bin/env python3
# middots-wipe-marker-binding: the unknown-wipe marker binds to the account by a hash of the token, a foreign marker is
# notice-only, and a successful wipe clears only a marker that is absent, dismissed, or bound to that account.
import re, sys
from pathlib import Path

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
    src = Path(tree) / "wipe-recovery.js"
    t = src.read_text(encoding="utf-8", errors="replace")
    checks = []
    def check(name, ok, detail=""):
        checks.append((name, ok))
        print("CHECK %s %s%s" % (name, "PASS" if ok else "FAIL", (" " + detail) if detail else ""))
    print("CHECK source_present %s path=wipe-recovery.js" % ("PASS" if src.is_file() else "FAIL"))
    if not src.is_file():
        return 1
    ah = body(t, r"async function accountHash\(\)")
    check("account_hash_sha256", bool(ah) and "SHA-256" in ah and "enc.encode(t)" in ah
          and re.search(r"const t = token\(\);", ah) is not None,
          "hash=sha256 over token()")
    # the marker payload never carries the raw token: every `account:` assignment in the file hashes it
    nocomment = re.sub(r"//[^\n]*", "", t)
    assigns = re.findall(r"account:\s*([^,}\n]+)", nocomment)
    raw = [a for a in assigns if "accountHash()" not in a]
    check("no_raw_token_in_payload", not raw, "account: %d assignments, raw=%d" % (len(assigns), len(raw)))
    wm = body(t, r"function writeMarker\(m\)")
    check("writer_takes_built_marker", bool(wm) and "token(" not in wm, "writeMarker body has no token()")
    comp = body(t, r"async function compute\(markerInfo\)")
    ok_block = bool(comp) and re.search(r"if \(m\.v === 2 && m\.account\)", comp) is not None \
        and re.search(r"if \(me && me === m\.account\) return \{ status: 'block'", comp) is not None \
        and re.search(r"return \{ status: 'notice', marker: m \}; // bound to another account", comp) is not None
    check("block_only_on_matching_account", ok_block, "v2+account, me===account -> block, else notice")
    ap = body(t, r"applied\(\)")
    ok_keep = bool(ap) and re.search(
        r"keep = !\(m\.v === 2 && m\.account && account && m\.account === account\);", ap) is not None \
        and re.search(r"catch \{ keep = true; \}", ap) is not None
    check("keep_foreign_and_unparseable", ok_keep, "foreign or unparseable marker survives")
    passed = sum(1 for _, ok in checks if ok)
    print("CHECKS %s checks=%d pass=%d fail=%d" % ("middots-wipe-marker-binding", len(checks), passed, len(checks) - passed))
    return 0 if passed == len(checks) else 1

if __name__ == "__main__":
    sys.exit(main(sys.argv[1]))
