#!/usr/bin/env python3
"""The receipt a tool writes is a receipt the tool declares (main, 2026-12-25 02:24).

Before this test, scan-packet-secrets.py only updated a manifest row that already existed. Packet 0039 had no such
row, so precut wrote files/SECRET-SCAN.txt and the next gate read it as UNLISTED: the packet could not go green
whatever was edited in it. The cases below are the packet that has no row, the packet that already has one, and the
packet with no manifest at all.
"""
import pathlib
import subprocess
import sys
import tempfile

HERE = pathlib.Path(__file__).resolve().parent


def packet(root, manifest_rows):
    pkt = root / "packets" / "dia-20261225-0200" / "a-card"
    (pkt / "files").mkdir(parents=True, exist_ok=True)
    (pkt / "SPEC.md").write_text("card\n", encoding="utf-8")
    (pkt / "files" / "arms.tsv").write_text("arm\tverdict\n", encoding="utf-8")
    (pkt / "run.sh").write_text("#!/bin/sh\nexit 0\n", encoding="utf-8")
    if manifest_rows is not None:
        head = "path\tbytes\tsha256\trole\n"
        (pkt / "MANIFEST.tsv").write_text(head + "".join(manifest_rows), encoding="utf-8")
    return pkt


def run(tool, *args):
    return subprocess.run([sys.executable, str(HERE / tool), *args], capture_output=True, text=True)


def main():
    fails = []

    # 1. No receipt row: the scan adds one, and the manifest gate then reads the packet green.
    with tempfile.TemporaryDirectory() as d:
        root = pathlib.Path(d)
        pkt = packet(root, ["SPEC.md\t5\t0f0\tcard\n"])
        # The other rows are rewritten from the live files so only the receipt row is under test.
        import hashlib
        rows = []
        for rel in ("SPEC.md", "files/arms.tsv", "run.sh"):
            b = (pkt / rel).read_bytes()
            rows.append("%s\t%d\t%s\tpayload\n" % (rel, len(b), hashlib.sha256(b).hexdigest()))
        (pkt / "MANIFEST.tsv").write_text("path\tbytes\tsha256\trole\n" + "".join(rows), encoding="utf-8")
        r = run("scan-packet-secrets.py", str(pkt), "--update-manifest")
        if r.returncode != 0:
            fails.append("absent row: scanner exited %d: %s" % (r.returncode, r.stdout + r.stderr))
        if "added" not in r.stdout or "files/SECRET-SCAN.txt" not in r.stdout:
            fails.append("absent row: the run did not say it added the row: %r" % r.stdout)
        if str(pkt) not in r.stdout:
            fails.append("absent row: the line does not name the packet: %r" % r.stdout)
        g = run("check-packet-manifest.py", str(pkt))
        if g.returncode != 0:
            fails.append("absent row: the manifest gate is still red: %r" % g.stdout)
        # 2. Running again updates the row it wrote instead of adding a second one.
        r2 = run("scan-packet-secrets.py", str(pkt), "--update-manifest")
        rows_now = [l for l in (pkt / "MANIFEST.tsv").read_text().split("\n") if l.startswith("files/SECRET-SCAN.txt\t")]
        if "updated" not in r2.stdout or len(rows_now) != 1:
            fails.append("second run: expected one updated row, got %d: %r" % (len(rows_now), r2.stdout))

    # 3. An existing row is updated in place, not duplicated.
    with tempfile.TemporaryDirectory() as d:
        root = pathlib.Path(d)
        import hashlib
        pkt = packet(root, None)
        rows = []
        for rel in ("SPEC.md", "files/arms.tsv", "run.sh"):
            b = (pkt / rel).read_bytes()
            rows.append("%s\t%d\t%s\tpayload\n" % (rel, len(b), hashlib.sha256(b).hexdigest()))
        rows.append("files/SECRET-SCAN.txt\t1\tdeadbeef\tevidence\n")
        (pkt / "MANIFEST.tsv").write_text("path\tbytes\tsha256\trole\n" + "".join(rows), encoding="utf-8")
        r = run("scan-packet-secrets.py", str(pkt), "--update-manifest")
        if "updated" not in r.stdout:
            fails.append("existing row: expected an update, got %r" % r.stdout)
        g = run("check-packet-manifest.py", str(pkt))
        if g.returncode != 0:
            fails.append("existing row: the manifest gate is red: %r" % g.stdout)

    # 4. No manifest: a named refusal, never a traceback.
    with tempfile.TemporaryDirectory() as d:
        pkt = packet(pathlib.Path(d), None)
        r = run("scan-packet-secrets.py", str(pkt), "--update-manifest")
        if r.returncode == 0 or "Traceback" in r.stderr:
            fails.append("no manifest: expected a named refusal, got rc=%d %r" % (r.returncode, r.stdout + r.stderr))

    for f in fails:
        print("FAIL", f)
    print("scan_packet_secrets_cases=4 fail=%d" % len(fails))
    return 1 if fails else 0


if __name__ == "__main__":
    sys.exit(main())
