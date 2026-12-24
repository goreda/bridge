#!/usr/bin/env python3
"""Two-way test for the hunk check: a card's own rows pass, a foreign row goes red.

The damage this covers is 2026-12-21: the 0746 v4 cut carried a file-wide digest substitution and rewrote
eleven earlier queue rows. The hunk said so - 12 insertions / 11 deletions where an append is 1/0 - and
nothing read it. This test builds that shape beside the four legitimate ones and requires the check to tell
them apart, so neither direction rests on the day it was written.

checks: an append passes; an append that drops the file's trailing blank line passes; a card correcting its
own row passes (queue-only patch, own card read from the row it adds); a patch that rewrites a foreign row
fails and names both cards; two foreign rows are both named.

2026-12-24, the DISPATCH blind spot: a release patch rewrote 25 docs/DISPATCH.tsv rows of other cards - their
quoted evidence, target_tree and integrator gone - and this check said nothing, because it read only the queue
and returns files. Cases 8-10 cover that file: a foreign DISPATCH row fails, a row stripped of its quoted
evidence fails even when the card is the patch's own, and a card correcting its own DISPATCH row passes.
"""
import os
import subprocess
import sys
import tempfile

HERE = os.path.dirname(os.path.abspath(__file__))
TOOL = os.path.join(HERE, "check-patch-queue-hunks.py")
fails = 0


def check(name, ok, out=""):
    global fails
    print(("OK %s" % name) if ok else ("FAIL %s: %s" % (name, (out or "").strip().splitlines()[-3:])))
    if not ok:
        fails += 1


def row(card, packet, commit="abc1234", digest="a" * 64):
    return ("| `%s` | `%s` | `%s` | FEATURE, from the desk's own read | change: it answers | "
            "`PACKET_MANIFEST_OK rows=2 sha256=%s`; source-local | not sent |" % (card, packet, commit, digest))


def packet_hunk(card, dia="dia-1"):
    p = "packets/%s/%s" % (dia, card)
    return ("diff --git a/%s/MANIFEST.tsv b/%s/MANIFEST.tsv\n"
            "new file mode 100644\n--- /dev/null\n+++ b/%s/MANIFEST.tsv\n@@ -0,0 +1,2 @@\n"
            "+path\tbytes\tsha256\trole\n+x.txt\t3\t%s\tdata\n" % (p, p, p, "b" * 64))


def queue_hunk(added=(), removed=(), tail_blank_removed=False):
    body = "diff --git a/QUEUE-IN2TINCT.md b/QUEUE-IN2TINCT.md\n--- a/QUEUE-IN2TINCT.md\n+++ b/QUEUE-IN2TINCT.md\n"
    ctx = " \n"
    for r in removed:
        body += "-" + r + "\n"
    for a in added:
        body += "+" + a + "\n"
    if tail_blank_removed:
        body += "-\n"
    n = len(added) + len(removed) + 1 + (1 if tail_blank_removed else 0)
    body = body.replace("@@", "@@ -10,%d +10,%d @@" % (n, n), 1) if False else body
    body = body.replace("+++ b/QUEUE-IN2TINCT.md\n", "+++ b/QUEUE-IN2TINCT.md\n@@ -10,%d +10,%d @@\n%s" % (n, n, ctx), 1)
    return body


def write(patch):
    fd, path = tempfile.mkstemp(suffix=".patch")
    with os.fdopen(fd, "w", encoding="utf-8") as f:
        f.write(patch)
    return path


def run(*paths):
    p = subprocess.run([sys.executable, TOOL] + list(paths), capture_output=True, text=True)
    return p.returncode, p.stdout + p.stderr


alpha = row("card-alpha", "packets/dia-1/alpha")
beta = row("card-beta", "packets/dia-2/beta")

# 1. a plain append
rc, out = run(write(packet_hunk("card-alpha") + queue_hunk(added=[alpha])))
check("an append passes", rc == 0, out)

