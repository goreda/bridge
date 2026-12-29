#!/usr/bin/env python3
"""Does a card show its claimed defect at the base it pins?

WHY THIS GATE EXISTS (2026-12-28, after `implement-expire-is-idempotent` was declined at its base):
That card passed every gate the desk had - shape, measured-at, headers, privacy, and its own five arms red on their
own checks - and the behaviour it claimed did not exist at the base it pinned. The lab measured `expire(now:)` twice at
the same instant and got 61 samples after each call, where the card's claim came from a revision that gave 61 -> 22.
Every gate asked whether the CARD was well formed. None asked whether the DEFECT was there. The card had inherited a
claim along with a line number from an older base, and the numbers were caught drifting while the bug was not.

WHAT THIS GATE CAN AND CANNOT DO. It has no compiler and it will not build a product tree, so it does not run the
reproduction. It does what a gate can do without becoming a lie: it refuses a card that claims a behaviour and names
neither a reproduction at its own base nor the base where the behaviour was actually observed, and it refuses a
reproduction that names a different commit than the card's base pin. When a reproduction is present and bound to the
base, the gate prints NOT_RUN with the steps and the base, so nobody reads "the gate passed" as "the defect is real".

WHAT A CARD MUST CARRY, either form:

  (a) files/reproduces.txt, whose first non-comment lines are
          base: <product> <sha>
          step: <one command or observation per line>
      (a `Reproduces:` block in the card text with the same two field names is read the same way), or

  (b) two labelled sentences in the card text, when the behaviour was observed at another base:
          observed-at: <product> <sha>
          persists-because: <one sentence saying why the same behaviour is believed to hold at the pinned base>
  (c) files/measured-at.txt, for a card cut BEFORE the work, whose claim is an absence at its base rather than a
      behaviour to reproduce: the file must name the base commit the card pins and carry at least one sha256 pin. A
      base and a pin are the whole of this form; without both the card is red. The accepted set is three spellings of
      one requirement - the base and the bytes - and not "any file that looks like a measurement" (main, 2026-12-29).

A red on a card whose DISPATCH status is closed (declined-at-base, withdrawn, superseded, retired, void, refused) is
printed as CARD_REPRODUCES_CLOSED_RED and counted in `closed_red` with its status named beside the number, and it does
not enter the exit code: the card cannot be judged again, and its record already lives in its DISPATCH row and in
RETURNS-1NS.md. A red on any other card - including a card with no DISPATCH row at all - enters the exit code.

A card that names its base as unreproducible is not judged here: it cannot bind a reproduction to a base it does not
name, and its own text already says so.

Usage: check-card-reproduces.py [PACKET_DIR ...]
       with no arguments, every packet under packets/ whose stamp is on or after CUT_SINCE is judged.
"""
import os
import re
import subprocess
import sys

CUT_SINCE = (2026, 12, 28)
BASE = re.compile(r"^\s*Base:\s*`?(?:goreda/)?([A-Za-z0-9_.-]+)?`?\s*(?:main at |main )?`?([0-9a-f]{7,40})`?", re.M)
BASE_UNREPRO = re.compile(r"^\s*Base:.*unreproducible", re.M | re.I)
REPRO_BASE = re.compile(r"^\s*base:\s*`?(?:goreda/)?([A-Za-z0-9_.-]+)?`?\s*(?:main at |main )?`?([0-9a-f]{7,40})`?\s*$", re.M)
STEP = re.compile(r"^\s*step:\s*(\S.*)$", re.M)
OBSERVED_AT = re.compile(r"^\s*observed-at:\s*`?(?:goreda/)?([A-Za-z0-9_.-]+)?`?\s*(?:main at |main )?`?([0-9a-f]{7,40})`?", re.M)
PERSISTS = re.compile(r"^\s*persists-because:\s*(\S.*)$", re.M)
SHA256_PIN = re.compile(r"\b[0-9a-f]{64}\b")
HEX_TOKEN = re.compile(r"\b[0-9a-f]{7,40}\b")
ABSENCE = re.compile(r"(?i)\babsent\b")


DISPATCH = os.path.join("docs", "DISPATCH.tsv")

