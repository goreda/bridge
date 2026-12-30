#!/usr/bin/env python3
"""A packet may not claim, in its own pins.tsv, a file it does not carry.

files/pins.tsv is the manifest of what travels with a card. A row whose shipped_file names a path under the
packet (files/...) asserts that the packet carries that path. When the path is not there, the packet is
lying about its own contents: a lab that trusts the row works from bytes it never received, and the only
thing left holding the card up is the private channel.

This check is red on any such row, names the packet, the row and the path, and exits non-zero. It reads the
tree, so it measures what a recipient would actually receive.

2026-12-28 (main, 10:15): the rows this check measures are a transition index - a packet's claimed path next to the
product tree its bytes came from - and 246 of them were being published at docs/bridge/PINS-CARRIAGE.tsv, where they
indexed 183 product paths, 94 product file names and 16 product pins in one discoverable place. The rows now go to the
private store and the public file carries the counts. The check still reads the tree, so it measures what a recipient
receives; only the WRITE is refused inside the repository, and that refusal is a stop rather than a warning, because a
tool that writes and then fails is worse than one that fails before writing (rule 58).
"""
import argparse, os, subprocess, sys

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))


def packets(only=None):
    base = os.path.join(ROOT, "packets")
    for dia in sorted(os.listdir(base)):
        d = os.path.join(base, dia)
        if not os.path.isdir(d):
            continue
        for card in sorted(os.listdir(d)):
            p = os.path.join(d, card)
            if only is not None and p not in only:
                continue
            if os.path.isdir(p) and os.path.exists(os.path.join(p, "MANIFEST.tsv")):
                yield p


def changed_packets(ref):
    """The packet directories this working tree changed against ref - the new work, not the standing debt."""
    r = subprocess.run(["git", "-C", ROOT, "diff", "--name-only", ref, "--", "packets/"], capture_output=True, text=True)
    if r.returncode != 0:
        print("PINS_CARRIAGE_REF_UNREADABLE ref=%s why=%s" % (ref, r.stderr.strip().splitlines()[-1] if r.stderr.strip() else "git diff failed"))
        return set()
    out = set()
    for line in r.stdout.splitlines():
        parts = line.split("/")
        if len(parts) >= 3:
            out.add(os.path.join(ROOT, parts[0], parts[1], parts[2]))
    return out


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--write", metavar="TSV")
    ap.add_argument("--against", metavar="REF",
                    help="measure only the packets this tree changed against REF, so the check is a gate on new work "
                         "and not a verdict on the packets already here")
    args = ap.parse_args()
    if args.write:
        target = os.path.abspath(args.write)
        root = os.path.abspath(ROOT)
        if target == root or target.startswith(root + os.sep):
            print("PINS_CARRIAGE_WRITE_REFUSED target=%s - a row of this measurement is a transition index from a packet's "
                  "claimed path to the product tree the bytes came from, so the rows are written outside this public "
                  "repository (main, 2026-12-28 10:15). Write them to the private store; the public record carries the "
                  "counts." % args.write)
            return 2
    only = changed_packets(args.against) if args.against else None
    if args.against:
        print("PINS_CARRIAGE_SCOPE against=%s packets_changed=%d" % (args.against, len(only or ())))
    rows, bad = [], 0
    # A NUMBER CARRIES ITS UNIT AND ITS POPULATION (main, 2026-12-30 10:02): the debt line printed `packets=432` and
    # `claimed_missing=246` as if the two could be read as a pair, and they count a directory and a row. Every count
    # below is now named for the thing it counts, and the population each is drawn from is printed beside it.
    packet_dirs = 0
    packets_with_pins = 0
    pin_rows_population = 0
    contributors = {}
    for pkt in packets(only):
        packet_dirs += 1
        pins = os.path.join(pkt, "files", "pins.tsv")
        if not os.path.exists(pins):
            continue
        packets_with_pins += 1
        for n, L in enumerate(open(pins, encoding="utf-8", errors="replace").read().split("\n"), 1):
            f = L.split("\t")
            if len(f) < 2:
                continue
            shipped = f[1].strip()
            if not shipped.startswith("files/"):
                continue
            pin_rows_population += 1
            path = os.path.join(pkt, shipped)
            if os.path.exists(path):
                continue
            bad += 1
            rel = os.path.relpath(pkt, ROOT)
            contributors[rel] = contributors.get(rel, 0) + 1
            rows.append((rel, str(n), shipped, f[0].strip()))
            print("PINS_CLAIMS_MISSING_FILE packet=%s row=%d path=%s source=%s" % (rel, n, shipped, f[0].strip()))
    if args.write:
        with open(args.write, "w", encoding="utf-8") as fh:
            fh.write("packet\trow\tclaimed_path\tsource\n")
            for r in rows:
                fh.write("\t".join(r) + "\n")
    if args.against:
        print("PINS_CARRIAGE_NEW packets_changed=%d claimed_missing=%d verdict=%s exit=%d"
              % (len(only or ()), bad, "red" if bad else "green", 1 if bad else 0))
        return 1 if bad else 0
    # TWO QUESTIONS, TWO WORDS (main, 2026-12-28 16:23): the same counter answers "how much standing debt is there"
    # here and "does this push add any" under --against. One verdict name for both let a log reader take a debt reading
    # for a judgement. This mode is the debt reading, it is named for it, and the line carries the code it returns.
    top = sorted(contributors.items(), key=lambda kv: -kv[1])[:3]
    print("PINS_CARRIAGE_DEBT packet_dirs=%d manifest=%d pin_rows=%d pin_rows_population=%d packets_with_pins=%d "
          "packets_without_pins=%d contributors=%d exit=%d - pin_rows=%d of %d in %d packets, from %d packets that "
          "contribute them; largest three: %s. packet_dirs counts directories under packets/<dia>/<card>/ carrying a "
          "MANIFEST.tsv, manifest is that same set (the reader only yields a directory that has one), packets_with_pins "
          "counts those directories that also carry files/pins.tsv, and pin_rows counts rows whose shipped_file names a "
          "path under files/ that the packet does not carry. This is the STANDING DEBT reading, not a verdict on a push; "
          "the verdict on a push is PINS_CARRIAGE_NEW, which runs with --against"
          % (packet_dirs, packet_dirs, bad, pin_rows_population, packets_with_pins, packet_dirs - packets_with_pins,
             len(contributors), 1 if bad else 0, bad, pin_rows_population, packets_with_pins, len(contributors),
             ", ".join("%s %d" % (k, v) for k, v in top)))
    return 1 if bad else 0


if __name__ == "__main__":
    sys.exit(main())
