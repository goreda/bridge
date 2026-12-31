#!/usr/bin/env python3
"""check-dispatch-pins.py - a pin the repository cannot resolve is red.

The ledger pins commits in three columns - `packet_commit` and `superseded_packet_commit` of `docs/DISPATCH.tsv`,
`cleared_ref` of `docs/bridge/CLEARANCE.tsv` - and every gate that compares them reads them as commits. Nothing
checked that the objects exist. On 2026-12-25 a row pinned `439043a50b2e...` and `git cat-file -t` answered
`not our ref`, while every gate was green: `unbound-pin=0` measured that a pin was bound to a row, never that
the pin resolved. This gate measures the second thing.

Findings, one line each, and the exit is non-zero if there is any:

    PIN_UNRESOLVED <file> <card> <pin>    the repository does not hold this object
    PIN_NOT_A_COMMIT <file> <card> <pin>  the object exists and is not a commit - a blob is not a pin
    PIN_MALFORMED <file> <card> <cell>    a pin column holds a value that is not 40 hex and is not empty or `-`

A ledger whose every value resolves prints one line and exits zero:

    DISPATCH_PINS_OK rows=<n> resolved=<n> resolved_scope=pin-cells distinct_resolved=<n> objects=this-clone

The object set is printed before the findings, because `resolved` means nothing in a clone nobody fetched: a value
absent from origin's refs is missing from the repository, not from the clone.

Scope, in the gate's own words: every 40-hex value in the two ledgers wherever it sits, plus every value in the
three pin columns, resolved against the objects this clone holds after a full fetch. A pin in a column that is
not one of the three named ones is still read - the 2026-12-25 defect sat in a column a narrower reader skipped.

Not resolved, and said here rather than implied: whether a pin that resolves is the *right* pin. A commit can
exist and be the wrong one; the clearance ref and the packet's own MANIFEST remain the checks for that. A branch
or tag name in a pin cell is not resolved either - it is reported as PIN_MALFORMED, because the ledger's cells
are shas by convention and a ref name there is a different defect with its own finding.

Usage: python3 tools/check-dispatch-pins.py [--dispatch PATH] [--clearance PATH] [--repo ROOT]
"""
import os
import re
import subprocess
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
REPO = os.path.dirname(HERE)
HEX40 = re.compile(r"^[0-9a-f]{40}$")
PIN_COLUMNS = ("packet_commit", "superseded_packet_commit", "cleared_ref")
# 2026-12-29 (main 14:16): a pin is bare forty hex and does not say which tree resolves it, so no seat could
# resolve 248 of them - the class was a fact about the object set, read as a verdict on the ledger. `pin_tree`
# names the tree per row: a repository, or `unrecorded` when the row never recorded one. There is no third form
# and no blank: an empty cell would read as "no tree needed", which is the claim this column exists to refuse.
PIN_TREE_COLUMN = "pin_tree"
SELF_TREE = "goreda/bridge"
# goreda/instinct joined the list on 2026-12-30, the night a card's base WAS a commit in it: 218v2 is cut against a
# commit in that repository whose vendored root is the gor delivery tree, and the row could not name a real tree
# without being refused. This does not relax a refusal - an unknown tree still gets PIN_TREE_UNKNOWN, and a pin in a
# tree this object set does not hold is still not searched here and is still not counted as debt.
PIN_TREES = ("goreda/bridge", "goreda/gor", "goreda/gorav", "goreda/instinct", "unrecorded")

# --- ledger debt, first landing and shrink-only (r10) -----------------------
DEBT_REL = "tools/dispatch-pins-unresolved-debt.tsv"
DISPATCH_REL = "docs/DISPATCH.tsv"
CLASSES = ("absent_from_origin", "present_at_origin_unrefed", "not_a_pin",
           # legacy names, kept so a file written before 2026-12-29 14:37 still parses instead of being rejected
           "absent_from_this_object_set", "unreachable_from_examined_refs", "unrecorded")
# 2026-12-29 (main 14:37): two classes, because the two numbers move in opposite directions.
#   absent_from_origin          the DEBT. GitHub answers `not our ref` and no ref carries it. May not grow.
#   present_at_origin_unrefed   a RISK. The object is served by sha today and no ref carries it, so a gc makes it
#                               absent. May not shrink - a shrink is a pin that moved into the debt.
# 2026-12-29 (main 14:21): `unrecorded` is a class the debt file may carry. A pin whose row never recorded a tree
# is not absent from this object set - it was never looked for - so recording it under `absent_from_this_object_set`
# would put a measured class on an unmeasured pin. It stays in the population, under its own name, so the count is
# shrink-only and visible instead of silently dropped.
COORD = re.compile(r"/|\.swift$|\.[A-Za-z0-9]+:\d+")
LANDING_FIELDS = ("landing_commit", "landing_verified", "verified_at", "baseline")
BASELINE_MARK = "baseline_established"
RESOLUTION_FIELDS = ("pin", "resolution_commit", "resolution_ref")


KNOWN_ARGS = ("--shape-only", "--write-debt", "--repo", "--dispatch", "--clearance", "--debt", "--trusted-ref", "--trusted-ref-name",
              "--trusted-ref-label", "--landing-card", "--previous-card", "--resolutions", "--examined-ref",
              "--rows-out", "--audit-ref")


def arg(name, default):
    if name in sys.argv:
        i = sys.argv.index(name)
        if i + 1 >= len(sys.argv):
            return default
        return sys.argv[i + 1]
    return default


def unknown_args(argv):
    """Rule 17: an argument this gate does not understand is refused, never interpreted and never ignored.

    Measured 2026-12-27: the candidate gate ran normally under `--bogus`, where check-card-shape.py in the same
    repository prints BAD_ARG and does not run. A gate that answers a question nobody asked is worse than one that
    stops, because its green is read as an answer."""
    bad = []
    i = 1
    while i < len(argv):
        a = argv[i]
        if a in KNOWN_ARGS:
            i += 2
            continue
        bad.append(a)
        i += 1
    return bad


REPO = os.path.abspath(arg("--repo", REPO))
DISPATCH = arg("--dispatch", os.path.join(REPO, "docs", "DISPATCH.tsv"))
CLEARANCE = arg("--clearance", os.path.join(REPO, "docs", "bridge", "CLEARANCE.tsv"))


def read_ledger(path):
    """(header, rows, basename) - the two files are tab-separated with a header row."""
    if not os.path.isfile(path):
        return [], [], os.path.basename(path)
    text = open(path, encoding="utf-8", errors="replace").read().rstrip("\n")
    if not text:
        return [], [], os.path.basename(path)
    rows = [line.split("\t") for line in text.split("\n")]
    return rows[0], rows[1:], os.path.basename(path)


PENDING = []


