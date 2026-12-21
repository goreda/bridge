#!/usr/bin/python3
"""gorav HDRSurfaceStateProvider: whether an edrActive headroom the type rejects can be published.

Usage: python3 files/check.py <HDRSurfaceState.swift> [baseline|patched]
"""
import sys
from pathlib import Path

f = Path(sys.argv[1]); mode = sys.argv[2] if len(sys.argv) > 2 else "baseline"
t = f.read_text(encoding="utf-8"); lines = t.splitlines()
res = []
def say(name, ok, detail):
    res.append(ok); print("CHECK %s %s %s" % (name, "PASS" if ok else "FAIL", detail))
def at(n): return lines[n-1] if 0 < n <= len(lines) else ""
def body(sig):
    i = next((k for k, l in enumerate(lines) if sig in l), -1)
    if i < 0: return ""
    depth = 0; out = []
    for l in lines[i:]:
        out.append(l); depth += l.count("{") - l.count("}")
        if depth == 0 and len(out) > 1: break
    return "\n".join(out)

pub = body("public func publish(")
edr = body("public static func edr(")
err = body("public enum HDRSurfacePublishError")

if mode == "baseline":
    say("the-guard-lives-in-one-factory", "headroom > 1.0" in edr,
        "HDRSurfaceState.swift:137 refuses a headroom that is not finite and > 1.0, and only there")
    say("the-init-is-public", "public init(surfaceRevision: UInt64, kind: PresenterHDRSurfaceKind)" in t,
        "the memberwise init is public, so a state can be built without passing the guard")
    say("publish-validates-no-headroom", "headroom" not in pub,
        "publish never looks at the headroom it is handed")
    say("the-error-carries-two-refusals", "case regressedRevision(" in err and "case kindChangeAtSameRevision(" in err and err.count("case ") == 2,
        "the publish error names exactly the two ordering refusals it has today")
else:
    say("impossible-headroom-is-refused", "impossibleHeadroom" in pub and "case .edrActive(let h) = next.kind" in pub,
        "publish refuses an edrActive state whose headroom the type rejects")
    say("the-guard-is-the-same-one", "h.isFinite && h > 1.0" in pub,
        "the refusal uses the factory's own predicate, not a second one")
    say("refusal-carries-the-headroom", "impossibleHeadroom(revision: next.surfaceRevision, headroom: h)" in pub,
        "the refusal carries the headroom it was handed, not a literal")
    say("state-is-left-unchanged", pub.index("impossibleHeadroom") < pub.index("state = next"),
        "the refusal returns before the state is replaced")
    say("valid-state-still-publishes", "state = next" in pub and pub.count("return nil") >= 2,
        "the success path is still there")
    say("existing-refusals-unchanged", "case regressedRevision(" in err and "case kindChangeAtSameRevision(" in err,
        "the two ordering refusals are untouched")

print("CHECKS %d fail=%d" % (len(res), len(res)-sum(res)))
sys.exit(0 if all(res) else 1)