# A card that can never be judged again keeps its verdict visible but out of the exit code. The record already carries
# it - its DISPATCH row and its line in RETURNS-1NS.md - so a reader who wants it still finds it; an rc held red forever
# on a closed item is not a gate, it is an alarm nobody can clear (main, 2026-12-29 09:45).
CLOSED = ("declined-at-base", "withdrawn", "superseded", "retired", "void", "refused")


def dispatch_status():
    """card -> status, read from docs/DISPATCH.tsv, or None when that file cannot be read here.

    Only a status this function actually read can excuse a red. No file means nothing is excused: the gate falls back
    to counting every red, which is the loud direction."""
    try:
        text = open(DISPATCH, encoding="utf-8", errors="replace").read()
    except OSError:
        return None
    lines = text.splitlines()
    if not lines:
        return None
    head = lines[0].split("\t")
    try:
        ci, si = head.index("card"), head.index("status")
    except ValueError:
        return None
    out = {}
    for line in lines[1:]:
        parts = line.split("\t")
        if len(parts) <= max(ci, si):
            continue
        card, status = parts[ci].strip(), parts[si].strip()
        if card:
            out[card] = status
    return out


def card_text(packet):
    out = []
    for name in sorted(os.listdir(packet)):
        p = os.path.join(packet, name)
        if os.path.isfile(p) and name.lower().endswith((".md", ".txt")):
            out.append(open(p, encoding="utf-8", errors="replace").read())
    return "\n".join(out)


def cut_date(packet):
    for part in packet.rstrip("/").split(os.sep):
        m = re.match(r"^dia-(\d{4})(\d{2})(\d{2})-", part)
        if m:
            return tuple(int(x) for x in m.groups())
    return None


def same_base(a, b):
    a, b = a.lower(), b.lower()
    n = min(len(a), len(b))
    return n >= 7 and a[:n] == b[:n]


def judge(packet):
    """(state, reason) for one packet: ok, red or not_run, with the sentence a reader needs."""
    text = card_text(packet)
    m = BASE.search(text)
    if not m:
        if BASE_UNREPRO.search(text):
            return "not_run", "the card names its base as unreproducible, so a reproduction cannot be bound to it"
        return "red", "the card names no base commit, so there is nothing to bind a reproduction to"
    product = (m.group(1) or "gorav").lower()
    base = m.group(2)
    pin = "%s %s" % (product, base)

    repro_path = os.path.join(packet, "files", "reproduces.txt")
    repro = open(repro_path, encoding="utf-8", errors="replace").read() if os.path.exists(repro_path) else text
    rb = REPRO_BASE.search(repro)
    steps = STEP.findall(repro)
    if rb:
        repro_base = "%s %s" % ((rb.group(1) or product).lower(), rb.group(2))
        if not same_base(rb.group(2), base):
            return "red", ("the reproduction is bound to %s and the card pins %s: a reproduction at another base is the "
                           "defect this gate exists for, not a formality" % (repro_base, pin))
        if not steps:
            return "red", "the reproduction names the base and carries no step: there is nothing to run"
        return "not_run", ("%d step(s) bound to %s, not executed here (this gate has no compiler): %s"
                           % (len(steps), pin, steps[0][:120]))

    ob = OBSERVED_AT.search(text)
    pe = PERSISTS.search(text)
    if ob and pe:
        return "not_run", ("observed at %s %s and the card says why it holds at %s: %s"
                           % ((ob.group(1) or product).lower(), ob.group(2), pin, pe.group(1)[:140]))
    if ob and not pe:
        return "red", ("the card names %s %s as where the behaviour was observed and says nothing about why it holds "
                       "at %s" % ((ob.group(1) or product).lower(), ob.group(2), pin))
    measured_path = os.path.join(packet, "files", "measured-at.txt")
    # Form (c) is for a card cut BEFORE the work, whose claim is an ABSENCE at its base. A measurement that only pins
    # line references is not that: `implement-expire-is-idempotent` carries one and still claims a behaviour, and
    # reading its measurement as a reproduction would move a declined card to not_run and erase why it was declined
    # (measured 2026-12-29: the first version of this branch did exactly that, on that card).
    if os.path.exists(measured_path) and ABSENCE.search(open(measured_path, encoding="utf-8", errors="replace").read()):
        mt = open(measured_path, encoding="utf-8", errors="replace").read()
        pins = SHA256_PIN.findall(mt)
        if not pins:
            return "red", ("files/measured-at.txt carries no sha256 pin, so it says what was looked at without saying "
                           "what was there: a base and a pin are the whole of this form")
        seen = HEX_TOKEN.findall(mt)
        if not [h for h in seen if same_base(h, base)]:
            if seen:
                return "red", ("files/measured-at.txt is measured at %s %s and the card pins %s: a measurement at "
                               "another base is the defect this gate exists for, not a formality"
                               % (product, seen[0], pin))
            return "red", ("files/measured-at.txt names no base commit, so the %d pin(s) in it cannot be bound to %s"
                           % (len(pins), pin))
        return "not_run", ("measured at %s with %d sha256 pin(s), recorded and not executed here: this form records "
                           "what was present and absent at the base, not a step this gate can run" % (pin, len(pins)))

    return "red", ("the card claims a behaviour, carries no reproduction bound to %s, and does not say at which base it "
                   "was observed (files/reproduces.txt, observed-at: plus persists-because:, or files/measured-at.txt "
                   "with the base and a sha256 pin)" % pin)