def cells(header, rows, path):
    """Every pin this ledger carries, as (file, card, value, is_pin_column).

    Both halves matter. A 40-hex value anywhere is a pin and must resolve; a value in a pin column that is not
    40 hex is a malformed pin and must be named, not skipped.
    """
    base = os.path.basename(path)
    if not header:
        return []
    card_i = header.index("card") if "card" in header else 0
    pin_i = [header.index(c) for c in PIN_COLUMNS if c in header]
    tree_i = header.index(PIN_TREE_COLUMN) if PIN_TREE_COLUMN in header else None
    out = []
    for r in rows:
        if not any(c.strip() for c in r):
            continue
        card = r[card_i].strip() if len(r) > card_i else ""
        # A ledger written before the column existed reads as `unrecorded`: the row never said which tree, and
        # guessing one is the fault the column is for. A blank cell reads the same way, and is named by the gate.
        # No column at all is a ledger written before the column existed: it reads `unrecorded`. A column that
        # exists and holds a BLANK cell is a row that should have declared a tree and did not, so the blank is
        # carried up as "" and named by the gate - a blank that quietly became `unrecorded` would hide the defect
        # the column exists to make visible.
        tree = r[tree_i].strip() if tree_i is not None and len(r) > tree_i else "unrecorded"
        for i, cell in enumerate(r):
            v = cell.strip()
            if HEX40.match(v):
                out.append((base, card, v, True, tree))
        for i in pin_i:
            v = r[i].strip() if len(r) > i else ""
            if v and v != "-" and not HEX40.match(v):
                # `pending:<reason>` is a first-class value: the cell says a value is owed and names why.
                # A bare `pending:` is the blank cell wearing a word, so it stays malformed.
                if re.match(r'^packet=[0-9a-f]{40} unnamed$', v):
                    PENDING.append((card, v))
                    continue
                # `no-packet:<reason>` (main, 2026-12-31 11:29): the card has no directory under packets/ at all,
                # so no commit could ever name it. It is a declared absence with a reason, the same family as
                # `pending:`, and a bare `no-packet:` with no reason is still malformed.
                if v.startswith("no-packet:"):
                    if v[len("no-packet:"):].strip():
                        PENDING.append((card, v))
                        continue
                if v.startswith("packet=none"):
                    if v[len("packet=none"):].replace("reason=", "").strip():
                        PENDING.append((card, v))
                        continue
                if v.startswith("pending:"):
                    reason = v[len("pending:"):].strip()
                    if reason:
                        PENDING.append((card, v))
                        continue
                out.append((base, card, v, False, tree))
    return out


def kind_of(pin):
    """`git cat-file -t`, or '' when the repository does not hold the object."""
    r = subprocess.run(["git", "cat-file", "-t", pin], cwd=REPO, capture_output=True, text=True)
    return r.stdout.strip() if r.returncode == 0 else ""


def object_set():
    """The refs the object set was taken from, so a reader knows which answer they are reading."""
    r = subprocess.run(["git", "for-each-ref", "--format=%(refname)", "refs/remotes/origin", "refs/tags"],
                       cwd=REPO, capture_output=True, text=True)
    refs = [line for line in r.stdout.split("\n") if line.strip()]
    return len(refs), refs

def read_debt_text(text):
    """(pairs, refusals) - the published debt file validated on the way in: pin, class, count."""
    pairs, bad = {}, []
    for n, line in enumerate(text.split("\n"), 1):
        if not line.strip() or line.startswith("#"):
            continue
        parts = line.rstrip("\r").split("\t")
        if parts[0].strip() == "pin":
            continue
        if len(parts) != 3:
            bad.append("DEBT_ROW_SHAPE line=%d columns=%d - a debt row carries pin, class and count and nothing else"
                       % (n, len(parts)))
            continue
        pin, cls, count = (p.strip() for p in parts)
        if cls not in CLASSES:
            bad.append("DEBT_CLASS_UNMEASURED line=%d class=%s - a class that was not measured is not a class"
                       % (n, cls))
            continue
        if any(COORD.search(c) for c in (pin, cls, count)):
            bad.append("DEBT_CARRIES_COORDINATE line=%d - the published file may not carry a product path, a file "
                       "name or a line number" % n)
            continue
        if not count.isdigit():
            bad.append("DEBT_COUNT_UNMEASURED line=%d count=%r - a count that is not a number is not a count"
                       % (n, count))
            continue
        pairs[(pin, cls)] = pairs.get((pin, cls), 0) + int(count)
    return pairs, bad


def stated_baseline(path):
    """(absent, unrefed) from the `# baseline` line, or None. A shrink-only rule that looks at the previous commit
    cannot see stepwise growth: every step looks clean against its own parent, and a ledger that goes from 218 to 248
    pins across ten commits never goes red. The baseline is a number WRITTEN IN THE FILE, so growth is judged against
    the accepted state and not against whatever the last writer happened to leave (main, 2026-12-29 14:40)."""
    try:
        with open(path, encoding="utf-8") as f:
            for line in f:
                if line.startswith("# baseline"):
                    parts = dict(p.split("=", 1) for p in line[len("# baseline"):].split() if "=" in p)
                    return int(parts.get("absent", "0")), int(parts.get("unrefed", "0"))
    except (OSError, ValueError):
        return None
    return None


def measured_in_line(path):
    """The `# measured_in=` line of the debt file, or None. A number whose producing clone is not named cannot be
    compared with another run's number - 2026-12-29 measured 614 in a damaged store and 4 at origin, and nothing in
    the file said which was which."""
    try:
        with open(path, encoding="utf-8") as f:
            for line in f:
                if line.startswith("# measured_in="):
                    return line[len("# measured_in="):].strip()
    except OSError:
        return None
    return None


def stated_pins(path):
    """(total, reachable, unrefed, absent) from the `# measured_in=` line, or None when it states no breakdown.

    The file's own account of its own population, and nothing outside it: the total it writes must be the sum of the
    components it writes, and the rows it carries must be exactly the unrefed and absent it writes. A file that grew a
    row nobody measured disagrees with its own sentence, and the disagreement is what the check reads."""
    line = measured_in_line(path)
    if not line:
        return None
    m = re.search(r"pins\s+(\d+)\s*=\s*(\d+)\s+reachable\s*\+\s*(\d+)\s+present_at_origin_unrefed"
                  r"\s*\+\s*(\d+)\s+absent_from_origin", line)
    if not m:
        return None
    return tuple(int(x) for x in m.groups())


def read_debt(path):
    if not path or not os.path.isfile(path):
        return {}, []
    with open(path, encoding="utf-8", errors="replace") as f:
        return read_debt_text(f.read())

def in_object_set(pin):
    """True when THIS object set holds the pin. The distinction the gate was missing on 2026-12-29: a pin the debt
    file records as `present_at_origin_unrefed` is served by origin BY SHA and carried by no ref, so a plain clone -
    which fetches refs and nothing else - holds none of them. Not holding a pin is not evidence of debt; it is
    evidence that the measurement did not happen here."""
    return subprocess.run(["git", "cat-file", "-e", pin], cwd=REPO,
                          capture_output=True).returncode == 0


def git_show(ref, path):
    """The bytes of a path at a ref, or None. Every authority here is read this way, never from a working copy."""
    r = subprocess.run(["git", "show", "%s:%s" % (ref, path)], cwd=REPO, capture_output=True, text=True)
    return r.stdout if r.returncode == 0 else None


def ledger_text(text):
    if not text:
        return None, []
    rows = [line.split("\t") for line in text.rstrip("\n").split("\n")]
    return rows[0], rows[1:]


def row_for(text, card):
    """The DISPATCH row for a card in that text. Used on the trusted ref's copy, never the working file."""
    header, body = ledger_text(text)
    if not header or "card" not in header:
        return None
    i = header.index("card")
    for r in body:
        if len(r) > i and r[i].strip() == card:
            return {k: (r[header.index(k)].strip() if k in header and len(r) > header.index(k) else "")
                    for k in LANDING_FIELDS}
    return None