# 2. an append that also drops the file's trailing blank line
rc, out = run(write(packet_hunk("card-alpha") + queue_hunk(added=[alpha], tail_blank_removed=True)))
check("an append that drops the trailing blank line passes", rc == 0, out)

# 3. a card correcting its own row, queue-only
fixed = row("card-alpha", "packets/dia-1/alpha", commit="def5678")
rc, out = run(write(queue_hunk(added=[fixed], removed=[alpha])))
check("a card correcting its own row passes", rc == 0, out)

# 4. the v4 shape: own packet, own row, and a foreign row rewritten
rc, out = run(write(packet_hunk("card-alpha") + queue_hunk(added=[alpha], removed=[beta])))
check("a foreign row rewritten fails", rc == 1, out)
check("the failure names the foreign card and the patch's own card", "card-beta" in out and "card-alpha" in out, out)

# 5. two foreign rows are both named
rc, out = run(write(packet_hunk("card-alpha") + queue_hunk(added=[alpha], removed=[beta, row("card-gamma", "packets/dia-3/gamma")])))
check("two foreign rows are both named", rc == 1 and out.count("QUEUE_HUNK_FOREIGN") == 2, out)

# 6. the 2243 shape: three cards in one queue-only patch, and the rows compacted
#    `|`card`|`packets/...`|` - the own-card set has to hold all three, or every deleted row reads foreign
def compact(r):
    return "|".join(part.strip() for part in r.split("|"))

a1 = row("card-a", "packets/dia-1/a")
a2 = row("card-b", "packets/dia-1/b")
a3 = row("card-c", "packets/dia-1/c")
rc, out = run(write(queue_hunk(added=[compact(a1), compact(a2), compact(a3)], removed=[a1, a2, a3])))
check("a three-card queue-only patch with compacted rows passes", rc == 0, out)

# 7. compaction is not an exemption: a foreign row is still named with the rows compacted
rc, out = run(write(queue_hunk(added=[compact(a1)], removed=[a2])))
check("a foreign row is still caught when the rows are compacted", rc == 1 and "card-b" in out, out)

# 8-10. docs/DISPATCH.tsv is the same ledger and the same rule
def dispatch_hunk(added=(), removed=()):
    body = "diff --git a/docs/DISPATCH.tsv b/docs/DISPATCH.tsv\n--- a/docs/DISPATCH.tsv\n+++ b/docs/DISPATCH.tsv\n"
    body += "@@ -10,%d +10,%d @@\n \n" % (len(added) + len(removed) + 1, len(added) + len(removed) + 1)
    for r in removed:
        body += "-" + r + "\n"
    for a in added:
        body += "+" + a + "\n"
    return body


def drow(card, status='returned - the lab "reproduced our numbers" and filed it', integrator="in2 seat", tree="gorav"):
    cells = [card, "in2", "2026-12-19T11:37:00+0300", "abc1234", "", status, "", "", integrator, tree]
    return "\t".join(cells)


rc, out = run(write(packet_hunk("card-alpha") + dispatch_hunk(removed=[drow("card-beta")], added=[drow("card-beta", status="returned")])))
check("a foreign DISPATCH row rewritten fails", rc == 1 and "FOREIGN_DISPATCH" in out, out)

rc, out = run(write(packet_hunk("card-alpha") + dispatch_hunk(removed=[drow("card-alpha")], added=[drow("card-alpha", status="returned")])))
check("a row stripped of its quoted evidence fails even when it is the patch's own",
      rc == 1 and "DISPATCH_STRIPPED" in out, out)

rc, out = run(write(packet_hunk("card-alpha") + dispatch_hunk(removed=[drow("card-alpha")], added=[drow("card-alpha", status='cut - the desk re-cut it and the lab "has it"')])))
check("a card correcting its own DISPATCH row passes", rc == 0, out)

print("QUEUE_HUNK_TEST %s fails=%d" % ("OK" if fails == 0 else "RED", fails))
sys.exit(1 if fails else 0)
