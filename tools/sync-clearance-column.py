#!/usr/bin/env python3
"""Rule 9: the clearance cell is read from CLEARANCE.tsv, never typed.

A seat writing a DISPATCH row used to write the same sentence - "waits on clearance" - whatever the table said, so a
card that had been refused looked like a card that had not been asked. This tool fills the `clearance` column from the
table on every run: `cleared`, `refused`, `not-asked`. The three values come from the note's own first word, and a note
that only carries a previous order forward is not a verdict - it reads `not-asked`, because an authority borrowed from
a sentence is not a signature.

Run it with --check to compare without writing; it exits 1 when a cell disagrees with the table.

--ancestor answers a different question and reports two classes, never one number (2026-12-26). The first is a row whose
`clearance` says `cleared` and whose card has no clearance row at a ref that is an ancestor of the row's `packet_commit`:
that is a cell claiming a clearance this packet never got, and it is the shape that produced one row on 2026-12-23, where a
clearance given at one packet was carried into a row re-cut to another three minutes later. The second is a row whose
clearance sits at an ancestor ref and not at the row's own pin, with the card's own packet and return files byte-identical
between the two refs: the substance is covered and the key is stricter than it. Only the first class is a failure; the
second is a decision about the key, and reporting it as a failure would print the same rows every night until the output was
ignored. Loosening the key is that decision and not a patch, because a key that accepts an ancestor accepts a wrong one the day the
comparison is wrong. The obvious loosening - an ancestor ref whose card files did not change - is the wrong test, and the row
this mode was written for proves it: that clearance rested on a run wrapper, a receipt and a mutation script, none of which is a
card file, and the re-cut to the row's pin dropped all three, so a card-file comparison would have called the row covered. If the
key ever loosens, the test is whole-packet byte identity between the cleared ref and the pin, and even that stays a decision,
because a clearance's evidence can name a file that is not in the packet at all. On the night this was written, three cells were
unsupported claims: one was a real defect and is fixed, and two are rows the key is stricter than.
"""
import argparse
import csv
import io
import pathlib
import re
import sys
import clearance_state as cs  # noqa: E402  (tools/ is the script directory)

ROOT = pathlib.Path(__file__).resolve().parent.parent
DISPATCH = ROOT / "docs" / "DISPATCH.tsv"
CLEARANCE = ROOT / "docs" / "bridge" / "CLEARANCE.tsv"


def state_of(note, ref="", pins=frozenset()):
    head = note.strip().split(" ")[0].strip(":-,;").upper()
    low = note.lower()
    # A human row that says the clearance was granted again at the re-cut IS a clearance - but only when it names the
    # ref it granted (rule 45). A re-grant without a ref does not say which cut it covers, and the desk had to settle
    # one by date tonight, which is a fallback and not a rule.
    if cs.is_regrant(note):
        # A full ref is a shape; a clearance is a claim about one row's ref. Both tests live in
        # tools/clearance_state.py so this deriver and the re-grant check cannot answer differently again.
        return cs.regrant_state(ref, pins)
    if head == "CLEAR":
        return "cleared"
    if head.startswith(("HOLD", "REFUSE", "RED", "REJECT")):
        return "refused"
    return "not-asked"


def table():
    """{(card, cleared_ref): state}, latest row per pair.

    The key is the PAIR, not the card (2026-12-24). A clearance names the bytes it read in `cleared_ref`, and a cell
    derived from a row that cleared a different revision is not clearance for this revision. Joining on the card name
    alone made a refusal at an older pin read as a refusal of the current one, and - worse in the other direction - a
    card cleared at one pin read as cleared at every pin it was later re-cut to.
    """
    rows = list(csv.DictReader(open(CLEARANCE, encoding="utf-8"), delimiter="\t"))
    latest = {}
    for r in rows:
        card = (r.get("card") or "").strip()
        if not card:
            continue
        ref = (r.get("cleared_ref") or "").strip().lower()
        when = (r.get("cleared_at") or "").strip()
        key = (card, ref)
        if key not in latest or when > latest[key][0]:
            latest[key] = (when, state_of(r.get("note") or "", ref, PINS.get(card, frozenset())),
                           (r.get("note") or ""))
    return {k: (s, n) for k, (_w, s, n) in latest.items()}