def trusted(ref, name):
    """(ok, why) - the ref to read must be the receiver-configured trusted ref, by exact full name.

    A prefix test proves nothing about publication: a candidate can create any ref it likes. The receiver supplies
    the name it trusts, and this compares against that name and nothing else.
    """
    if not ref:
        return False, "no ref named"
    if not name:
        return False, "no trusted ref name configured by the receiver"
    r = subprocess.run(["git", "rev-parse", "--symbolic-full-name", ref], cwd=REPO, capture_output=True, text=True)
    full = r.stdout.strip()
    if full != name:
        return False, "%r resolves to %r, not to the configured %r" % (ref, full, name)
    return True, ""

def debt_at(commit):
    """(pairs, refusal) - the debt bytes at that commit, read from git, never from a working copy."""
    text = git_show(commit, DEBT_REL)
    if text is None:
        return None, ["DEBT_BASELINE_BYTES_ABSENT %s - the named commit carries no %s" % (commit[:9], DEBT_REL)]
    pairs, bad = read_debt_text(text)
    return pairs, bad


def debt_history_baseline():
    """(previous_pairs, mode, lines) from the DEBT FILE's own committed history (main, 2026-12-29 14:19).

    The shrink-only baseline is a NUMBER the repository carries, not a landing sha published in a cell. The old route
    asked a DISPATCH row for `landing_commit`, and every witnessed row's cell is empty because `LANDING_SHA_PUBLISHED`
    forbids a sha in a published cell - so the baseline could never be established and the gate could never be green.
    A number is not a sha: publishing the population breaks no rule, and it travels with the repository instead of
    living in one seat's sandbox (the `committer-identities.tsv` failure, main 2026-12-29 14:19).

    `first-run` is a state of its own and is never read as zero: reading a first run as zero would report the whole
    population as growth.
    """
    log = subprocess.run(["git", "log", "-1", "--format=%H", "--", DEBT_REL], cwd=REPO, capture_output=True, text=True)
    shas = [x for x in log.stdout.split() if x]
    if not shas:
        return None, "first-run", ["DEBT_BASELINE_FIRST_RUN %s has no committed history - this run records the "
                                   "population and cannot judge growth" % DEBT_REL]
    text = git_show(shas[0], DEBT_REL)
    if text is None:
        return None, "first-run", ["DEBT_BASELINE_FIRST_RUN %s is not readable at %s" % (DEBT_REL, shas[0][:9])]
    pairs, bad = read_debt_text(text)
    return pairs, "previous", ["DEBT_BASELINE_FROM_HISTORY commit=%s recorded=%d" % (shas[0][:9], sum(pairs.values()))] + bad


def baseline(trusted_ref, trusted_name, card, previous_card, label="goreda/bridge@main"):
    """(previous_pairs, mode, lines) - the baseline this landing is judged against, or why there is none.

    The record is read from the trusted ref, never the working copy, and the row must not already sit in the
    commit it names: a candidate that ships its own witnessed row cannot authorize itself.
    """
    lines = []
    if not trusted_ref:
        return None, "missing", ["DEBT_TRUSTED_REF_MISSING - the baseline is read from a published ref"]
    ok, why = trusted(trusted_ref, trusted_name)
    if not ok:
        return None, "missing", ["DEBT_TRUSTED_REF_MISMATCH - %s" % why]
    text = git_show(trusted_ref, DISPATCH_REL)
    if text is None:
        return None, "missing", ["DEBT_TRUSTED_DISPATCH_ABSENT %s:%s" % (trusted_ref, DISPATCH_REL)]
    row = row_for(text, card)
    if row is None:
        if not card:
            return None, "missing", ["DEBT_LANDING_CARD_NOT_NAMED - no landing card was named on the command line, "
                                     "so no row was looked up; this is an invocation defect, not a ledger one"]
        return None, "missing", ["DEBT_LANDING_ROW_ABSENT %r - the trusted ref carries no row for this card" % card]
    if not HEX40.match(row["landing_commit"]):
        return None, "missing", ["DEBT_LANDING_COMMIT_EMPTY %r" % row["landing_commit"]]
    if row["landing_verified"] != "witnessed":
        return None, "missing", ["DEBT_LANDING_NOT_WITNESSED landing_verified=%r (this gate requires "
                                   "`witnessed` specifically - a stricter subset of the column's "
                                   "closed set, which also reads `recorded` and `yes` as verified; "
                                   "tools/landing_verified.py holds the set)" % row["landing_verified"]]
    if not row["verified_at"]:
        return None, "missing", ["DEBT_VERIFIED_AT_EMPTY - the row must carry the time the witness line was read"]
    anc = subprocess.run(["git", "merge-base", "--is-ancestor", row["landing_commit"], trusted_ref], cwd=REPO,
                         capture_output=True, text=True)
    if anc.returncode != 0:
        return None, "missing", ["DEBT_LANDING_NOT_ON_REF - %s is not reachable from %s"
                                 % (row["landing_commit"][:9], trusted_ref)]
    at_landing = git_show(row["landing_commit"], DISPATCH_REL)
    if at_landing is not None:
        same = row_for(at_landing, card)
        if same is not None and same["landing_commit"] == row["landing_commit"]:
            return None, "missing", ["DEBT_BASELINE_SELF_REFERENCING - the row names the commit that already "
                                     "carries it, so it cannot be a descendant record"]
    mine, bad = debt_at(row["landing_commit"])
    if mine is None:
        return None, "missing", bad
    # The first landing is a property of the ROW, not of a missing argument: a caller that forgets --previous-card
    # must not be handed a free pass. The row carries `baseline_established` in its own column, and that marker is the
    # record - a line printed to stdout would scroll away and the next reader of the ledger would see nothing
    # (main, 2026-12-27 20:22).
    if not previous_card:
        if row.get("baseline", "") != BASELINE_MARK:
            return None, "missing", ["DEBT_BASELINE_NOT_DECLARED - no previous card was named and the row does not "
                                     "carry %r in its baseline column, so this is not a declared first landing"
                                     % BASELINE_MARK]
        lines.append("DEBT_BASELINE_ESTABLISHED commit=%s recorded=%d ref=%s row=%s"
                     % (row["landing_commit"][:9], sum(mine.values()), trusted_ref, row["baseline"]))
        return mine, "first", lines + bad
    prow = row_for(text, previous_card)
    if prow is None or not HEX40.match(prow["landing_commit"]):
        return None, "missing", ["DEBT_PREVIOUS_ROW_ABSENT %r" % previous_card]
    if prow["landing_verified"] != "witnessed":
        return None, "missing", ["DEBT_PREVIOUS_ROW_NOT_WITNESSED %r landing_verified=%r"
                                 % (previous_card, prow["landing_verified"])]
    if not prow["verified_at"]:
        return None, "missing", ["DEBT_PREVIOUS_ROW_NO_VERIFICATION_TIME %r" % previous_card]
    panc = subprocess.run(["git", "merge-base", "--is-ancestor", prow["landing_commit"], trusted_ref], cwd=REPO,
                          capture_output=True, text=True)
    if panc.returncode != 0:
        return None, "missing", ["DEBT_PREVIOUS_ROW_NOT_ON_REF %r - %s is not reachable from %s"
                                 % (previous_card, prow["landing_commit"][:9], trusted_ref)]
    prev, bad_prev = debt_at(prow["landing_commit"])
    if prev is None:
        return None, "missing", bad_prev
    return prev, prow["landing_commit"][:9], lines + bad_prev


