#!/usr/bin/python3
"""middots profileScope: whether a digest failure answers as a failure, and whether only a success is cached.

Usage: python3 files/check.py <sync.js> [baseline|patched]
"""
import sys
from pathlib import Path

f = Path(sys.argv[1]); mode = sys.argv[2] if len(sys.argv) > 2 else "baseline"
t = f.read_text(encoding="utf-8"); lines = t.splitlines()
res = []
def say(name, ok, detail):
    res.append(ok); print("CHECK %s %s %s" % (name, "PASS" if ok else "FAIL", detail))
def at(n): return lines[n-1] if 0 < n <= len(lines) else ""
def span(a, b): return "\n".join(lines[a-1:b])

def body(fn):
    i = next((k for k, l in enumerate(lines) if ("function %s(" % fn) in l), -1)
    if i < 0: return ""
    depth = 0; out = []
    for l in lines[i:]:
        out.append(l); depth += l.count("{") - l.count("}")
        if depth == 0 and len(out) > 1: break
    return "\n".join(out)

ps = body("profileScope"); rp = body("recPut")
catch = ""
if "} catch" in ps:
    catch = ps[ps.index("} catch"):]

if mode == "baseline":
    say("failure-is-cached", "scopeHashCache = { token: t, hash: null };" in at(76),
        "sync.js:76 writes a null hash into the cache when the digest throws, so :72 answers that null forever")
    say("failure-and-no-token-are-one-answer", "if (!t) return null;" in at(71) and "return scopeHashCache.hash;" in at(77),
        "sync.js:71 returns null for no token and :77 returns null for a digest failure: one answer for two facts")
    say("recovery-skip-is-silent", "if (!scope) return;" in at(99) and "recBroken" not in rp.split("if (!scope)")[1][:120],
        "sync.js:99 drops the recovery copy on a null scope without setting recBroken, so nothing reports it")
    say("no-symbol-names-a-failure", "scopeFailure" not in t and "scopeState" not in t,
        "no symbol in the file names a digest failure")
else:
    say("failure-is-named", "scopeFailure" in ps,
        "the candidate names the digest failure")
    say("failure-is-not-cached", "scopeHashCache = { token: t, hash: null }" not in catch,
        "the catch no longer writes a null hash into the cache, so the failure is not remembered as a scope")
    say("retry-after-failure", "scopeHashCache =" not in catch,
        "nothing is cached on the failing path, so a later call runs the digest again")
    say("no-token-still-null", "if (!t) return null;" in ps,
        "a missing token still answers null, unchanged")
    say("success-still-cached", "scopeHashCache = { token: t, hash:" in ps,
        "a successful digest still fills the cache with the hex hash")
    say("recovery-skip-is-reported", "if (!scope)" in rp and "recBroken = true" in rp,
        "the recovery copy that cannot be kept is reported instead of dropped silently")

print("CHECKS %d fail=%d" % (len(res), len(res)-sum(res)))
sys.exit(0 if all(res) else 1)
