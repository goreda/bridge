#!/usr/bin/env python3
"""A card is not cut without its acceptance, or without the moment its acceptance will be written.

Main, 2026-12-27 11:17: "sayi her kart kesildiginde bir artiyorsa, onu tur satirinda gormek borcu KAYDEDER, kapatmaz."
Measured the same hour: `acceptance = unrecorded` read 836 at 693efad93, 838 at c9e451aa6 and 839 at 250ff353d - it
grows by one every time a card is cut with nothing written, and only falls when a card's acceptance is recorded. A
count that grows with the desk's own work is not a backlog to watch; it is a rule the cut does not enforce.

So the cut enforces it. A newly cut packet carries one of:

  an acceptance section   a heading in TASK.md or SPEC.md that states what decides the card - acceptance,
                          definition of done, done means, done when, acceptance criterion
  acceptance due          a line saying when the acceptance will be written, in the form
                          `acceptance due: <event>` - for the card whose criterion genuinely cannot be known at cut
                          time. The record is born at the start of the work either way: a criterion now, or the
                          moment it will be written, named.

Nothing else is accepted, because "we will know it when we see it" is what produced 839 rows with the field empty.

Scope: the packets this push adds or changes (`--changed`), or every packet older than the rule with `--all`, which
the baseline excuses - a card cut before today is counted, not refused, the way every other rule here treats history.

Usage: check-card-acceptance.py [--changed|--all] [packet ...]
Exit 0 green, 1 red.
"""
import pathlib
import re
import subprocess
import sys

ROOT = pathlib.Path(__file__).resolve().parent.parent
BASELINE = ROOT / "tools" / "card-acceptance-baseline.txt"
ACCEPT_HEAD = re.compile(r"^#+\s*(acceptance|definition of done|done means|done when|acceptance criterion)\b", re.I)
DUE = re.compile(r"^\s*acceptance due:\s*\S", re.I)
# WHEN THE RULE STARTED, and why the question needs a date at all (main, 2026-12-29): `--changed` asks "was this card
# cut without its acceptance", and it answered it from `git diff` against the merge base - so adding a MANIFEST.tsv to
# three cards cut on 10 December made them look like three new cuts, and prepush refused a commit that cut nothing.
# The cut date is a property of the CARD, not of the diff: it is the date in its packet directory's own name
# (`packets/dia-20261210-1425/in2-185`). A card cut before this date is history and is excused BY NAME; a card cut on
# or after it is asked. The ledger's `dispatched_at` cannot be the only source: 17 rows carry it empty today.
# NOTE ON THE THRESHOLD'S SOURCE (main, 2026-12-29): this is the BATCH date, not the card's own cut date - a batch
# directory is cut once and the cards in it are dispatched over the following days. It is still the right source for a
# threshold, because the 27 December line does not move by a day or two; it is not the right source for a claim about
# when one card was cut, and nothing here makes that claim.
CUT_RULE_FROM = "2026-12-27"
CUT_DATE = re.compile(r"^dia-(\d{4})(\d{2})(\d{2})-")


def cut_date(packet):
    """The card's own cut date, from its packet directory name, as YYYY-MM-DD, or '' when the name carries none."""
    for part in reversed(packet.parts):
        m = CUT_DATE.match(part)
        if m:
            return "%s-%s-%s" % m.groups()
    return ""


def baseline():
    if not BASELINE.is_file():
        return set()
    return {l.strip() for l in BASELINE.read_text(encoding="utf-8").splitlines() if l.strip() and not l.startswith("#")}


def verdict(packet):
    """(ok, why). A packet carries an acceptance section, or a named moment for one."""
    for name in ("TASK.md", "SPEC.md"):
        f = packet / name
        if not f.is_file():
            continue
        text = f.read_text(errors="replace")
        if any(ACCEPT_HEAD.match(l.strip()) for l in text.splitlines()):
            return True, "an acceptance section in %s" % name
        if any(DUE.match(l) for l in text.splitlines()):
            return True, "an acceptance due line in %s" % name
    return False, "no acceptance section and no acceptance due line in TASK.md or SPEC.md"


def changed_packets():
    base = subprocess.run(["git", "merge-base", "HEAD", "origin/main"], capture_output=True, text=True, cwd=str(ROOT))
    if base.returncode != 0:
        return None
    r = subprocess.run(["git", "diff", "--name-status", "%s...HEAD" % base.stdout.strip(), "--", "packets/"],
                       capture_output=True, text=True, cwd=str(ROOT))
    if r.returncode != 0:
        return None
    out = set()
    for line in r.stdout.split("\n"):
        if not line.strip():
            continue
        parts = line.split("\t")
        if parts[0].startswith("D"):
            continue
        path = pathlib.PurePosixPath(parts[-1])
        if len(path.parts) >= 3:
            # packets/<cut date>/<card>/... - the CARD is the third part, and the first version of this read the cut
            # date as the packet, so every changed card came back with no acceptance section by construction.
            out.add(ROOT / path.parts[0] / path.parts[1] / path.parts[2])
    return sorted(out)


def dispatch_rows():
    """card -> the newest DISPATCH row (a dict), so a caller can read the acceptance cell AND dispatched_at."""
    out = {}
    f = ROOT / "docs" / "DISPATCH.tsv"
    if not f.is_file():
        return out
    head = None
    for line in f.read_text(errors="replace").splitlines():
        cells = line.split("\t")
        if head is None:
            head = cells
            continue
        if len(cells) >= len(head):
            row = dict(zip(head, cells))
            out[row.get("card", "").strip()] = row
    return out