def audit_ref(trusted_ref):
    """Receiver readback on an already published ref: the debt bytes must be the bytes at the commit the latest
    verified row names. This judges a published state, not a proposed next version."""
    text = git_show(trusted_ref, DISPATCH_REL)
    if text is None:
        return 1, ["DEBT_REF_NO_DISPATCH %s" % trusted_ref]
    header, body = ledger_text(text)
    rows = [r for r in body if any(c.strip() for c in r)]
    if not rows:
        return 1, ["DEBT_REF_NO_ROWS %s" % trusted_ref]
    best, best_at = None, ""
    for r in rows:
        row = {k: (r[header.index(k)].strip() if k in header and len(r) > header.index(k) else "")
               for k in LANDING_FIELDS}
        if row["landing_verified"] != "witnessed" or not row["verified_at"]:
            continue
        if not HEX40.match(row["landing_commit"]):
            continue
        anc = subprocess.run(["git", "merge-base", "--is-ancestor", row["landing_commit"], trusted_ref], cwd=REPO,
                             capture_output=True, text=True)
        if anc.returncode != 0:
            continue
        if row["verified_at"] > best_at:
            best, best_at = row, row["verified_at"]
    if best is None:
        return 1, ["DEBT_REF_NO_WITNESSED_ROW - no row on %s is witnessed, timed and reachable from it" % trusted_ref]
    live = git_show(trusted_ref, DEBT_REL)
    landed = git_show(best["landing_commit"], DEBT_REL)
    if live is None:
        return 1, ["DEBT_REF_ABSENT %s:%s" % (trusted_ref, DEBT_REL)]
    if landed is None:
        return 1, ["DEBT_BASELINE_BYTES_ABSENT %s" % best["landing_commit"][:9]]
    if live != landed:
        return 1, ["DEBT_REF_DRIFT - the debt file on %s is not the file at %s, the commit the latest verified "
                   "row names" % (trusted_ref, best["landing_commit"][:9])]
    return 0, ["DEBT_REF_IN_STEP commit=%s verified_at=%s" % (best["landing_commit"][:9], best["verified_at"])]

def examined_refs(spec):
    """Every ref the classification may count as examined. The population and the object set can be taken at
    different times, so presence and reachability are two tests, not one."""
    out = []
    for part in [p for p in spec.split(",") if p.strip()]:
        r = subprocess.run(["git", "for-each-ref", "--format=%(refname)", part.strip()], cwd=REPO,
                           capture_output=True, text=True)
        out += [line for line in r.stdout.split("\n") if line.strip()]
    return out


def classify(pin, refs):
    """not_a_pin, absent_from_this_object_set, unreachable_from_examined_refs, or resolved.

    The first class was `absent_from_examined_refs`, then `absent_from_object_database`, and since 2026-12-29 14:13
    (main) `absent_from_this_object_set`. The last rename is the one that matters: it is returned when `git cat-file -t`
    cannot find the object in THIS clone's object store, which is "this object set does not hold it" and not "the
    repository does not". Measured that day: 248 of 569 distinct pins answered `missing` to
    `git cat-file --batch-check` here, while a clone that had fetched more objects resolved 1224 pin occurrences
    against the same rows. A class name that overstates its measurement is read as a verdict on the ledger.

    `resolved` means the object is present and an examined ref reaches it: such a value should not be in the
    population at all, and the caller reports the population as stale rather than folding it into a class.
    """
    if not HEX40.match(pin):
        return "not_a_pin"
    if not kind_of(pin):
        return "absent_from_this_object_set"
    if not refs:
        return "unmeasured"
    for ref in refs:
        r = subprocess.run(["git", "merge-base", "--is-ancestor", pin, ref], cwd=REPO,
                           capture_output=True, text=True)
        if r.returncode == 0:
            return "resolved"
    return "unreachable_from_examined_refs"

def read_resolutions(path):
    """pin -> (resolution_commit, resolution_ref). The three fields the card names, and nothing inferred."""
    out = {}
    if not path or not os.path.isfile(path):
        return out
    header = None
    with open(path, encoding="utf-8", errors="replace") as f:
        for line in f:
            if not line.strip() or line.startswith("#"):
                continue
            parts = [p.strip() for p in line.rstrip("\n").split("\t")]
            if header is None:
                header = parts
                continue
            row = dict(zip(header, parts))
            pin = row.get("pin", "")
            if HEX40.match(pin):
                out[pin] = (row.get("resolution_commit", ""), row.get("resolution_ref", ""))
    return out


def resolution_ok(pin, rec, trusted_name):
    """(ok, why) - re-runnable evidence: the pin exists at the named commit, and that commit is reachable from the
    named ref. A prose sentence saying the pin is resolved is not evidence and is never accepted."""
    if not rec:
        return False, "no resolution record"
    commit, ref = rec
    if not HEX40.match(commit):
        return False, "resolution_commit %r is not a sha" % commit
    if not ref:
        return False, "resolution_ref is empty"
    okref, why = trusted(ref, trusted_name)
    if not okref:
        return False, "resolution_ref is not the trusted ref: %s" % why
    if kind_of(pin) != "commit":
        return False, "the pin does not read resolved in this clone"
    inside = subprocess.run(["git", "merge-base", "--is-ancestor", pin, commit], cwd=REPO,
                            capture_output=True, text=True)
    if inside.returncode != 0:
        return False, "the pin is not present at the named commit %s" % commit[:9]
    reach = subprocess.run(["git", "merge-base", "--is-ancestor", commit, ref], cwd=REPO,
                           capture_output=True, text=True)
    if reach.returncode != 0:
        return False, "the named commit %s is not reachable from %s" % (commit[:9], ref)
    return True, ""


def compare_debt(current, previous, resolutions, trusted_name):
    """(unexplained, lines) - the three conditions, each on its own line, the total derived and never checked."""
    unexplained, lines = 0, []
    for (pin, cls), n in sorted(current.items()):
        was = previous.get((pin, cls))
        if was is None:
            unexplained += n
            lines.append("DEBT_NEW_PAIR %s %s count=%d - a pair may not be added" % (pin, cls, n))
        elif n > was:
            unexplained += n - was
            lines.append("DEBT_PAIR_ROSE %s %s was=%d now=%d - a pair's own count may only fall or stay equal"
                         % (pin, cls, was, n))
    for (pin, cls), was in sorted(previous.items()):
        if (pin, cls) in current:
            continue
        ok, why = resolution_ok(pin, resolutions.get(pin), trusted_name)
        if ok:
            lines.append("DEBT_PAIR_LEFT %s %s was=%d resolved=%s" % (pin, cls, was, resolutions[pin][0][:9]))
            continue
        unexplained += was
        lines.append("DEBT_PAIR_LEFT_UNRECORDED %s %s was=%d - %s" % (pin, cls, was, why))
    return unexplained, lines


