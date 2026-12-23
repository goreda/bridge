#!/usr/bin/env python3
"""A bridge target is resolved, not matched: the path is in the tree and the symbol is in the file.

The failure this guards against is the one that made the baseline necessary - a target that reads like a target. A bridge
card can name a path that does not exist and a symbol nothing defines, and a matcher would call that a landing target. The
gate resolves it instead, and this test writes both the honest and the invented one.
"""
import importlib.util
import pathlib
import sys

GATE = pathlib.Path(__file__).resolve().parent / "check-landing-target.py"
spec = importlib.util.spec_from_file_location("gate", GATE)
gate = importlib.util.module_from_spec(spec)
spec.loader.exec_module(gate)

HONEST = "Landing target: bridge `RETURNS-1NS.md`, the row named in `held-privately` and the shape gate."
INVENTED_PATH = "Landing target: bridge `NO-SUCH-RECORD.md`, the row named in `held-privately`."
INVENTED_SYMBOL = "Landing target: bridge `RETURNS-1NS.md`, the row named in `no_such_symbol_here`."
PRODUCT = "Landing target: gorav `Sources/GorAVNativeProbeKit/PacketFeedMachine.swift`, `feed`."
PRIVATE = "Landing target: private assignment (held by the desk; the public SPEC names no path, commit, line or symbol)."


def main():
    checks = [
        ("honest-bridge-target-resolves", gate.has_target(HONEST), True),
        ("invented-path-is-not-a-target", gate.has_target(INVENTED_PATH), False),
        ("invented-symbol-is-not-a-target", gate.has_target(INVENTED_SYMBOL), False),
        ("product-target-is-unchanged", gate.has_target(PRODUCT), True),
        ("no-repo-is-not-a-target", gate.has_target("Landing target: `RETURNS-1NS.md` `state`."), False),
        ("private-assignment-is-a-target", gate.has_target(PRIVATE), True),
    ]
    bad = 0
    for name, got, want in checks:
        ok = got == want
        print("%s %s got=%s want=%s" % (name, "PASS" if ok else "FAIL", got, want))
        bad += 0 if ok else 1
    print("TEST_CHECK_LANDING_TARGET_BRIDGE_" + ("OK" if not bad else "FAILED"))
    return 1 if bad else 0


if __name__ == "__main__":
    sys.exit(main())
