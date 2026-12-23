#!/usr/bin/env python3
"""Rule 196's negative test: a packet carrying the base file is red, a text-only packet is green."""
import os
import pathlib
import subprocess
import sys
import tempfile


def case(files):
    with tempfile.TemporaryDirectory() as d:
        root = pathlib.Path(d)
        pkt = root / "packets" / "dia-20261223-0345" / "a-card"
        for rel in files:
            f = pkt / rel
            f.parent.mkdir(parents=True, exist_ok=True)
            f.write_text("x\n", encoding="utf-8")
        env = dict(os.environ, CUT_ROOT=str(root))
        return subprocess.run([sys.executable, str(pathlib.Path(__file__).resolve().parent / "check-packet-no-base-bytes.py"), "packets/dia-20261223-0345"],
                              capture_output=True, text=True, env=env, cwd=str(root))



def marker_case(queue_line):
    """A packet marked SUPERSEDED.md is skipped only when nothing still calls it the card (main, 2026-12-23 06:12)."""
    with tempfile.TemporaryDirectory() as d:
        root = pathlib.Path(d)
        pkt = root / "packets" / "dia-20261223-0345" / "a-card"
        (pkt / "files").mkdir(parents=True)
        (pkt / "SPEC.md").write_text("x\n", encoding="utf-8")
        (pkt / "files" / "app.js").write_text("x\n", encoding="utf-8")
        (root / "QUEUE-IN2TINCT.md").write_text(queue_line + "\n", encoding="utf-8")
        (root / "docs").mkdir()
        (root / "docs" / "DISPATCH.tsv").write_text("card\tlab\n", encoding="utf-8")
        subprocess.run(["git", "init", "-q"], cwd=str(root), capture_output=True)
        subprocess.run(["git", "add", "-A"], cwd=str(root), capture_output=True)
        subprocess.run(["git", "-c", "user.email=d@e", "-c", "user.name=d", "commit", "-qm", "base"], cwd=str(root), capture_output=True)
        (pkt / "SUPERSEDED.md").write_text("superseded\n", encoding="utf-8")
        (pkt / "MANIFEST.tsv").write_text("path\tbytes\tsha256\trole\n", encoding="utf-8")
        env = dict(os.environ, CUT_ROOT=str(root))
        return subprocess.run([sys.executable, str(pathlib.Path(__file__).resolve().parent / "check-packet-no-base-bytes.py")],
                              capture_output=True, text=True, env=env, cwd=str(root))


def main():
    red = case(["SPEC.md", "files/app.js"])
    green = case(["SPEC.md", "files/check.py", "files/witness-main.swift"])
    refused = marker_case("| `a-card` | `packets/dia-20261223-0345/a-card` | `private` | ready: the card |")
    excluded = marker_case("| `a-card` | `packets/dia-20261223-0345/a-card` | `-` | superseded 2026-12-23 by the re-cut |")
    ok = (red.returncode == 1 and "PACKET_BASE_BYTES" in red.stdout
          and green.returncode == 0 and "PACKET_NO_BASE_BYTES_OK" in green.stdout
          and refused.returncode == 1 and "MARKER_ONLY_REFUSED" in refused.stdout
          and excluded.returncode == 0 and "MARKER_ONLY_EXCLUDED" in excluded.stdout)
    print(("PASS" if ok else "FAIL") + f" with-base-file={red.returncode} text-only={green.returncode} "
          f"marked-but-current={refused.returncode} marked-and-superseded={excluded.returncode}")
    if not ok:
        print("refused stdout:", refused.stdout[-400:], "excluded stdout:", excluded.stdout[-400:])
    print("TEST_PACKET_NO_BASE_BYTES_" + ("OK" if ok else "FAILED"))
    return 0 if ok else 1


if __name__ == "__main__":
    sys.exit(main())