def discover():
    out = []
    root = "packets"
    if not os.path.isdir(root):
        return out
    for stamp in sorted(os.listdir(root)):
        d = os.path.join(root, stamp)
        if not os.path.isdir(d):
            continue
        cd = cut_date(d)
        if cd is None or cd < CUT_SINCE:
            continue
        for card in sorted(os.listdir(d)):
            if os.path.isdir(os.path.join(d, card)):
                out.append(os.path.join(d, card))
    return out


def main():
    bad = [a for a in sys.argv[1:] if a.startswith("--")]
    if bad:
        print("BAD_ARG check-card-reproduces.py: takes no flags, does not understand %s, so it did not run"
              % ", ".join(bad))
        return 2
    packets = sys.argv[1:] or discover()
    if not packets:
        print("CARD_REPRODUCES_NOTHING no packet in scope: no packet under packets/ carries a stamp on or after "
              "%04d-%02d-%02d" % CUT_SINCE)
        return 0
    statuses = dispatch_status()
    if statuses is None:
        print("CARD_REPRODUCES_CLOSED_UNKNOWN docs/DISPATCH.tsv is not readable from here, so no card can be shown "
              "closed and every red counts in the exit code")
    reds = not_runs = 0
    closed = {}
    for p in packets:
        card = os.path.basename(p.rstrip("/"))
        state, reason = judge(p)
        if state == "red":
            status = (statuses or {}).get(card, "")
            if status in CLOSED:
                closed[status] = closed.get(status, 0) + 1
                print("CARD_REPRODUCES_CLOSED_RED %s (status=%s, counted for the record, not in rc): %s"
                      % (card, status, reason))
                continue
            reds += 1
            print("CARD_REPRODUCES_RED %s: %s" % (card, reason))
        elif state == "not_run":
            not_runs += 1
            print("CARD_REPRODUCES_NOT_RUN %s: %s" % (card, reason))
        else:
            print("CARD_REPRODUCES_OK %s: %s" % (card, reason))
    n_closed = sum(closed.values())
    scope = ", ".join("%s=%d" % (k, closed[k]) for k in sorted(closed))
    closed_part = (" closed_red=%d (%s; counted for the record, not in rc)" % (n_closed, scope)) if n_closed else ""
    if len(packets) != reds + not_runs + n_closed:
        print("CARD_REPRODUCES_GAP cards=%d red=%d not_run=%d closed_red=%d do not add up, so this run cannot be read"
              % (len(packets), reds, not_runs, n_closed))
        return 2
    if reds:
        print("CARD_REPRODUCES_RED cards=%d red=%d not_run=%d%s" % (len(packets), reds, not_runs, closed_part))
        return 1
    print("CARD_REPRODUCES_OK cards=%d red=0 not_run=%d%s - not_run means the reproduction was named and bound to the "
          "base but NOT executed here: this gate never certifies that a claimed defect exists"
          % (len(packets), not_runs, closed_part))
    return 0


if __name__ == "__main__":
    sys.exit(main())