# A row asks for clearance in more shapes than one: a qualifier can sit between the preposition and the word, and
# "awaits" is a different verb from "waits". The first version of this pattern missed both, and the sentence it missed
# was the one in the tree (2026-12-24). The five sentences it is tested against are in the tool's own test.
def pins_by_card():
    """Each card's LIVE packet pins from the dispatch table: what a re-grant has to match.

    The reduction is clearance_state.split_pins, so this deriver and the re-grant check cannot disagree about which
    pins count - the split that 1ns found on 2026-12-26 was exactly this set being wider than the row.
    """
    d = ROOT / "docs" / "DISPATCH.tsv"
    live, _dead = cs.split_pins(csv.DictReader(open(d, encoding="utf-8"), delimiter="\t"))
    return live


PINS = pins_by_card()

ASKING = re.compile(r"wait(?:s|ing)?\s+(?:on|for)\s+(?:\S+\s+){0,4}clearance"
                    r"|await(?:s|ing)?\s+(?:\S+\s+){0,4}clearance"
                    r"|asks?\s+for\s+(?:\S+\s+){0,4}clearance"
                    r"|pending\s+clearance|clearance\s+pending", re.I)


def card_files(card, ref):
    """The card's own files at a ref: path and blob, for the packet directory named for that card."""
    out = git("ls-tree", "-r", ref, "--", "packets").stdout.split("\n")
    want = "/" + card + "/"
    return {ln.split("\t")[1]: ln.split()[2] for ln in out if ln and want in ln}


def state_for(state, card, pin):
    """The state a row carries: a clearance binds at the pin it read, and it carries to a re-cut when the card's own
    files are byte-identical at the new pin.

    Measured on 2026-12-26: two cards were cleared, then re-cut (and one had product bytes purged from its packet), so
    the pin moved and this function answered `not-asked` about a card whose clearance record was still true and whose
    card text was unchanged. Two seats then read the same row two ways - the cell said cleared, this derivation said
    not-asked - and a reader had no way to tell which to believe. The rule is now one rule in one place: the clearance
    carries when the bytes it read are the bytes at the pin.
    """
    pin = (pin or "").strip().lower()
    # Exact equality, not a prefix: a clearance is given for one ref, and a shortened or lengthened form is a
    # different claim (rule 45). The dispatch gate has always compared exactly; this one matched by prefix, which is
    # how two seats came to read one row two ways.
    hits = [(ref, s) for (c, ref), (s, _n) in state.items() if c == card and ref and pin and ref == pin]
    if hits:
        return hits[0][1]
    return "not-asked"


def git(*args):
    import subprocess
    return subprocess.run(["git"] + list(args), cwd=str(ROOT), capture_output=True, text=True)


