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

2026-12-31 (main, 10:03): this gate measured 246 missing rows and exited 1, and NO PUSH PATH CALLED IT. prepush ran
only tools/test-check-pins-carriage.py, its own proof, so the debt was red on a line nobody read and green on the path
that pushes. Wiring it in as it stands would have painted every push red and taught the next seat to reach for
--no-verify, so it is wired in WITH a ceiling: --ceiling reads a one-line baseline and the gate is RED only when
pin_rows rises above it, and OK when it is equal or below, printing the number and the baseline on every run so the
debt stays visible and a fall is never punished. The baseline may only FALL: --write-baseline lowers it and refuses to
raise it. The two arms are measured in tools/test-check-pins-carriage-ceiling.py.
"""
import argparse, os, subprocess, sys

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))


def packets(only=None, root=None):
    base = os.path.join(root or ROOT, "packets")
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


def read_baseline(path):
    """The one-line ceiling baseline: (pin_rows, None) or (None, why it cannot be read).

    One line, because a baseline with a history is a file nobody reads: the number it carries is the one a push is
    judged against, and who lowered it and when travels in the same line.
    """
    try:
        text = open(path, encoding="utf-8").read()
    except OSError as exc:
        return None, "baseline_absent=%s (%s)" % (path, exc.strerror or "unreadable")
    lines = [l for l in text.split("\n") if l.strip() and not l.strip().startswith("#")]
    if len(lines) != 1:
        return None, "baseline_lines=%d in %s (a baseline is one line)" % (len(lines), path)
    f = lines[0].split("\t")
    if len(f) < 2 or f[0].strip() != "pin_rows":
        return None, "baseline_shape=%s (the line must begin pin_rows<TAB><number>)" % path
    try:
        return int(f[1]), None
    except ValueError:
        return None, "baseline_not_a_number=%s value=%r" % (path, f[1])


def write_baseline(path, pin_rows, population, packets_with_pins, who):
    """Write the one line. Only called when the number FELL; the caller refuses a raise before reaching here."""
    stamp = subprocess.run(["date", "-Iseconds"], capture_output=True, text=True).stdout.strip()
    line = ("pin_rows\t%d\tpopulation=%d\tpackets_with_pins=%d\tset_at=%s\tset_by=%s\twhy=standing pins debt of the "
            "packets this tree carries; this number may only fall - check-pins-carriage.py --ceiling is red when "
            "pin_rows rises above it\n" % (pin_rows, population, packets_with_pins, stamp, who))
    with open(path, "w", encoding="utf-8") as fh:
        fh.write(line)
    return stamp


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--write", metavar="TSV")
    ap.add_argument("--against", metavar="REF",
                    help="measure only the packets this tree changed against REF, so the check is a gate on new work "
                         "and not a verdict on the packets already here")
    ap.add_argument("--ceiling", metavar="TSV",
                    help="judge the standing debt against the one-line baseline in TSV: RED when pin_rows rises above "
                         "it, OK when it is equal or below, and the number is printed either way")
    ap.add_argument("--write-baseline", metavar="TSV",
                    help="lower the baseline to today's pin_rows; refuses to raise it, because a baseline that can rise "
                         "is a number nobody decided on")
    ap.add_argument("--set-by", metavar="WHO", default="unrecorded",
                    help="who lowers the baseline, written into the file so the number carries its author")
    ap.add_argument("--root", metavar="DIR",
                    help="read this tree instead of the one this script lives in; for the gate's own proof only")
    args = ap.parse_args()
    if args.root and args.against:
        print("PINS_CARRIAGE_BAD_ARG --root and --against name two different trees; this gate does not guess which")
        return 2
    if args.write:
        target = os.path.abspath(args.write)
        root = os.path.abspath(ROOT)
        if target == root or target.startswith(root + os.sep):
            print("PINS_CARRIAGE_WRITE_REFUSED target=%s - a row of this measurement is a transition index from a packet's "
                  "claimed path to the product tree the bytes came from, so the rows are written outside this public "
                  "repository (main, 2026-12-28 10:15). Write them to the private store; the public record carries the "
                  "counts." % args.write)
            return 2
    root = os.path.abspath(args.root) if args.root else ROOT
    # A ceiling run and a baseline write answer one question about one number; printing 246 row lines into a push
    # would bury the verdict line that prepush reads. The rows stay available in the debt and --write modes.
    quiet = bool(args.ceiling or args.write_baseline)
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
    for pkt in packets(only, root):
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
            if not quiet:
                print("PINS_CLAIMS_MISSING_FILE packet=%s row=%d path=%s source=%s" % (rel, n, shipped, f[0].strip()))
    if args.write:
        with open(args.write, "w", encoding="utf-8") as fh:
            fh.write("packet\trow\tclaimed_path\tsource\n")
            for r in rows:
                fh.write("\t".join(r) + "\n")
    if args.ceiling or args.write_baseline:
        target = args.ceiling or args.write_baseline
        base, why = read_baseline(target)
        if args.write_baseline:
            if base is None:
                print("PINS_CARRIAGE_BASELINE_RED %s - a baseline that cannot be read is not lowered: the first one is "
                      "written by hand, so that a ceiling is never established by the run that is judged against it" % why)
                return 2
            if bad > base:
                print("PINS_CARRIAGE_BASELINE_RED pin_rows=%d baseline=%d growth=%d - a baseline may only fall; raising "
                      "it to today's number would forgive the growth the gate exists to refuse" % (bad, base, bad - base))
                return 2
            if bad == base:
                print("PINS_CARRIAGE_BASELINE_OK pin_rows=%d baseline=%d wrote=no population=%d packets_with_pins=%d - "
                      "the debt is level with the baseline, so there is nothing to lower" % (bad, base, pin_rows_population,
                                                                                           packets_with_pins))
                return 0
            stamp = write_baseline(target, bad, pin_rows_population, packets_with_pins, args.set_by)
            print("PINS_CARRIAGE_BASELINE_OK pin_rows=%d baseline_was=%d wrote=yes set_at=%s set_by=%s population=%d "
                  "packets_with_pins=%d - the debt fell, so the ceiling followed it down" % (bad, base, stamp, args.set_by,
                                                                                            pin_rows_population, packets_with_pins))
            return 0
        if base is None:
            print("PINS_CARRIAGE_CEILING_RED %s - the standing debt cannot be judged against a baseline that is not "
                  "there, and a run that judged nothing is not a pass" % why)
            return 1
        if bad > base:
            print("PINS_CARRIAGE_CEILING_RED pin_rows=%d baseline=%d growth=%d population=%d packets_with_pins=%d "
                  "contributors=%d - the standing pins debt rose above its baseline: %d / %d, baseline %d. Lower the "
                  "debt or lower the number with a reason, never raise the baseline" % (bad, base, bad - base,
                                                                                       pin_rows_population, packets_with_pins,
                                                                                       len(contributors), bad,
                                                                                       pin_rows_population, base))
            return 1
        print("PINS_CARRIAGE_CEILING_OK pin_rows=%d baseline=%d population=%d packets_with_pins=%d contributors=%d - "
              "the standing pins debt did not rise: %d / %d, baseline %d, room=%d. This line prints every run so the "
              "debt stays visible; the baseline may only fall" % (bad, base, pin_rows_population, packets_with_pins,
                                                                  len(contributors), bad, pin_rows_population, base,
                                                                  base - bad))
        return 0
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
