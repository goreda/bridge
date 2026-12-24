#!/usr/bin/env python3
"""A packet that carries product source must say, in public, what basis it travels under.

The bridge is public (measured 2026-12-24: api.github.com/repos/goreda/bridge returns private=false) and the
product tree is not. So a packet carrying product source publishes it. The owner's 2026-12-22 decision is that
source may travel with a lab card; what nobody wrote down is which decision a given packet travels under. This
gate makes each new packet say it: the DISPATCH row for the card must name the lab and the basis.

Scope and shape:
  - every packet directory under packets/ at HEAD is measured, one classification per carried file;
  - product source is: a path under Sources/ or a gorav-tree/ directory, a basename that exists in the product
    repository, or text that names GorAVCore or a GorAV type. Uncertain counts as product - the conservative
    side is the one that costs us;
  - a packet that carries product source and whose row names no basis is a finding;
  - packets that already carried it when the gate went in are baselined, and the baseline may only shrink. The
    gate prints the file count and the byte count before any verdict, because a number without its size is not
    a measurement.

Usage: tools/check-packet-product-source.py [--write-baseline] [--gor-repo PATH]
"""
import argparse
import pathlib
import re
import subprocess
import sys

ROOT = pathlib.Path(__file__).resolve().parent.parent
BASELINE = ROOT / "tools" / "packet-product-source-baseline.txt"
EXT = (".swift", ".py", ".ts", ".mjs", ".lua", ".sh")
BASIS = re.compile(r"2026-12-22|owner.{0,20}decision|decision.{0,30}(source|travel)", re.I)


def git(*args):
    return subprocess.run(["git"] + list(args), cwd=str(ROOT), capture_output=True, text=True).stdout


def product_basenames(gor_repo):
    out = subprocess.run(["git", "-C", gor_repo, "ls-tree", "-r", "--name-only", "HEAD"],
                         capture_output=True, text=True).stdout.splitlines()
    return {p.rsplit("/", 1)[-1] for p in out}


def carried(packet, gor_base):
    """[(path, size)] of the product-source files a packet carries."""
    listing = git("ls-tree", "-r", "-l", "HEAD", "--", packet)
    out = []
    for line in listing.splitlines():
        meta, path = line.split("\t", 1)
        parts = meta.split()
        size, blob = int(parts[3]), parts[2]
        if not path.endswith(EXT):
            continue
        base = path.rsplit("/", 1)[-1]
        if "/Sources/" in path or "/gorav-tree/" in path or base in gor_base:
            out.append((path, size))
            continue
        text = git("cat-file", "-p", blob)
        if re.search(r"import\s+GorAV|GorAVCore|GorAV[A-Z][A-Za-z]+", text):
            out.append((path, size))
    return out


def dispatch_rows():
    head = git("show", "HEAD:docs/DISPATCH.tsv").splitlines()
    if not head:
        return {}
    cols = head[0].split("\t")
    ci, li = cols.index("card"), cols.index("lab")
    rows = {}
    for line in head[1:]:
        cells = line.split("\t")
        if len(cells) > max(ci, li):
            rows.setdefault(cells[ci].strip(), []).append(cells)
    return rows


def main(argv=None):
    ap = argparse.ArgumentParser()
    ap.add_argument("--write-baseline", action="store_true")
    ap.add_argument("--gor-repo", default="/home/sandbox/work/gorav")
    a = ap.parse_args(argv)
    gor = product_basenames(a.gor_repo)
    # 2026-12-24 (main): this gate still measures something without the product tree - the /Sources/ and
    # /gorav-tree/ path rules - but it measures less, and until now the two runs printed the same word. The
    # mode is named on every run so a green on a runner and a green on the desk are not the same word for
    # two different measurements. Measured at bebad35a1: with the tree 651 packets / 3613 files / 24424498
    # bytes / 579 findings; without it 334 / 2726 / 21176773 / 324. 317 packets and 255 findings leave the
    # check without changing the verdict.
    have_gor = bool(gor)
    mode = "paths+basenames" if have_gor else "paths-only"
    packets = sorted({"/".join(p.split("/")[:3]) for p in git("ls-tree", "-r", "--name-only", "HEAD", "--", "packets/").splitlines()})
    rows = dispatch_rows()
    findings = []
    total_files = total_bytes = 0
    for p in packets:
        carried_files = carried(p, gor)
        if not carried_files:
            continue
        total_files += len(carried_files)
        total_bytes += sum(s for _, s in carried_files)
        card = p.split("/")[-1]
        basis = ""
        for cells in rows.get(card, []):
            joined = " ".join(cells)
            if BASIS.search(joined):
                basis = "named"
                break
        if not basis:
            findings.append((p, len(carried_files), sum(s for _, s in carried_files), card in rows))
    known = set()
    if BASELINE.is_file():
        known = {l.strip() for l in BASELINE.read_text(encoding="utf-8").splitlines() if l.strip() and not l.startswith("#")}
    if a.write_baseline:
        # Writing the baseline from a corpus that lost its basename-matched half would bake that loss in, and
        # the list may only shrink, so the packets would never come back. Refuse rather than write it.
        if not have_gor:
            print("PRODUCT_SOURCE_NO_GOR %s absent, so the corpus is paths-only and a baseline written now "
                  "would drop every basename-matched packet for good" % a.gor_repo)
            return 3
        BASELINE.write_text(
            "# Packets that carried product source on the public bridge when the gate went in (2026-12-24).\n"
            "# One line per packet directory. The list may only shrink: a new packet must name the basis its\n"
            "# source travels under in its DISPATCH row - the lab and the 2026-12-22 decision.\n"
            + "".join(p + "\n" for p, _, _, _ in findings), encoding="utf-8")
        print("PRODUCT_SOURCE_BASELINE_WRITTEN packets=%d" % len(findings))
        return 0
    new = [f for f in findings if f[0] not in known]
    print("PRODUCT_SOURCE_MODE %s" % mode)
    if not have_gor:
        print("PRODUCT_SOURCE_NO_GOR %s absent, so basename matching did not run; the counts below cover the "
              "path-rule corpus only" % a.gor_repo)
    print("PRODUCT_SOURCE packets_carrying=%d files=%d bytes=%d findings=%d baselined=%d new=%d"
          % (len([p for p in packets if carried(p, gor)]), total_files, total_bytes,
             len(findings), len(findings) - len(new), len(new)))
    for p, nf, nb, has_row in new:
        print("PRODUCT_SOURCE_NO_BASIS %s files=%d bytes=%d row=%s" % (p, nf, nb, "yes" if has_row else "no"))
    for p, _, _, _ in findings:
        if p in known and p not in {f[0] for f in findings}:
            continue
    gone = sorted(known - {p for p, _, _, _ in findings})
    if have_gor:
        for p in gone:
            print("PRODUCT_SOURCE_BASELINE_GONE %s no longer carries product source" % p)
    elif gone:
        # In paths-only mode a baselined packet can drop out of the corpus because the run could not look at the
        # product tree, not because it stopped carrying source. Reporting those as GONE would be a claim this run
        # cannot support, and a reader could shrink the baseline on it - the damage the --write-baseline refusal
        # already exists to prevent. So the claim is not made; the fact that it was not measured is printed.
        print("PRODUCT_SOURCE_GONE_UNMEASURED %d baselined packet(s) are not compared in this mode: gone-detection "
              "needs the product tree for basename matching, and %s is absent. Nothing here says they stopped "
              "carrying source." % (len(gone), a.gor_repo))
    print("PRODUCT_SOURCE_" + ("RED" if new else "OK"))
    return 1 if new else 0


if __name__ == "__main__":
    sys.exit(main())