def ancestor_report(state, rows, head):
    """Two classes, never one number: a row to fix, and a row the key is stricter than."""
    if "clearance" not in head or "packet_commit" not in head:
        print("CLEARANCE_ANCESTOR_UNKNOWN the table has no clearance or packet_commit column")
        return 1
    col, card_i, pin_i = head.index("clearance"), head.index("card"), head.index("packet_commit")
    refs = {}
    for (card, ref), _st in state.items():
        if ref:
            refs.setdefault(card, []).append(ref)
    # The row's clearance is what its NEWEST clearance row says. Reading every historical value let a card that once
    # cleared a real ref count as resolved even after its newest row replaced that ref with a label (in2-222, 2026-12-26).
    latest, latest_at = {}, {}
    for r in csv.DictReader(open(CLEARANCE, encoding="utf-8"), delimiter="\t"):
        card = (r.get("card") or "").strip()
        ref = (r.get("cleared_ref") or "").strip().lower()
        when = (r.get("cleared_at") or "").strip()
        if card and ref and when >= latest_at.get(card, ""):
            latest[card], latest_at[card] = ref, when
    fix, key, cleared = [], [], 0
    unver_rows = []
    outcome = {}            # row index -> one of resolved / fix / unverifiable; one row, one outcome
    hexref = re.compile(r'^[0-9a-f]{7,40}$')
    place = re.compile(r'recorded\s+(?:in|at|on|elsewhere:?)\s+(\S.*)$', re.I)
    for idx, r in enumerate(rows[1:]):
        if len(r) <= max(col, card_i, pin_i):
            continue
        if (r[col] or "").strip() != "cleared":
            continue
        cleared += 1
        card, pin = r[card_i].strip(), r[pin_i].strip().lower()
        card_refs = refs.get(card, [])
        if [x for x in card_refs if pin and (x.startswith(pin) or pin.startswith(x))]:  # prefix-ok: the ancestor/key path compares card refs for ancestry, not the clearance ref for equality
            outcome[idx] = "resolved"
            continue
        anc, why_unver = [], []
        for ref in card_refs:
            if hexref.match(ref):
                got = git("merge-base", "--is-ancestor", ref, pin)
                if got.returncode == 0:
                    anc.append(ref)
                elif got.returncode not in (0, 1):
                    why_unver.append((ref, (got.stderr or "git could not answer").strip().splitlines()[:1]))
                else:
                    outcome[idx] = "fix"
                continue
            m = place.search(ref)
            if not (m and m.group(1).strip()):
                why_unver.append((ref, ["neither a ref nor a label naming where the record lives"]))
        if anc:
            outcome[idx] = "resolved"
            ref = anc[0]
            same = git("diff", "--name-only", ref, pin, "--", "packets/*/" + card, "returns/" + card)
            if same.returncode != 0:
                outcome[idx] = "unverifiable"
                unver_rows.append((card, pin, ref, (same.stderr or "git could not diff").strip().splitlines()[:1]))
                continue
            key.append((card, pin, ref, "yes" if not same.stdout.strip() else "no"))
        elif outcome.get(idx) != "fix" and why_unver:
            outcome[idx] = "unverifiable"
            unver_rows.append((card, pin, why_unver[0][0], why_unver[0][1]))
        elif outcome.get(idx) != "fix" and not card_refs:
            outcome[idx] = "fix"
        if outcome.get(idx) == "fix":
            fix.append((card, pin))
    resolved = sum(1 for v in outcome.values() if v == "resolved")
    fix_rows = sorted({(c, p) for c, p in fix})
    unver_keys = sorted({(c, p) for c, p, _r, _w in unver_rows})
    for card, pin in fix_rows:
        print("CLEARANCE_ANCESTOR_FIX %s pin=%s no cleared_ref is an ancestor of the pin - the cell claims a clearance this packet never got" % (card, pin[:9]))
    for card, pin, ref, same in key:
        print("CLEARANCE_ANCESTOR_KEY %s pin=%s cleared_ref=%s card_files_identical=%s - the card's own files are unchanged between the refs, which is not proof the clearance's evidence survived; the row is a decision about the key and not a defect" % (card, pin[:9], ref[:9], same))
    # The label case is counted per CARD, not per row: a value that is not a ref and names where the record lives is a
    # property of the card's newest clearance row, and one card can sit behind several DISPATCH rows. Counted apart from
    # the row counts so the two units are never added together.
    labels = []
    for card, ref in sorted(latest.items()):
        if hexref.match(ref):
            continue
        m = place.search(ref)
        labels.append((card, ref, m.group(1).strip().rstrip('.') if m and m.group(1).strip() else None))
    for card, ref, where in labels:
        if where:
            print("CLEARANCE_ANCESTOR_RECORDED %s newest_cleared_ref=%r record_at=%s - the value is not a ref and says where the clearance record lives; the claim is carried by that record, not by this tree" % (card, ref, where))
        else:
            print("CLEARANCE_ANCESTOR_UNVERIFIABLE %s newest_cleared_ref=%r - the value is not a ref and does not say where the record lives, so the clearance claim cannot be checked" % (card, ref))
    for card, pin, ref, why in unver_rows:
        print("CLEARANCE_ANCESTOR_UNVERIFIABLE_ROW %s pin=%s value=%r %s - the clearance claim cannot be checked" % (card, pin[:9], ref, why))
    # A summary whose parts do not add up to its whole is not printed as a result. This line was wrong before the check
    # existed: it printed rows_cleared=57 resolved=57 fix=0 key=2, and a reader who added the parts got 59.
    parts = resolved + len(fix_rows) + len(unver_keys)
    if parts != cleared:
        print("CLEARANCE_ANCESTOR_ARITHMETIC_RED rows_cleared=%d parts_sum=%d resolved=%d fix=%d unverifiable_rows=%d - the parts do not add up to the whole, so no result line is printed" % (cleared, parts, resolved, len(fix_rows), len(unver_keys)))
        return 1
    print("CLEARANCE_ANCESTOR rows_cleared=%d = resolved=%d (of which key=%d) + fix=%d + unverifiable_rows=%d | cards_with_label=%d (label_names_a_record=%d, label_says_nothing=%d) - two units: rows for the first four counts, cards for the label counts" % (cleared, resolved, len(key), len(fix_rows), len(unver_keys), len(labels), len([x for x in labels if x[2]]), len([x for x in labels if not x[2]])))
    return 1 if (fix_rows or unver_keys or [x for x in labels if not x[2]]) else 0


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--check", action="store_true")
    ap.add_argument("--ancestor", action="store_true", help="report cleared rows whose clearance is not at their pin, in two classes")
    a = ap.parse_args()
    state = table()
    rows = list(csv.reader(open(DISPATCH, encoding="utf-8", newline=""), delimiter="\t"))
    head = rows[0]
    if a.ancestor:
        return ancestor_report(state, rows, head)
    if "clearance" not in head:
        head.append("clearance")
        for r in rows[1:]:
            r.append("")
    col = head.index("clearance")
    card_i = head.index("card")
    pin_i = head.index("packet_commit") if "packet_commit" in head else -1
    status_i = head.index("status") if "status" in head else -1
    bad = 0
    if a.check and not state:
        # An empty table is not a clean table: it is a table nobody read, or one that was deleted. Every cell derived
        # from it reads not-asked, which is indistinguishable from a card nobody looked at (2026-12-24).
        print("CLEARANCE_TABLE_EMPTY %s has no clearance row; every cell derived from it would read not-asked"
              % CLEARANCE.relative_to(ROOT))
        print("CLEARANCE_COLUMN rows=%d mismatches=0 table=empty" % (len(rows) - 1))
        return 1
    for r in rows[1:]:
        card = r[card_i].strip()
        # A row whose status says it no longer sends its cut is history: a clearance at its pin is a fact about a
        # cut nobody sends, and crediting it here made a superseded row read `cleared` (measured 2026-12-26).
        if status_i >= 0 and r[status_i].strip() in cs.DEAD_STATUS:
            continue
        pin = r[pin_i].strip() if pin_i >= 0 else ""
        want = state_for(state, card, pin)
        if a.check:
            if (r[col].strip() or "not-asked") != want:
                print("CLEARANCE_CELL %s cell=%s table=%s pin=%s" % (card, r[col] or "not-asked", want, pin[:9]))
                bad += 1
            # A refused cell beside a sentence that still asks for clearance is the row disagreeing with itself.
            if want == "refused" and status_i >= 0 and ASKING.search(r[status_i] or ""):
                print("CLEARANCE_CONTRADICTION %s: refused at %s, and the row still asks for clearance"
                      % (card, pin[:9] or "its pin"))
                bad += 1
        else:
            r[col] = want
    if a.check:
        print("CLEARANCE_COLUMN rows=%d mismatches=%d" % (len(rows) - 1, bad))
        return 1 if bad else 0
    original = open(DISPATCH, encoding="utf-8").read().split("\n")
    buf = io.StringIO()
    w = csv.writer(buf, delimiter="\t", lineterminator="\n")
    w.writerows(rows)
    written = buf.getvalue().split("\n")
    # A row whose clearance changes is a row whose line changes, and a legacy cell on that line loses the binding
    # the column gate knows. The writer normalizes it (or moves the binding) before the file lands.
    written, legacy = cs.carry_legacy(original, written)
    with open(DISPATCH, "w", encoding="utf-8", newline="") as f:
        f.write("\n".join(written))
    print(cs.legacy_report("CLEARANCE_WRITE", legacy))
    counts = {}
    for r in rows[1:]:
        counts[r[col]] = counts.get(r[col], 0) + 1
    print("CLEARANCE_COLUMN_WRITTEN rows=%d %s" % (len(rows) - 1, " ".join("%s=%d" % kv for kv in sorted(counts.items()))))
    return 0


if __name__ == "__main__":
    sys.exit(main())
