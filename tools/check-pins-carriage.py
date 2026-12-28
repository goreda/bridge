#!/usr/bin/env python3
"""A packet may not claim, in its own pins.tsv, a file it does not carry.

files/pins.tsv is the manifest of what travels with a card. A row whose shipped_file names a path under the
packet (files/...) asserts that the packet carries that path. When the path is not there, the packet is
lying about its own contents: a lab that trusts the row works from bytes it never received, and the only
thing left holding the card up is the private channel.

This check is red on any such row, names the packet, the row and the path, and exits non-zero. It reads the
tree, so it measures what a recipient would actually receive.
"""
import argparse, os, sys

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))


def packets():
    base = os.path.join(ROOT, "packets")
    for dia in sorted(os.listdir(base)):
        d = os.path.join(base, dia)
        if not os.path.isdir(d):
            continue
        for card in sorted(os.listdir(d)):
            p = os.path.join(d, card)
            if os.path.isdir(p) and os.path.exists(os.path.join(p, "MANIFEST.tsv")):
                yield p


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--write", metavar="TSV")
    args = ap.parse_args()
    rows, bad = [], 0
    for pkt in packets():
        pins = os.path.join(pkt, "files", "pins.tsv")
        if not os.path.exists(pins):
            continue
        for n, L in enumerate(open(pins, encoding="utf-8", errors="replace").read().split("\n"), 1):
            f = L.split("\t")
            if len(f) < 2:
                continue
            shipped = f[1].strip()
            if not shipped.startswith("files/"):
                continue
            path = os.path.join(pkt, shipped)
            if os.path.exists(path):
                continue
            bad += 1
            rows.append((os.path.relpath(pkt, ROOT), str(n), shipped, f[0].strip()))
            print("PINS_CLAIMS_MISSING_FILE packet=%s row=%d path=%s source=%s" % (os.path.relpath(pkt, ROOT), n, shipped, f[0].strip()))
    if args.write:
        with open(args.write, "w", encoding="utf-8") as fh:
            fh.write("packet\trow\tclaimed_path\tsource\n")
            for r in rows:
                fh.write("\t".join(r) + "\n")
    print("PINS_CARRIAGE packets=%d claimed_missing=%d - packets counts packet directories carrying a pins.tsv; claimed_missing counts pins rows whose shipped_file names a path under files/ that the packet does not contain" % (sum(1 for _ in packets()), bad))
    return 1 if bad else 0


if __name__ == "__main__":
    sys.exit(main())
