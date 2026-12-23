#!/usr/bin/env python3
"""A bridge target is resolved, not matched: the path is in the tree and the symbol is in the file.

The failure this guards against is the one that made the baseline necessary - a target that reads like a target. A bridge
card can name a path that does not exist and a symbol nothing defines, and a matcher would call that a landing target. The
gate resolves it instead, and this test writes both the honest and the invented one.
"""
import importlib.util
import pathlib
import sys
import tempfile

GATE = pathlib.Path(__file__).resolve().parent / "check-landing-target.py"
spec = importlib.util.spec_from_file_location("gate", GATE)
gate = importlib.util.module_from_spec(spec)
spec.loader.exec_module(gate)

HONEST = "Landing target: bridge `RETURNS-1NS.md`, the row named in `held-privately` and the shape gate."
INVENTED_PATH = "Landing target: bridge `NO-SUCH-RECORD.md`, the row named in `held-privately`."
INVENTED_SYMBOL = "Landing target: bridge `RETURNS-1NS.md`, the row named in `no_such_symbol_here`."
PRODUCT = "Landing target: gorav `Sources/GorAVNativeProbeKit/PacketFeedMachine.swift`, `feed`."
CARD = "implement-a-discard-that-cannot-be-accepted-is-counted"
PRIVATE = "Landing target: private assignment `PRIVATE-ASSIGNMENT-implement-a-discard-that-cannot-be-accepted-is-counted.md`."
PRIVATE_INVENTED = "Landing target: private assignment `NO-SUCH-ASSIGNMENT.md`."
PRIVATE_OTHER_CARD = "Landing target: private assignment `PRIVATE-ASSIGNMENT-a-different-card.md`."
PRIVATE_LANDING = "Landing target: private, held by the desk in `desk:card/implement-a-discard-that-cannot-be-accepted-is-counted`; reason: the landing target is in a private tree."
PRIVATE_LANDING_NO_REASON = "Landing target: private, held by the desk in `desk:card/implement-a-discard-that-cannot-be-accepted-is-counted`."
PRIVATE_LANDING_NO_REF = "Landing target: private, held by the desk; reason: the landing target is in a private tree."


def main():
    # the fixture the three private cases resolve against, written where the gate looks and removed afterwards
    # The fixtures go in a directory this test owns, not in the desk's real private directory: a test that writes into
    # ~/desk-private makes the gate's verdict depend on what is in the runner's home, and leaves fake private files behind
    # if it dies. The resolver reads gate.PRIVATE_DIR, so pointing that at a temporary directory is enough.
    desk = pathlib.Path(tempfile.mkdtemp(prefix="desk-private-fixture-"))
    gate.PRIVATE_DIR = desk
    desk.mkdir(parents=True, exist_ok=True)
    made = []
    for name, card in (("PRIVATE-ASSIGNMENT-implement-a-discard-that-cannot-be-accepted-is-counted.md", CARD), ("PRIVATE-ASSIGNMENT-a-different-card.md", "some-other-card")):
        f = desk / name if name.endswith(".md") else desk / (name + ".md")
        f.write_text("card: %s\n" % card, encoding="utf-8")
        made.append(f)
    checks = [
        ("honest-bridge-target-resolves", gate.has_target(HONEST), True),
        ("invented-path-is-not-a-target", gate.has_target(INVENTED_PATH), False),
        ("invented-symbol-is-not-a-target", gate.has_target(INVENTED_SYMBOL), False),
        ("product-target-is-unchanged", gate.has_target(PRODUCT), True),
        ("no-repo-is-not-a-target", gate.has_target("Landing target: `RETURNS-1NS.md` `state`."), False),
        ("private-assignment-resolves", gate.has_target(PRIVATE, CARD), True),
        ("private-assignment-missing-file-is-not-a-target", gate.has_target(PRIVATE_INVENTED, CARD), False),
        ("private-assignment-of-another-card-is-not-a-target", gate.has_target(PRIVATE_OTHER_CARD, CARD), False),
        ("private-assignment-without-a-card-name-is-not-a-target", gate.has_target(PRIVATE, None), False),
        ("private-landing-with-a-repo-is-a-target", gate.has_target(PRIVATE_LANDING, CARD, "gorav"), True),
        ("private-landing-with-an-empty-repo-is-not-a-target", gate.has_target(PRIVATE_LANDING, CARD, ""), False),
        ("private-landing-without-a-reason-is-not-a-target", gate.has_target(PRIVATE_LANDING_NO_REASON, CARD, "gorav"), False),
        ("private-landing-without-a-reference-is-not-a-target", gate.has_target(PRIVATE_LANDING_NO_REF, CARD, "gorav"), False),
        ("private-landing-with-a-bare-filename-is-not-a-target", gate.has_target("Landing target: private, held by the desk in `PRIVATE-CARD-implement-a-discard-that-cannot-be-accepted-is-counted.md`; reason: x.", CARD, "gorav"), False),
        ("private-landing-naming-another-card-is-not-a-target", gate.has_target("Landing target: private, held by the desk in `desk:card/some-other-card`; reason: x.", CARD, "gorav"), False),
    ]
    bad = 0
    for name, got, want in checks:
        ok = got == want
        print("%s %s got=%s want=%s" % (name, "PASS" if ok else "FAIL", got, want))
        bad += 0 if ok else 1
    for f in made:
        f.unlink(missing_ok=True)
    print("TEST_CHECK_LANDING_TARGET_BRIDGE_" + ("OK" if not bad else "FAILED"))
    return 1 if bad else 0


if __name__ == "__main__":
    sys.exit(main())
