#!/usr/bin/env python3
"""Rule 190's negative test: a packet carrying product source is red, a harness-only packet is green."""
import os
import pathlib
import subprocess
import sys
import tempfile


def case(files, table=True):
    """One fixture root with the gate's three tool files, and a switch for the table.

    2026-12-26 (main): this test was red for the wrong reason. The fixture root carried no
    tools/no-product-source-baseline.txt, and since the exemption became content-addressed the gate refuses to
    measure an exemption it has no table for, so the product-source control came back EXEMPTION_NO_TABLE and the
    expectation it was written for was never reached. The fix is to give the control the files the gate reads, not
    to accept the weaker line: an empty table excuses nothing, so the product-source path is what this run tests.
    The third control keeps the other direction honest - a root with no table must be red, because a gate that
    measured no exemption has not passed.
    """
    with tempfile.TemporaryDirectory() as d:
        root = pathlib.Path(d)
        pkt = root / "packets" / "dia-20261223-0320" / "a-card"
        for rel in files:
            f = pkt / rel
            f.parent.mkdir(parents=True, exist_ok=True)
            f.write_text("x\n", encoding="utf-8")
        tools = root / "tools"
        tools.mkdir(parents=True, exist_ok=True)
        (tools / "no-product-source-allowlist.tsv").write_text(
            "# empty fixture allow-list: this control measures the product-source rule, not the bridge's own tools\n",
            encoding="utf-8")
        (tools / "no-product-source-debt.tsv").write_text(
            "# empty fixture debt list, count=0\n", encoding="utf-8")
        if table:
            (tools / "no-product-source-baseline.txt").write_text(
                "# empty fixture table: no row here excuses anything\n", encoding="utf-8")
        env = dict(os.environ, CUT_ROOT=str(root))
        return subprocess.run([sys.executable, str(pathlib.Path(__file__).resolve().parent / "check-no-product-source.py"), "packets/dia-20261223-0320"],
                              capture_output=True, text=True, env=env, cwd=str(root))


def main():
    red = case(["SPEC.md", "files/Sources/GorAVMetalPresenter/core/FrameCadence.swift"])
    green = case(["SPEC.md", "files/check.py", "files/mutate.py", "files/witness-main.swift"])
    notable = case(["SPEC.md", "files/check.py"], table=False)
    ok = (red.returncode == 1 and "PRODUCT_SOURCE" in red.stdout
          and green.returncode == 0 and "NO_PRODUCT_SOURCE_OK" in green.stdout
          and notable.returncode == 1 and "EXEMPTION_NO_TABLE" in notable.stdout)
    print(("PASS" if ok else "FAIL") + f" with-source={red.returncode} ({red.stdout.strip().splitlines()[0] if red.stdout.strip() else ''}) harness-only={green.returncode} no-table={notable.returncode}")
    print("TEST_NO_PRODUCT_SOURCE_" + ("OK" if ok else "FAILED"))
    return 0 if ok else 1


if __name__ == "__main__":
    sys.exit(main())