def dispatch_acceptance():
    """card -> the acceptance cell of its newest DISPATCH row."""
    return {k: (v.get("acceptance", "") or "").strip() for k, v in dispatch_rows().items()}


def main(argv):
    base = baseline()
    if "--all" in argv:
        packets = sorted({p.parent for p in (ROOT / "packets").glob("*/*/TASK.md")} |
                         {p.parent for p in (ROOT / "packets").glob("*/*/SPEC.md")})
    elif "--changed" in argv:
        packets = changed_packets()
        if packets is None:
            print("CARD_ACCEPTANCE_NOT_RUN the base could not be resolved, so nothing was measured")
            return 3
    else:
        packets = [pathlib.Path(a) for a in argv if not a.startswith("--")]
        if not packets:
            print("CARD_ACCEPTANCE_NOT_RUN no packet named and neither --changed nor --all given")
            return 3
    bad = exempt = ok = 0
    rows = dispatch_rows()
    divergence = 0
    for p in packets:
        # A packet named on the command line may live outside this tree (a test fixture): read it where it is, and
        # only use the tree-relative form for the baseline and for the output.
        path = p if p.is_absolute() else (ROOT / p)
        try:
            rel = str(path.relative_to(ROOT))
        except ValueError:
            rel = str(path)
        if not path.is_dir():
            continue
        cut = cut_date(path)
        # A card cut before the rule is HISTORY, and it is excused BY NAME rather than silently: the date lives in the
        # packet directory's own name, so adding a MANIFEST.tsv to a card cut on 10 December cannot make it a new cut.
        # A card whose directory carries no date cannot claim history, so it is asked.
        old_card = bool(cut) and cut < CUT_RULE_FROM
        # Two dates that both exist and disagree are their own finding: a date in two places does not confirm the other
        # unless someone reads both. Measured 2026-12-29: 999 cards carry both, and 292 disagree (mostly by a day or
        # two, because a batch directory is cut once and its cards dispatched over the following days) - so this is
        # printed for the cards in scope and never made a red on its own.
        if cut and not old_card:
            _row = rows.get(path.name, {})
            _at = (_row.get("dispatched_at", "") or "").strip()[:10]
            if _at and _at != cut:
                # COUNTED, not printed row by row (main, 2026-12-29): measured 292 of 999 cards disagree, almost all by
                # a day or two, because a batch directory is cut once and its cards are dispatched over the days after.
                # That is the normal shape of a batch, not an anomaly - 292 lines nobody acts on would bury the ones
                # somebody must. The name says what is compared: the batch's date, not the card's own cut date.
                divergence += 1
        good, why = verdict(path)
        if good:
            # A written criterion in the packet is half the record; the ledger's cell is the other half, and it was
            # the empty one that made the count grow: two cards with an acceptance section were cut the same day and
            # both left the column at `unrecorded`.
            card = path.name
            cell = dispatch_acceptance().get(card, "")
            if "--changed" in argv and (not cell or cell == "unrecorded"):
                # The ledger cell is judged only in --changed scope, and there the card's own cut date decides: the
                # section is there and the cell was never filled, which for a card cut before the rule is history. It
                # is excused BY NAME rather than silently, the same way the missing-verdict class is excused below.
                if old_card:
                    exempt += 1
                    print("CARD_ACCEPTANCE_BASELINED_BY_DATE %s: cut %s, before %s when the rule came in; the dispatch "
                          "acceptance cell is %r" % (rel, cut, CUT_RULE_FROM, cell))
                    continue
                bad += 1
                print("CARD_ACCEPTANCE_MISSING %s: the packet carries an acceptance section and the dispatch row's "
                      "acceptance cell is %r - the ledger is where a reader looks, so the cut writes it" % (rel, cell))
                continue
            ok += 1
            continue
        if old_card:
            exempt += 1
            print("CARD_ACCEPTANCE_BASELINED_BY_DATE %s: cut %s, before %s when the rule came in; %s"
                  % (rel, cut, CUT_RULE_FROM, why))
            continue
        if rel in base:
            exempt += 1
            continue
        bad += 1
        print("CARD_ACCEPTANCE_MISSING %s: %s" % (rel, why))
    checked = ok + exempt + bad
    # 2026-12-29 (main): this gate reads packets/, and a push that changes only the ledger hands it an empty scope.
    # It used to answer `checked=0 ... OK`, and a zero printed on the OK line reads as a pass over a question nobody
    # asked. Zero is its own outcome, and it names where this gate looks: a reader can then see that the DISPATCH
    # acceptance column is judged by tools/dispatch-status.py --acceptance, not here.
    if checked == 0:
        print("CARD_ACCEPTANCE_NOTHING_TO_MEASURE scope=packets/ checked=0 not-this-column: "
              "no packet in scope; the ledger's acceptance column is judged by dispatch-status.py --acceptance")
        return 0
    print("card_acceptance checked=%d ok=%d baselined=%d missing=%d batch_vs_dispatch=%d"
          % (checked, ok, exempt, bad, divergence))
    print("CARD_ACCEPTANCE_%s checked=%d ok=%d baselined=%d missing=%d batch_vs_dispatch=%d"
          % ("OK" if not bad else "RED", checked, ok, exempt, bad, divergence))
    return 0 if not bad else 1


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
