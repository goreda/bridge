#!/usr/bin/env python3
"""Two-way test for the queue-manifest gate: a row's digest is read from the packet, and a borrowed one goes red.

The disease this covers is 2026-12-21: one card's patch rewrote the manifest digest in eleven earlier queue
rows, each replaced by that card's own digest. Every count was right, so the count-only gate stayed green and
nothing else in the gate set read a digest at all. This test builds the same damage in a fixture repository
and requires the gate to name it - and builds the two true shapes (a row carrying its packet's digest, a row
carrying its packet's earlier digest after a re-point) and requires them to pass.

checks: a correct row passes; a row carrying another packet's digest fails and the line names both digests and
the packet path; a wrong count fails; a row carrying its packet's earlier manifest digest passes (a re-pointed
packet keeps its cut digest in its state cell); a digest that is neither current nor historical fails.
"""
import hashlib
import os
import shutil
import subprocess
import sys
import tempfile

HERE = os.path.dirname(os.path.abspath(__file__))
TOOL = os.path.join(HERE, "check-queue-manifest-counts.py")
fails = 0


def check(name, ok, out=""):
    global fails
    print(("OK %s" % name) if ok else ("FAIL %s: %s" % (name, (out or "").strip().splitlines()[-2:])))
    if not ok:
        fails += 1


def git(root, *args):
    return subprocess.run(["git"] + list(args), cwd=root, capture_output=True, text=True)


def build(manifest_body):
    """A two-packet repository with the gate copied in, and no queue file yet."""
    root = tempfile.mkdtemp()
    os.makedirs(os.path.join(root, "tools"))
    shutil.copy(TOOL, os.path.join(root, "tools", "check-queue-manifest-counts.py"))
    for name, body in (("alpha", manifest_body),
                       ("beta", "path\tbytes\tsha256\trole\nx.txt\t3\t" + "b" * 64 + "\tdata\n")):
        d = os.path.join(root, "packets", "dia-1", name)
        os.makedirs(d, exist_ok=True)
        with open(os.path.join(d, "MANIFEST.tsv"), "w", encoding="utf-8") as f:
            f.write(body)
        with open(os.path.join(d, "x.txt"), "w", encoding="utf-8") as f:
            f.write("abc")
    git(root, "init", "-q")
    git(root, "config", "user.email", "t@t")
    git(root, "config", "user.name", "t")
    git(root, "add", "-A")
    git(root, "commit", "-q", "-m", "fixture")
    return root


def digest_of(root, packet="alpha"):
    with open(os.path.join(root, "packets", "dia-1", packet, "MANIFEST.tsv"), "rb") as f:
        return hashlib.sha256(f.read()).hexdigest()


def write_queue(root, cells, rows=2):
    """cells: the `sha256=` cells this row carries, in order."""
    receipt = "`PACKET_MANIFEST_OK rows=%d sha256=%s`" % (rows, cells[0])
    state = "`MANIFEST.tsv sha256=%s`" % cells[1] if len(cells) > 1 else ""
    row = ("| `card-alpha` | `packets/dia-1/alpha` | `abc1234` | FEATURE | change: it answers | %s | %s |\n"
           % (receipt, state))
    with open(os.path.join(root, "QUEUE.md"), "w", encoding="utf-8") as f:
        f.write("| card | packet | commit | claim | action | receipt | state |\n" + row)


def run(root):
    p = subprocess.run([sys.executable, os.path.join(root, "tools", "check-queue-manifest-counts.py"), "QUEUE.md"],
                       cwd=root, capture_output=True, text=True)
    return p.returncode, p.stdout + p.stderr


BODY = ("path\tbytes\tsha256\trole\nx.txt\t3\t" + "a" * 64 + "\tdata\nz.txt\t3\t" + "e" * 64 + "\tdata\n")

# 1. the true shape: count and digest both read from the packet
root = build(BODY)
write_queue(root, [digest_of(root)])
rc, out = run(root)
check("a row carrying its packet's digest passes", rc == 0 and "checked=1" in out, out)

# 2. the disease: the row carries the other packet's digest
root = build(BODY)
beta, alpha = digest_of(root, "beta"), digest_of(root, "alpha")
write_queue(root, [beta])
rc, out = run(root)
check("a row carrying another packet's digest fails", rc == 1, out)
check("the failure names the packet path and both digests",
      ("packets/dia-1/alpha" in out) and (beta in out) and (alpha in out), out)

# 3. a wrong count still fails
root = build(BODY)
write_queue(root, [digest_of(root)])
txt = open(os.path.join(root, "QUEUE.md"), encoding="utf-8").read()
open(os.path.join(root, "QUEUE.md"), "w", encoding="utf-8").write(txt.replace("rows=2", "rows=9"))
rc, out = run(root)
check("a wrong count still fails", rc == 1 and "MISMATCH " in out, out)

# 4. a re-pointed packet: the row may carry the digest it was cut with beside the current one
root = build(BODY)
old = digest_of(root)
with open(os.path.join(root, "packets", "dia-1", "alpha", "MANIFEST.tsv"), "a", encoding="utf-8") as f:
    f.write("y.txt\t3\t" + "c" * 64 + "\tdata\n")
with open(os.path.join(root, "packets", "dia-1", "alpha", "y.txt"), "w", encoding="utf-8") as f:
    f.write("abc")
git(root, "add", "-A")
git(root, "commit", "-q", "-m", "re-point")
new = digest_of(root)
write_queue(root, [new, old], rows=3)
rc, out = run(root)
check("a row carrying its packet's earlier digest passes", rc == 0 and "checked=1" in out, out)

# 5. a digest that is neither current nor historical fails
root = build(BODY)
write_queue(root, ["d" * 64])
rc, out = run(root)
check("an invented digest fails", rc == 1 and "MISMATCH_DIGEST" in out, out)

print("QUEUE_MANIFEST_TEST %s fails=%d" % ("OK" if fails == 0 else "RED", fails))
sys.exit(1 if fails else 0)
