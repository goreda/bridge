#!/usr/bin/env python3
# middots-recovery-write-paths: every write into the recovery store, the guard in front of it, and the second
# thing this file calls "scope" - the base ancestor's per-login UUID, which is not the token digest.
import sys
from pathlib import Path

tree = Path(sys.argv[1])
host = tree / "sync.js"
if not host.is_file():
    print("REFUSED no sync.js under %s" % tree)
    print("CHECKS middots-recovery-write-paths checks=1 pass=0 fail=1")
    sys.exit(1)
lines = host.read_text(encoding="utf-8", errors="replace").splitlines()
n = len(lines)
fails = 0
checks = 0


def at(i):
    return lines[i - 1] if 1 <= i <= n else ""


def hits(needle):
    return [i + 1 for i, l in enumerate(lines) if needle in l]


def between(a, b, needle):
    return [i for i in hits(needle) if a < i < b]


def check(name, ok, detail=""):
    global fails, checks
    checks += 1
    if not ok:
        fails += 1
    print("CHECK %s %s%s" % (name, "PASS" if ok else "FAIL", (" " + detail) if detail else ""))


d = hits("crypto.subtle.digest('SHA-256'")
check("digest_once", d == [74] and "'middots-recovery-scope:' + t" in at(74), "lines=%s" % d)

g = hits("const recTx = (mode, fn)")
s = hits("t.objectStore(REC_STORE)")
check("single_gateway", g == [91] and s == [92], "def=%s store=%s" % (g, s))

w = hits("recTx('readwrite'")
check("four_write_sites", w == [103, 110, 131, 165], "lines=%s" % w)

put_ok = (
    "const scope = await profileScope();" in at(98)
    and at(99).strip().startswith("if (!scope) return;")
    and between(99, 103, "recTx('readwrite'") == []
)
check("put_guard_before", put_ok, "guard=%s" % at(99).strip()[:24])

conf_ok = (
    "if (!scope || r.scope !== scope) continue;" in at(126)
    and between(126, 131, "recTx('readwrite'") == []
)
check("confirm_guard_before", conf_ok, "guard=126")

ack_ok = (
    "const scope = await profileScope();" in at(160)
    and at(161).strip().startswith("if (!scope) return;")
    and at(163).strip() == "if (r.scope !== scope) continue;"
    and between(163, 165, "recTx('readwrite'") == []
)
check("ack_guard_before", ack_ok, "guard=160,161,163")

check("foreign_recheck_in_tx", "cur.scope === scope" in at(131), "line=131")

u = hits("crypto.randomUUID()")
uuid_ok = (
    u == [201, 429]
    and all("write(BASE_SCOPE_KEY," in at(i) for i in u)
    and hits("write(BASE_SCOPE_KEY, '')") == [325]
)
check("uuid_writers", uuid_ok, "lines=%s" % u)

base_ok = (
    "read(BASE_SCOPE_KEY)" in at(181)
    and "{scope: scope(), state}" in at(333)
    and "token()" not in at(333)
    and "TOKEN_KEY" not in at(333)
    and "middots-recovery-scope:" not in at(333)
)
check("base_stamp_is_uuid", base_ok, "line=333")

ev = [i for i in w if 99 < i < 110]
check("eviction_after_put_guard", ev == [103] and "for (const r of byAge)" in at(107) and "st.delete(r.pieceId)" in at(110), "write_sites_in_recPut=%s" % ev)

leak = [i for i in w if "token()" in at(i) or "TOKEN_KEY" in at(i)]
check("no_token_in_writes", leak == [], "leaks=%s" % leak)

print("CHECKS middots-recovery-write-paths checks=%d pass=%d fail=%d" % (checks, checks - fails, fails))
sys.exit(0 if fails == 0 else 1)