def main():
    bad = unknown_args(sys.argv)
    if bad:
        print("BAD_ARG check-dispatch-pins.py: this gate does not understand %s, so it did not run" % " ".join(bad))
        return 2
    audit = arg("--audit-ref", "")
    if audit:
        rc, lines = audit_ref(audit)
        for line in lines:
            print(line)
        print("DISPATCH_PINS_REF exit=%d ref=%s" % (rc, audit))
        return rc
    print("SCOPE columns=%s objects=this-clone-after-fetch" % ",".join(PIN_COLUMNS))
    nrefs, refs = object_set()
    # 2026-12-29 (main 14:13): the same rows measured unexplained=615 in this clone and unexplained=54 in a clone
    # that resolved more of the pins. A count that moves with the object set is not a count until it says which
    # object set, so the scope is measured here and printed beside every number below.
    try:
        ncommits = int(subprocess.run(["git", "rev-list", "--all", "--count"], cwd=REPO,
                                      capture_output=True, text=True, timeout=120).stdout.strip())
    except Exception:
        ncommits = -1
    try:
        tip = subprocess.run(["git", "rev-parse", "--short", arg("--trusted-ref", "") or "HEAD"], cwd=REPO,
                             capture_output=True, text=True, timeout=30).stdout.strip() or "UNKNOWN"
    except Exception:
        tip = "UNKNOWN"
    print("OBJECTS this clone holds after a full fetch: %d refs, %d commits reachable from all of them, tip %s. "
          "A value absent here is absent from THIS object set - another clone that fetched other repositories "
          "resolves it - so no count on this line may be read as a fact about the repository" % (nrefs, ncommits, tip))

    findings = []
    rows = 0
    resolved = 0
    # 2026-12-29 (main 15:14): `resolved` counted pin CELLS, and the line printed it beside `rows` as if the two were
    # the same kind of number - `rows=1124 resolved=1276` reads as more pins resolved than the ledger holds. A pin in
    # two cells resolved twice. The counter stays (it measures the cells this pass answered), the line now names its
    # scope and prints the distinct pins beside it, and both are this clone's numbers: a pin this object set holds is
    # resolved here and may be absent in a clone that fetched less.
    resolved_pins = set()
    foreign = {}
    bridge_unresolved = 0
    unrecorded_unresolved = 0
    distinct_pins = set()
    # `reachable` is a fact about the DISPATCH population. CLEARANCE.tsv carries pins too and the loop below reads
    # both, so a single set mixed two populations and printed reachable=327 where 569 - 4 - 244 = 321 (main,
    # 2026-12-29 14:39). One number, one population.
    distinct_pins_dispatch = set()
    # The population this gate records when it writes the debt file: every pin it could not resolve here, with the
    # class it earned. Collected in the same pass that counts them, so the file and the count cannot disagree.
    debt_population = {}
    # 2026-12-29 (recut-16): a pin that is present in this object set and carried by no examined ref is the file's
    # `present_at_origin_unrefed` - the RISK class 244 of its rows carry. The writer could not produce that class at
    # all: its population only collected pins `kind_of` could not find, so a PREPARED clone resolved those 244 and the
    # write DELETED their rows (measured 15:21: pins 248 -> 4, b81e6917 -> c3f3dd6c), and a plain clone relabelled
    # them `absent_from_this_object_set`. The class is a measurement of this object set against this ref set, so it is
    # taken once here, from the same refs the gate reports as its object set, and used by the pass that writes the file.
    reachable_from_refs = None
    prior_class = {}
    if "--write-debt" in sys.argv:
        _spec = arg("--examined-ref", "")
        _refs = examined_refs(_spec) if _spec else object_set()[1]
        if _refs:
            _r = subprocess.run(["git", "rev-list"] + _refs, cwd=REPO, capture_output=True, text=True)
            reachable_from_refs = set(_r.stdout.split())
        _target = arg("--write-debt", "")
        _prior = read_debt(_target)[0] if _target else {}
        if not _prior:
            _prior = read_debt(os.path.join(REPO, DEBT_REL))[0]
        prior_class = {pin: cls for (pin, cls) in _prior}
    for path in (DISPATCH, CLEARANCE):
        header, body, base = read_ledger(path)
        if not header:
            print("LEDGER_ABSENT %s - the gate was asked to read a file that is not there" % base)
            findings.append(("LEDGER_ABSENT", base, "", path))
            continue
        rows += len([r for r in body if any(c.strip() for c in r)])
        for f, card, value, is_pin, tree in cells(header, body, path):
            if tree == "":
                findings.append(("PIN_TREE_BLANK", f, card, "pin_tree is empty - a row declares a repository or says unrecorded"))
                tree = "unrecorded"
            elif tree not in PIN_TREES:
                findings.append(("PIN_TREE_UNKNOWN", f, card, tree))
            if not is_pin:
                findings.append(("PIN_MALFORMED", f, card, value))
                continue
            distinct_pins.add(value)
            if base == os.path.basename(DISPATCH):
                distinct_pins_dispatch.add(value)
            # A pin that names another repository is NOT looked for here and is NOT debt: this object set cannot
            # answer for goreda/gor, and counting its absence as a finding is the category error of 2026-12-29.
            if tree not in (SELF_TREE, "unrecorded"):
                foreign[tree] = foreign.get(tree, 0) + 1
                continue
            k = kind_of(value)
            if not k:
                if tree == SELF_TREE:
                    bridge_unresolved += 1
                    _cls = "absent_from_origin" if prior_class.get(value) == "absent_from_origin" \
                        else "absent_from_this_object_set"
                    debt_population[(value, _cls)] = debt_population.get((value, _cls), 0) + 1
                    findings.append(("PIN_UNRESOLVED", f, card, value))
                else:
                    # The row never said which tree, so the number reads "does not resolve here", not "debt".
                    unrecorded_unresolved += 1
                    # The four `absent_from_origin` rows carry no pin_tree, so they reach this branch as unrecorded;
                    # the record's own claim about origin survives the same way it does above.
                    _cls = "absent_from_origin" if prior_class.get(value) == "absent_from_origin" else "unrecorded"
                    debt_population[(value, _cls)] = debt_population.get((value, _cls), 0) + 1
            elif k != "commit":
                findings.append(("PIN_NOT_A_COMMIT", f, card, value))
            else:
                resolved += 1
                # A class the record already carries is not this clone's to downgrade: `absent_from_origin` says origin
                # answered `not our ref`, which only a clone that asked origin can measure. A clone that cannot ask
                # keeps the claim it was given instead of rewriting it as its own smaller measurement.
                if reachable_from_refs is not None and tree == SELF_TREE and value not in reachable_from_refs:
                    debt_population[(value, "present_at_origin_unrefed")] = \
                        debt_population.get((value, "present_at_origin_unrefed"), 0) + 1
                resolved_pins.add(value)

    # --shape-only exists so the push path can refuse a pin's SHAPE without refusing every unresolved pin. The two are
    # different questions and they were one flag: on 2026-12-29 a push wrote `862628b48` into `packet_commit` - nine
    # characters where the ledger's other 1036 rows all carry forty - and prepush ran this gate only as a non-gating
    # printer, because with no debt file every unresolved pin is unexplained and a blocking form would refuse every
    # push. A shape that is wrong is wrong now; a resolution that is missing is debt. Only the first one blocks here.
    # 2026-12-29 (main 14:25): the debt population travels with the repository, so the baseline cannot go stale on a
    # day nobody runs it. This mode writes the file from the same pass that counted the population; the push path calls
    # it before any check reads the tree and commits the result under its own message. A writer that computed its own
    # population would be a second definition of the same rule.
    if "--write-debt" in sys.argv:
        target = arg("--write-debt", "")
        if not target:
            print("DEBT_WRITE_REFUSED --write-debt needs a path")
            return 2
        # The record's own order is by pin, not by class: the file carries absent_from_origin rows interleaved among
        # the unrefed ones, so sorting by (class, pin) rewrote 248 rows into a different order on the first write and
        # made a byte comparison against the record say "changed" for a file that had not changed at all.
        rows_out = sorted(debt_population.items(), key=lambda kv: kv[0][0])
        total = sum(n for (_, _), n in rows_out)
        # 2026-12-29 (main 15:20): the writer is the gate's second exit and it had the same hole. Two states, and
        # the writer may do neither. In a plain clone the pass above classified every unrefed pin
        # `absent_from_this_object_set` - the class that means "not in the objects this clone fetched" - and the
        # writer wrote that over a file whose rows said origin serves them by sha. In a PREPARED clone those pins
        # resolve here, so they never enter the population at all and the write DELETED the 244 rows (measured:
        # b81e6917 -> c3f3dd6c, pins 248 -> 4). prepush commits that write, so one push REPLACED the measured ledger
        # with a ledger measured nowhere, or with a ledger measured as empty: data loss, not a red gate. A writer
        # that cannot reproduce a row does not delete it, and the file stays byte for byte as it was.
        claimed_here = read_debt(target)[0]
        if not claimed_here:
            # 2026-12-29 (main 15:23): prepush writes to a fresh temp file, so the claims this write would replace are
            # the COMMITTED file's, not the empty target's. Measured 15:24: with the target alone, prepush's writer ran
            # as rc=0 over a plain clone (`DEBT_WRITTEN pins=248`) and the refusal never fired - the guard protected a
            # direct invocation and nothing else.
            claimed_here = read_debt(os.path.join(REPO, DEBT_REL))[0]
        claimed_present_here = [(pin, n) for (pin, cls), n in claimed_here.items()
                                if cls == "present_at_origin_unrefed"]
        held_here = [pin for pin, _n in claimed_present_here if in_object_set(pin)]
        # `rows_out` holds ((pin, class), count) pairs, so the pin is the pair's first element and its class the second:
        # unpacking the ITEM as (pin, class) instead put a tuple into this set, no string pin ever matched, and every
        # claimed-present row read as dropped - measured 15:43 in a prepared clone: claimed=244 held=244 written=248
        # dropped=244, a refusal that was this line's own arithmetic and not a fact about the file.
        written_pins = {item[0][0] for item in rows_out}
        dropped = [pin for pin, _n in claimed_present_here if pin not in written_pins]
        if claimed_present_here and len(held_here) < len(claimed_present_here):
            print("DISPATCH_PINS_NOT_RUN reason=pins_not_in_object_set missing=%d of %d claimed-present pins - "
                  "the file this write would replace says origin serves them by sha and no ref carries them, and "
                  "this object set holds %d of them, so a file written from it would record a measurement that did "
                  "not happen. Fetch them first: awk -F'\\t' '$2==\"present_at_origin_unrefed\"{print $1}' %s | "
                  "xargs git fetch --no-tags origin"
                  % (len(claimed_present_here) - len(held_here), len(claimed_present_here), len(held_here), target))
            if held_here:
                print("DISPATCH_PINS_PARTLY_UNHELD missing=%d of %d claimed-present pins - the object set holds %d "
                      "of them, and a ledger written from a partial object set records a partial measurement as a "
                      "whole one" % (len(claimed_present_here) - len(held_here), len(claimed_present_here),
                                     len(held_here)))
            print("DEBT_WRITE_REFUSED %s - not rewritten: the file stays byte for byte as it was, because this "
                  "object set cannot reproduce the population the file records" % target)
            return 2
        if dropped:
            print("DEBT_WRITE_WOULD_DROP missing=%d of %d claimed-present pins - this pass did not classify them as "
                  "anything the file can carry, so the write would delete rows the file records as served by origin; "
                  "a writer that cannot reproduce a row does not delete it" % (len(dropped), len(claimed_present_here)))
            print("DEBT_WRITE_REFUSED %s - not rewritten: the file stays byte for byte as it was, and the writer "
                  "needs a class for a pin that is present here and carried by no ref before it may write this file"
                  % target)
            return 2
        # 2026-12-29 (main 15:49): the drop guard had no symmetric twin, and the missing half is the one that grows a
        # record. Measured on a clean clone holding 244 of the pins and missing 318: the write produced 603 rows over a
        # record of 248 - 355 rows nobody had recorded - and rc=0. A clone with fewer objects therefore wrote a BIGGER
        # ledger, and the same file went to a different number in every clone. A record is not a measurement of whoever
        # ran the writer: the writer may REPRODUCE it, and a row it cannot reproduce is a refusal in both directions.
        claimed_pins = {pin for (pin, _cls) in claimed_here}
        extra = sorted(pin for pin in written_pins if pin not in claimed_pins)
        if extra:
            by_class = {}
            extra_set = set(extra)
            for (pin, cls), n in rows_out:
                if pin in extra_set:
                    by_class[cls] = by_class.get(cls, 0) + n
            # 2026-12-29 (main 15:51): `extra` is a set of PINS and `rows_out` is a list of ROWS, and the first version of
            # this line called both of them "rows" - the class of unit error that made `resolved=1276` read as commits and
            # `pins=4 total=4` read as one population. Every number here carries its unit in its own name.
            print("DEBT_WRITE_WOULD_ADD extra_pins=%d rows_written=%d record_pins=%d - none of these pins is in the "
                  "record (%s); a writer may reproduce the record, never grow it"
                  % (len(extra), len(rows_out), len(claimed_pins),
                     ", ".join("%s=%d" % kv for kv in sorted(by_class.items())) or "none"))
            print("DEBT_WRITE_REFUSED %s - not rewritten: the file stays byte for byte as it was, because this object "
                  "set would record %d row(s) the record does not carry" % (target, len(extra)))
            return 2
        # 2026-12-29 (main 15:02): the writer carried its own header and dropped every comment line it did not
        # recognise. Its first prepush run after 11e landed (8d4772a37) took `# measured_in=` out of the file, and the
        # gate then read the file as unstated - the writer destroyed the line that says which clone produced the
        # numbers it was merging. The comments are the file's own account of itself: carry every `#` line through, in
        # the order it was found, and merge only the data rows.
        carried = []
        try:
            with open(target, encoding="utf-8") as fh:
                carried = [line for line in fh.read().splitlines() if line.startswith("#")]
        except OSError:
            carried = []
        text = ("".join(line + "\n" for line in carried) + "pin\tclass\tcount\n"
                + "".join("%s\t%s\t%d\n" % (pin, cls, n) for (pin, cls), n in rows_out))
        try:
            with open(target, "w", encoding="utf-8") as fh:
                fh.write(text)
        except OSError as exc:
            print("DEBT_WRITE_REFUSED %s - %s" % (target, exc))
            return 2
        print("DEBT_WRITTEN %s pins=%d total=%d" % (target, len(rows_out), total))
        return 0

    if "--shape-only" in sys.argv:
        shape = [x for x in findings if x[0] in ("PIN_MALFORMED", "PIN_NOT_A_COMMIT")]
        for kind, f, card, value in shape:
            print("%s %s %s %s" % (kind, f, card, value))
        print("DISPATCH_PINS_SHAPE malformed=%d not_a_commit=%d pending=%d rows=%d - the shape of a pin, not its resolution"
              % (sum(1 for x in shape if x[0] == "PIN_MALFORMED"),
                 sum(1 for x in shape if x[0] == "PIN_NOT_A_COMMIT"), len(PENDING), rows))
        print("DISPATCH_PINS_SHAPE_RED findings=%d" % len(shape) if shape
              else "DISPATCH_PINS_SHAPE_OK findings=0 rows=%d" % rows)
        return 1 if shape else 0

    # 2026-12-29 (main 15:16): a gate that cannot judge must not print a debt. The same tip read GREEN in a clone
    # that had fetched the 244 unrefed pins and RED in a plain clone that had not, because there the class became
    # `absent_from_this_object_set` and 610 occurrences read as `findings=610` over a ledger with no new debt at all.
    # A red nobody can act on teaches people to read red as normal. So the state is decided before any finding is
    # printed: every pin the file says origin serves, and this object set holds none of them, is a measurement that
    # did not happen - NOT_RUN, with the fetch that fixes it. A pin that is present here and absent at origin is the
    # debt it was recorded as, and it reds as before.
    debt_path = arg("--debt", os.path.join(REPO, DEBT_REL))
    claimed, bad = read_debt(debt_path)
    claimed_present = [(pin, n) for (pin, cls), n in claimed.items() if cls == "present_at_origin_unrefed"]
    held = [pin for pin, _n in claimed_present if in_object_set(pin)]
    written = stated_baseline(debt_path)
    file_absent = len({pin for (pin, cls) in claimed if cls == "absent_from_origin"})
    baseline_breached = written is not None and file_absent > written[0]
    if claimed_present and not held and not baseline_breached:
        print("DISPATCH_PINS_NOT_RUN reason=pins_not_in_object_set missing=%d of %d claimed-present pins "
              "(%d occurrences of %d ledger rows) - the debt file says origin serves these pins by sha and no ref "
              "carries them, and this object set holds none of them, so their resolution was not measured here. "
              "Fetch them first: awk -F'\\t' '$2==\"present_at_origin_unrefed\"{print $1}' %s | xargs git fetch "
              "--no-tags origin" % (len(claimed_present), len(claimed_present),
                                    sum(n for _pin, n in claimed_present), rows, DEBT_REL))
        print("DISPATCH_PINS_NOT_RUN no per-pin lines printed: each one is the same missing object, not a ledger "
              "debt - a red here would read as debt that nobody can act on")
        return 2
    if claimed_present and held and len(held) < len(claimed_present):
        print("DISPATCH_PINS_PARTLY_UNHELD missing=%d of %d claimed-present pins - the object set holds some of "
              "them, so the measurement ran; the ones it does not hold read as findings, not as NOT_RUN"
              % (len(claimed_present) - len(held), len(claimed_present)))

    for kind, f, card, value in findings:
        print("%s %s %s %s" % (kind, f, card, value))

    # --- debt, first landing, shrink-only (r10) ---
    debt_path = arg("--debt", os.path.join(REPO, DEBT_REL))
    current, bad = read_debt(debt_path)
    for line in bad:
        print(line)
    tname = arg("--trusted-ref-name", "")
    label = arg("--trusted-ref-label", "goreda/bridge@main")
    # 2026-12-29 (main 14:19): the baseline comes from the debt file's history. The card route survives only for an
    # explicit invocation that names a card; it is no longer the default, because it depended on a published sha.
    b_first_run = b_no_card = b_landing_empty = 0
    card_named = arg("--landing-card", "")
    prev_named = arg("--previous-card", "")
    if card_named or prev_named:
        previous, mode, lines = baseline(arg("--trusted-ref", ""), tname, card_named, prev_named, label)
        if previous is None:
            if any(x.startswith("DEBT_LANDING_COMMIT_EMPTY") for x in lines):
                b_landing_empty = 1
            else:
                b_no_card = 1
    else:
        previous, mode, lines = debt_history_baseline()
        if previous is None:
            b_first_run = 1
    for line in lines:
        print(line)
    resolutions = read_resolutions(arg("--resolutions", ""))
    refs = examined_refs(arg("--examined-ref", ""))
    rows_out = arg("--rows-out", "")
    if rows_out:
        with open(rows_out, "w", encoding="utf-8") as f:
            for kind, fpath, card, value in findings:
                if kind != "PIN_UNRESOLVED":
                    continue
                f.write("%s\t%s\t%s\t%s\n" % (fpath, card, value, classify(value, refs)))
    classified, stale = [], 0
    for kind, f, card, value in findings:
        if kind != "PIN_UNRESOLVED":
            continue
        cls = classify(value, refs)
        if cls == "resolved":
            stale += 1
            continue
        classified.append((value, cls))
    counts = {"absent_from_this_object_set": 0, "unreachable_from_examined_refs": 0, "not_a_pin": 0}
    for pair in classified:
        counts[pair[1]] = counts.get(pair[1], 0) + 1
    reach = str(counts["unreachable_from_examined_refs"]) if refs else "NOT_MEASURED"
    print("DEBT_CLASS_COUNTS absent_from_this_object_set=%d unreachable=%s not_a_pin=%d unrecorded=%d stale=%d"
          % (counts["absent_from_this_object_set"], reach, counts["not_a_pin"], unrecorded_unresolved, stale))
    print("DEBT_CLASS_MEANING absent_from_this_object_set = not in the objects THIS clone fetched. It does not "
          "mean the pin exists nowhere: a pin that resolves in a clone holding more objects, or in the repository "
          "it names, is outside this measurement - so the class is a fact about this object set, not about the "
          "ledger, until the pin itself says which tree it resolves in")
    print("DISPATCH_PINS_TREES searched=%s unexplained_by_tree=bridge:%d unrecorded:%d not_searched=%s - a pin "
          "whose pin_tree names another repository is not looked for in this object set and is not counted as "
          "debt; its resolution belongs to that repository's seat. `unrecorded` says the row never recorded a "
          "tree, so its number reads as does-not-resolve-here, not as debt"
          % (SELF_TREE, bridge_unresolved, unrecorded_unresolved,
             ",".join("%s:%d" % kv for kv in sorted(foreign.items())) or "none"))
    if stale:
        print("DEBT_POPULATION_STALE n=%d - these values resolve against the examined refs now, so the population "
              "was taken against an older object set; they are not classified" % stale)
    occ = {}
    for pair in classified:
        occ[pair] = occ.get(pair, 0) + 1
    shortfall = {p: c - current.get(p, 0) for p, c in occ.items() if c > current.get(p, 0)}
    unaccounted = sorted(shortfall)
    # A number that does not say what it counts is read as one number and asked about again next turn (main,
    # 2026-12-29 13:27): `unexplained=615` was 614 findings plus 1 for a debt baseline that does not exist, and the
    # 615 read as "615 broken pins". The parts are carried on the line and they must add up to the whole.
    parts = []
    if sum(shortfall.values()):
        parts.append(("findings", sum(shortfall.values())))
    if bad:
        parts.append(("malformed", len(bad)))
    if unaccounted:
        print("DEBT_UNEXPLAINED_FINDINGS n=%d pairs=%d - the debt file records fewer occurrences than the findings "
              "carry" % (sum(shortfall.values()), len(shortfall)))
    if previous is None:
        if b_first_run:
            parts.append(("baseline_first_run", 1))
        elif b_landing_empty:
            parts.append(("baseline_landing_commit_empty", 1))
        else:
            parts.append(("baseline_no_card_named", 1))
    elif mode != "first":
        # 2026-12-29 (main 14:37): a pin already in the file keeps its identity when the vocabulary is refined - only
        # its class may change. Without this, the relabel of 248 rows read as 248 new pairs ("a pair may not be
        # added"), which is the shrink-only rule biting a migration instead of a growth.
        LEGACY_CLASSES = ("unrecorded", "absent_from_this_object_set", "unreachable_from_examined_refs")
        if previous:
            refined = {}
            for (pin, cls), n in previous.items():
                if cls in LEGACY_CLASSES:
                    new_cls = next((c for (p, c) in current if p == pin), cls)
                    refined[(pin, new_cls)] = refined.get((pin, new_cls), 0) + n
                else:
                    refined[(pin, cls)] = refined.get((pin, cls), 0) + n
            previous = refined
        n, clines = compare_debt(current, previous, resolutions, tname)
        # 2026-12-29 (main 14:40): the previous-commit comparison is reported, not thresholded. A shrink-only rule
        # that only looks at the parent cannot see stepwise growth, so the thresholds are the WRITTEN baseline; this
        # call still prints what changed since the parent, and it no longer decides the exit code.
        if n:
            print("DEBT_DRIFT_FROM_PARENT n=%d - reported, not thresholded" % n)
        for line in clines:
            print(line)
    unexplained = sum(n for _k, n in parts)
    print("DISPATCH_PINS_DEBT unexplained=%d recorded=%d (%s) scope refs=%d commits=%d tip=%s "
          "baseline_first_run=%d baseline_no_card_named=%d baseline_landing_commit_empty=%d"
          % (unexplained, sum(current.values()), " + ".join("%s=%d" % kv for kv in parts) or "none",
             nrefs, ncommits, tip, b_first_run, b_no_card, b_landing_empty))
    # 2026-12-29 (main 14:34): a baseline larger than what this run measured is not a pass. The debt file carried 248
    # rows and 614 occurrences while this clone could find one pin it could not resolve, and the gate printed
    # `unexplained=0` and `DISPATCH_PINS_OK` over it - a green standing on a number that no longer described anything.
    # A file bigger than the measurement makes "the population did not grow" meaningless, because the thing it compares
    # against is not the thing it measured. The check is the comparison itself, and it reds.
    # 2026-12-29 (main 14:37): the two numbers move in opposite directions, so they are printed and thresholded
    # separately, and both are read from the WRITTEN baseline rather than from the previous commit.
    distinct_absent = len({pin for (pin, cls) in current if cls == "absent_from_origin"})
    distinct_unrefed = len({pin for (pin, cls) in current if cls == "present_at_origin_unrefed"})
    stated = measured_in_line(debt_path)
    if stated:
        print("DEBT_MEASURED_IN %s" % stated)
    else:
        print("DEBT_MEASURED_IN_UNSTATED - the debt file does not say which clone produced its numbers, so its "
              "counts cannot be compared with any other run's")
    # 2026-12-29 (main 14:58): `reachable` is the ledger's pins MINUS the pins the file names, not the ledger count
    # minus two file counts. The two differ the moment the file carries a pin the ledger does not: five phantom rows
    # printed `unrefed=249 reachable=316` over a 569-pin ledger, i.e. a file defect silently moved a measurement.
    file_pins = {pin for (pin, _cls) in current}
    print("DEBT absent=%d (may not grow) unrefed=%d (may not shrink) reachable=%d"
          % (distinct_absent, distinct_unrefed, len(distinct_pins_dispatch - file_pins)))
    written = stated_baseline(debt_path)
    baseline_unstated = written is None
    absent_grew = unrefed_shrank = False
    if written is None:
        print("DEBT_BASELINE_UNSTATED - the debt file carries no `# baseline absent=N unrefed=M` line, so growth "
              "can only be judged against the previous commit - and a previous-commit rule cannot see stepwise "
              "growth")
    else:
        base_abs, base_unref = written
        if distinct_absent > base_abs:
            absent_grew = True
            print("DEBT_ABSENT_GREW absent=%d baseline=%d - the debt may not grow; each new pin needs its own "
                  "sentence" % (distinct_absent, base_abs))
        if distinct_unrefed < base_unref:
            unrefed_shrank = True
            print("DEBT_UNREFED_SHRANK unrefed=%d baseline=%d - a pin that is no longer served by sha has moved "
                  "into the debt; absent must have grown by the same number" % (distinct_unrefed, base_unref))
        print("DEBT_DRIFT absent=%d baseline_absent=%d unrefed=%d baseline_unrefed=%d - measured against the "
              "WRITTEN baseline, not against the previous commit" % (distinct_absent, base_abs, distinct_unrefed, base_unref))
    # 2026-12-29 (main 15:02): `DEBT_BASELINE_STALE` is gone from the code and stays in the record with its reason.
    # It compared two populations: the debt file's whole ledger (248 pins / 614 occurrences, measured at bm6 across
    # every tree) against this run's routing-scoped subset (`pin_tree=goreda/bridge` plus the rows that never recorded
    # a tree). Once the ledger recorded its trees, those two numbers could never agree again, so the check redded
    # forever on a comparison that had stopped meaning anything - a number read without its scope, again.
    # Its job narrows to the file's own account of itself: the pin total written in `# measured_in=` must be the sum of
    # the components that same line states, and the rows the file carries must be exactly the unrefed and absent it
    # states. One population, one file, nothing outside it. A phantom row makes the file disagree with its own
    # sentence (253 + 321 = 574 != 569) and this reds on it. Growth and shrink are DEBT_ABSENT_GREW and
    # DEBT_UNREFED_SHRANK, which read the written baseline.
    total_disagrees = False
    stated_pins_line = stated_pins(debt_path)
    if stated_pins_line is not None:
        stated_total, stated_reach, stated_unref, stated_abs = stated_pins_line
        if (stated_total != stated_reach + stated_unref + stated_abs
                or distinct_unrefed != stated_unref or distinct_absent != stated_abs):
            total_disagrees = True
            print("DEBT_TOTAL_DISAGREES_WITH_STATED stated_pins=%d stated_components=%d+%d+%d file_unrefed=%d "
                  "file_absent=%d - the file's own sentence and the file's own rows disagree, so one of the two was "
                  "written by a run that measured something else"
                  % (stated_total, stated_reach, stated_unref, stated_abs, distinct_unrefed, distinct_absent))
    if findings:
        print("DISPATCH_PINS_RED rows=%d findings=%d resolved=%d resolved_scope=pin-cells distinct_resolved=%d"
              % (rows, len(findings), resolved, len(resolved_pins)))
    if (findings or unexplained or total_disagrees or baseline_unstated or absent_grew or unrefed_shrank
            or not stated):
        return 1
    print("DISPATCH_PINS_OK rows=%d resolved=%d resolved_scope=pin-cells distinct_resolved=%d objects=this-clone"
          % (rows, resolved, len(resolved_pins)))
    return 0


if __name__ == "__main__":
    sys.exit(main())
