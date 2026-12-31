#!/usr/bin/env python3
"""Rule 189: a cut is not complete until its card is a row in the target lab's queue file.

A card that exists only under packets/ is a card nobody is working on: it was cut, placed, and never read.
The gate takes a cut directory (packets/<dia>-<hhmm>), finds the lab each card was dispatched to in
docs/DISPATCH.tsv, and requires a queue row for that card in QUEUE-1NS.md (lab 1ns) or
QUEUE-IN2TINCT.md (lab in2).

Usage: check-cut-is-queued.py [--ref] [--window HOURS] [cut dir ...]

A cut directory is one whose diff touches a file other than MANIFEST.tsv: a push that only renews manifests is a
record renewal, not a cut (2026-12-25, main). TASK.md, SPEC.md and payload files count added or modified, which is
the case --diff-filter=A would have opened.

--ref reads the cut directories origin/main...HEAD adds or changes, so the gate still sees a cut after it is
committed. Without it the gate reads only the uncommitted tree, which is how a cut reached main with no queue
row on 2026-12-23 03:39. Rule 191 rides here too: a cut directory named for a time later than now is red.

--window HOURS reads every cut directory stamped inside that window, whether or not this tree added it. --ref
alone reads the diff in front of the tree, and the desk commits its cuts straight to main, so a desk-side cut is
never in that diff: on 2026-12-23 09:43 a card was cut, dispatched the same minute, and had no row in
QUEUE-1NS.md while this gate was green about it (main, 2026-12-23 12:57). A window is the shape that sees the
cut wherever it was committed. A card that has already come back is exempt as before (closed_now), so the window
flags a fresh cut that nobody queued, not the history of every cut that has since returned.
Exit 0 green, 1 red.
"""
import datetime
import hashlib
import os
import pathlib
import re
import subprocess
import sys as _sys

_sys.path.insert(0, str(__import__('pathlib').Path(__file__).resolve().parent))
import gatebase  # noqa: E402
import sys

sys.path.insert(0, str(pathlib.Path(__file__).resolve().parent))
import card_identity  # noqa: E402
import gate_line

ROOT = pathlib.Path(os.environ.get("CUT_ROOT") or pathlib.Path(__file__).resolve().parent.parent)
# 2026-12-25 (main): `desk` is a lab with a queue now. A card whose defect and fix are both in bridge tooling has no
# product lab to own it, and until today the gate could only say "a bridge-internal card, not unqueued work" - true,
# but it meant the desk's own cards were the one class nobody checked a row for. QUEUE-DESK.md is that queue, and the
# desk is named in the DISPATCH row as the claiming seat.
QUEUES = {"1ns": "QUEUE-1NS.md", "in2": "QUEUE-IN2TINCT.md", "desk": "QUEUE-DESK.md"}
# 2026-12-25: this pattern required a backtick right after the pipe, and neither queue file writes one - the rows
# read `| in2-222 | `recorded` | ...` and `| 1ns-278 | `open` | ...`, with the backticks on the STATE cell. So
# every current row in QUEUE-IN2TINCT.md and QUEUE-1NS.md was invisible to this gate, and the two cards queued at
# 14:05 the same morning came back CUT_QUEUED_MISSING with their rows in the file: a false red about a whole lab,
# not a missing row. Both shapes are read now; the header row (`| Row |`) matches and never equals a card name.
ROW = re.compile(r"^\|\s*`?([^`|\s]+)`?\s*\|")
import gatebase


def labs():
    """card -> lab, from the DISPATCH header rather than a counted column."""
    p = ROOT / "docs" / "DISPATCH.tsv"
    if not p.exists():
        return {}
    lines = [l for l in p.read_text(encoding="utf-8").split("\n") if l.strip()]
    head = lines[0].split("\t")
    if "card" not in head or "lab" not in head:
        return {}
    ci, li = head.index("card"), head.index("lab")
    return {r.split("\t")[ci].strip(): r.split("\t")[li].strip() for r in lines[1:]}


def ahead_frozen():
    """Rule 191: cut directories named for a time later than the clock at the cut, kept by name and not renamed."""
    p = ROOT / "tools/cut-dir-ahead-baseline.txt"
    if not p.exists():
        return set()
    return {l.split("\t")[0].strip() for l in p.read_text(encoding="utf-8").split("\n") if l.strip() and not l.startswith("#")}


def closed_now(card):
    """A card that came back has left the queue by design: rule 192 generates the queue, and a returned card is not open."""
    p = ROOT / "docs" / "DISPATCH.tsv"
    if not p.exists():
        return False
    lines = [l for l in p.read_text(encoding="utf-8").split("\n") if l.strip()]
    head = lines[0].split("\t")
    ci, si = head.index("card"), head.index("status")
    # The LAST row for the card is the one that says where it stands: this returned on the first matching row, so
    # a card whose earlier row said "placed" and whose later row says "closed 2026-12-23" was read as open and
    # flagged CUT_QUEUED_MISSING (2026-12-23 12:58, implement-a-fontsize-refusal-names-its-cause).
    for line in reversed([l for l in lines[1:] if l.split("\t")[ci].strip() == card]):
        c = line.split("\t")
        if True:
            # A status cell that begins with a quote is a quoted status, not a different one: a cell reading
            # "closed 2026-12-23 gave the word "closed and never matched the terminal set (2026-12-23 12:59).
            first = (c[si].strip().split() or [""])[0].strip('";,')
            # "closed" and "accepted" were missing from this set, so a card the desk had closed came back as
            # CUT_QUEUED_MISSING once the window read it: implement-a-fontsize-refusal-names-its-cause is
            # "closed 2026-12-23 - defect not present at 2ddfc14e" and the gate called it unqueued work
            # (2026-12-23 12:58). A closed card is not open work, which is what this predicate means.
            return first in {"returned", "returned-unlanded", "landed", "dropped", "withdrawn", "retired",
                             "superseded", "not-a-card", "invalid-packet:", "closed", "accepted"}
    return False


def queued(card, queue):
    p = ROOT / queue
    if not p.exists():
        return False
    return any(m.group(1).strip() == card for m in (ROW.match(l) for l in p.read_text(encoding="utf-8").split("\n")) if m)


def stamp_ok(d):
    """Rule 191: the directory name is the local clock at the cut, never a time that has not happened."""
    m = re.search(r"dia-(\d{8})-(\d{4})$", d.name)
    if not m:
        return True, ""
    try:
        when = datetime.datetime.strptime(m.group(1) + m.group(2), "%Y%m%d%H%M")
    except ValueError:
        return False, "unreadable stamp"
    now = datetime.datetime.now()
    if when > now:
        return False, f"named {when:%Y-%m-%d %H:%M} but the clock reads {now:%H:%M}"
    return True, ""


MANIFEST_ONLY = {}


def cut_today(d):
    """True when the card was cut on or after the rule's date: the window this gate's rule is about.

    It used to mean "stamped today", which excused a card cut yesterday as readily as one cut in November, so the
    window was one calendar day wide and everything older fell outside it (main, 2026-12-29). The date is read in one
    place now - gatebase.is_new_cut - so this gate and the other three that ask "was this newly cut" cannot drift.
    The name stays: the function still answers "is this inside the rule's window", and renaming it would make the
    call sites read as if the answer changed shape.

    Main, 2026-12-26 21:20: fixing a file in a cut directory from last week is not a new cut, and demanding a queue
    row for every card in it would either add rows that say "queued" about work nobody is doing, or block the fix.
    The exclusion is printed and counted - an exclusion nobody can see is the same fault as a count with no fact
    behind it.
    """
    return gatebase.is_new_cut(d)


def cut_dirs_from_paths(paths):
    """A cut directory is one whose diff touches something other than MANIFEST.tsv.

    2026-12-25 (main): the selection was every path under packets/, so a push that renews 92 manifests and creates
    nothing read as cut directories with no queue row - 0054 was refused with 29 CUT_QUEUED_MISSING lines for cards
    cut on 2026-12-19 whose packets that push only renewed. `--diff-filter=A` would fix that case and open the one
    this gate exists for: a re-cut of an existing packet's TASK.md or payload is a modification, not an addition.
    The line is drawn on the file instead of the status: a manifest is a record of a payload, and renewing a record
    is not cutting a card. TASK.md, SPEC.md and every payload file still count, added or modified.
    """
    cuts, manifest_only = set(), {}
    for path in paths:
        parts = path.split("/")
        if len(parts) < 3 or parts[0] != "packets":
            continue
        d = "/".join(parts[:2])
        if pathlib.PurePosixPath(path).name == "MANIFEST.tsv":
            manifest_only.setdefault(d, set()).add("/".join(parts[:3]))
        else:
            cuts.add(d)
    # Both units are kept. A manifest renewal is counted per packet, because a packet is what a reader hears when
    # the line says a renewal, and per date directory, because that is the unit the selection runs in. On the push
    # that renewed 92 packets the line said "52 directories" and a reader took it for 52 packets (main, 2026-12-25).
    for d, packets in manifest_only.items():
        if d not in cuts:
            MANIFEST_ONLY.setdefault(d, set()).update(packets)
    return sorted(cuts)


# A near-miss redaction or correction is a REFUSAL, not a message (main, 2026-12-27): the gate printed "REFUSED" and
# exited 0 on a real cut, so the word was on a line about a run that refused nothing. These are counted as violations
# by main(), which is what makes the word true.
NEAR_MISS_REFUSED = []

REDACTION_MARKER = re.compile(r"^\[product source removed 2026-12-25: \d+ lines of product code; BLOCK 2536\(a\)\]$")


def inside_a_fence(removed_old, base):
    """The paths whose removed lines sit inside a fence in the old file."""
    for path, olds in removed_old.items():
        if not olds:
            continue
        old = subprocess.run(["git", "show", "%s:%s" % (base, path)], capture_output=True, text=True, cwd=str(ROOT))
        if old.returncode != 0:
            continue
        fence, state = False, {}
        for n, line in enumerate(old.stdout.split("\n"), 1):
            if re.match(r"^\s*(```|~~~)", line):
                fence = not fence
                state[n] = True
                continue
            state[n] = fence
        if any(state.get(n, False) for n in olds):
            yield path


def redaction(base):
    """(ok, packets, blocks, lines, reason). A redaction removes fenced product code and nothing else.

    The redaction that took 906 blocks off the cards modified card text, and this gate counts a modified card as a
    re-cut - correctly, because a re-cut is what a modified card usually is. The sub-case is decided on the SHAPE of
    the diff rather than on a word in a commit message, because a rule about shape is checkable and a message is not
    (main, 2026-12-25). Four conditions, all mechanical:
      1. every removed line was inside a fenced block in the old file - one removed line outside a fence and this is
         not a redaction, because that is how a redaction commit would also quietly change what a card asks;
      2. every added line is the marker exactly - a marker-shaped line with an argument in it is not a marker;
      3. the debt list shrinks by exactly the number of markers added, and the product-source gate reads blocks=0;
      4. the commit records itself: its message carries `REDACTION blocks=<n> lines=<m>` with these numbers, because
         an exception with no record of its uses is a hole with good manners.
    """
    r = subprocess.run(["git", "diff", "-U0", gatebase.range_args(base), "--", "packets/", "receipts/", "returns/"],
                       capture_output=True, text=True, cwd=str(ROOT))
    if r.returncode != 0 or not r.stdout.strip():
        return False, set(), 0, 0, "no diff"
    cur = None
    removed_old, added = {}, {}
    removed_any = 0
    for line in r.stdout.split("\n"):
        if line.startswith("+++ b/"):
            cur = line[6:]
            removed_old.setdefault(cur, [])
            added.setdefault(cur, [])
            continue
        m = re.match(r"^@@ -(\d+)(?:,(\d+))? \+\d+(?:,(\d+))? @@", line)
        if m and cur:
            start = int(m.group(1)); count = int(m.group(2) or 1)
            removed_old[cur].extend(range(start, start + count))
            continue
        if line.startswith("-") and not line.startswith("---") and cur:
            removed_any += 1
            continue
        if line.startswith("+") and not line.startswith("+++") and cur:
            added[cur].append(line[1:])
    if not removed_any:
        # Nothing was removed, so this is not a redaction attempt at all - it is an ordinary cut adding card files.
        # Measured 2026-12-27: the newest real cut printed CUT_QUEUED_REDACTION_REFUSED and exited 0, so the word
        # refused was on a line about a run that refused nothing.
        return False, set(), 0, 0, "nothing removed"
    # A redaction removes FENCED product code. A diff that removes only ordinary lines - a manifest row being
    # replaced, a card sentence edited - is not an attempt at one, and refusing it was measured wrong the same day:
    # the desk's own manifest update was refused as a near-miss redaction. The fence is what makes the shape.
    if not any(inside_a_fence(removed_old, base)):
        return False, set(), 0, 0, "nothing removed inside a fence"
    if not added or not any(added.values()):
        return False, set(), 0, 0, "no added line"
    for path, adds in added.items():
        for a in adds:
            if not REDACTION_MARKER.match(a):
                return False, set(), 0, 0, "an added line is not the marker: %r" % a[:80]
    # condition 1: every removed line was inside a fence in the old file
    for path, olds in removed_old.items():
        if not olds:
            continue
        old = subprocess.run(["git", "show", "%s:%s" % (base, path)], capture_output=True, text=True, cwd=str(ROOT))
        if old.returncode != 0:
            return False, set(), 0, 0, "cannot read %s at the base" % path
        fence = False
        state = {}
        for n, line in enumerate(old.stdout.split("\n"), 1):
            if re.match(r"^\s*(```|~~~)", line):
                fence = not fence
                state[n] = True
                continue
            state[n] = fence
        outside = [n for n in olds if not state.get(n, False)]
        if outside:
            return False, set(), 0, 0, "%s removes %d line(s) outside a fence (first at %d)" % (path, len(outside), outside[0])
    blocks = sum(len(v) for v in added.values())
    lines = sum(len(v) for v in removed_old.values())
    # condition 3: the debt list shrank by the number of markers, and the gate reads blocks=0
    g = subprocess.run(["python3", "tools/check-no-product-source.py"], capture_output=True, text=True, cwd=str(ROOT))
    m = re.search(r"\bblocks=(\d+)", g.stdout)
    if not m or int(m.group(1)) != 0:
        return False, set(), blocks, lines, "the product-source gate still reads blocks=%s" % (m.group(1) if m else "?")
    # The count has one meaning or it is not a count: the markers this diff adds must equal the markers in the tree.
    # On 2026-12-25 a commit recorded 906 while the gate counted 900 - the six came from the desk's own script counting
    # blocks it replaced rather than lines it wrote - and a reader comparing the two would have found a gap that meant
    # nothing (main). A disagreement is a refusal, not a footnote.
    in_tree = 0
    for f in list((ROOT / "packets").rglob("*.md")) + list((ROOT / "receipts").rglob("*.md")) + list((ROOT / "returns").rglob("*.md")):
        try:
            in_tree += sum(1 for line in f.read_text(encoding="utf-8", errors="replace").split("\n") if REDACTION_MARKER.match(line))
        except OSError:
            continue
    if in_tree != blocks:
        return False, set(), blocks, lines, ("the diff adds %d marker line(s) and the tree holds %d: the count has "
                                             "two meanings, so it is refused" % (blocks, in_tree))
    # condition 4: the commit records itself
    msg = subprocess.run(["git", "log", "-1", "--format=%B"], capture_output=True, text=True, cwd=str(ROOT)).stdout
    if not re.search(r"REDACTION blocks=%d lines=%d" % (blocks, lines), msg):
        return False, set(), blocks, lines, "the commit does not record REDACTION blocks=%d lines=%d" % (blocks, lines)
    packets = set()
    for path in added:
        parts = path.split("/")
        if len(parts) >= 3 and parts[0] == "packets":
            packets.add("/".join(parts[:2]))
    return True, packets, blocks, lines, "ok"


PLACEHOLDERS = ("[product blob]", "[product path]", "[product pin]")

# 2026-12-29 (main): a card line may also be corrected when the push carries a DECLARATION for that exact line -
# a queue file names the packet, the removed line VERBATIM, and the reason - and the added line carries no new work.
# Narrow on purpose: the locator substitution below is unchanged, and a sentence nobody declared is still a cut.
# Why it exists: the desk corrected `in2-185`'s base sentence from "Base export: files/..." to "the base is named by
# sha256", which is a fact about what the packet holds, and the gate refused it as a cut. The line is carried verbatim
# rather than by digest because a published sha256 of text this tree does not carry is itself a locator the
# public-locator gate refuses.
DECLARED = re.compile(r'^CORRECTION (\S+) line="(.*)" :: (\S.*)$')
DECLARED_USED = []
PATH_TOKEN = re.compile(r"[A-Za-z0-9_][A-Za-z0-9_./-]*\.(?:md|txt|py|sh|swift|json|tsv|csv|yml|yaml)")
DIGEST = re.compile(r"\b[0-9a-f]{64}\b")


def line_sha(line):
    """The identity of a line, printed on a declaration line so a reader can find it without counting characters."""
    return hashlib.sha256(line.encode("utf-8")).hexdigest()[:12]


def declarations():
    """{(packet dir, the removed line verbatim): reason} read from the queue files at this tree's root.

    The declaration is evidence in the tree, never a word in a commit message: the same rule the redaction marker
    follows. The removed line is carried verbatim rather than by digest - a published sha256 of text this tree does
    not carry is itself a locator the public-locator gate refuses - and it must match byte for byte.
    """
    out = {}
    for q in sorted(ROOT.glob("QUEUE-*.md")):
        try:
            text = q.read_text(encoding="utf-8")
        except OSError:
            continue
        for line in text.split("\n"):
            m = DECLARED.match(line.strip())
            if m:
                out[(m.group(1), m.group(2))] = m.group(3)
    return out


def packet_holds(packet, token):
    """Whether a file this packet carries contains this token."""
    for f in sorted((ROOT / packet).rglob("*")):
        if not f.is_file() or f.name == "MANIFEST.tsv":
            continue
        try:
            if token in f.read_text(encoding="utf-8", errors="replace"):
                return True
        except OSError:
            continue
    return False


def declared(path, old, new, decls):
    """(ok, reason) for one changed line: declared verbatim, and the added line asks for no new work.

    "No new work" is measured, not judged: the added line may name no path the removed line did not already name,
    and may carry no digest the packet does not already hold. A promise to produce a file, or a fresh identity,
    fails both and stays a cut.
    """
    packet = path.rsplit("/", 1)[0] if "/" in path else path
    reason = decls.get((packet, old)) if decls else None
    if reason is None:
        return False, "no declaration carries this line verbatim"
    if not reason.strip():
        return False, "the declaration carries no reason"
    invented = sorted(set(PATH_TOKEN.findall(new)) - set(PATH_TOKEN.findall(old)))
    if invented:
        return False, "the added line names a path the removed line did not: %s" % ", ".join(invented[:3])
    for d in sorted(set(DIGEST.findall(new)) - set(DIGEST.findall(old))):
        if not packet_holds(packet, d):
            return False, "the added line carries a digest the packet does not hold: %s" % d
    DECLARED_USED.append((packet, old[:60]))
    return True, "ok"


def correction_lines(pairs, decls=None):
    """(ok, reason). A substitution of locators is a correction, not a cut. Per LINE, three conditions.

    2026-12-26 (main): the gate read any modified card as a re-cut, which was right until the desk had to take product
    blob identities out of ninety public cards. Every edit to a card's TASK.md or SPEC.md then looked like a cut of a
    card nobody queued, and the refusal was correct by the rule and wrong about the tree. The sub-case is decided on
    the shape of the diff, like the redaction sub-case above, and never on a word in a commit message:
      1. per line, not per file and not per commit - the added line must be the removed line with a locator replaced by
         a placeholder. One added line of instruction text anywhere in the push and this is not a correction;
      2. the direction is checked, but not in bytes. A placeholder is LONGER than the abbreviation it replaces -
         `[product blob]` is fourteen characters and the identity it hides was eight - so a byte test would refuse every
         real substitution and accept an invented sentence that happened to be short. What is checked instead is that
         every non-placeholder character of the added line appears in the removed line in the same order (which is what
         the match does) and that each placeholder covers a non-empty span of the removed line, so nothing is invented
         and no identity is left behind;
      3. an added line with no removed line beside it is an addition, and an addition is a cut.
    A push that carries a correction and a real cut together fails condition 3 and is refused as a cut: the exemption
    fails closed, because the alternative is an exemption that hides a new card.
    """
    if not pairs:
        return False, "no changed line pair"
    for path, old, new in pairs:
        if old is None:
            return False, "a line is added with no line removed beside it: %r" % new[:70]
        rx = re.escape(new)
        for ph in PLACEHOLDERS:
            rx = rx.replace(re.escape(ph), r"(.+?)")
        m = re.fullmatch(rx, old)
        if m:
            if any(g is None or g == "" for g in m.groups()):
                return False, "a placeholder covers nothing in the removed line: %r" % new[:70]
            continue
        dok, why = declared(path, old, new, decls)
        if not dok:
            return False, ("an added line is not the removed line with locators substituted, and %s: %r"
                           % (why, new[:70]))
    return True, "ok"


def correction(base):
    """(ok, packets, files, lines, reason) for the diff in front of this tree, packets/ only."""
    r = subprocess.run(["git", "diff", "-U0", gatebase.range_args(base), "--", "packets/"],
                       capture_output=True, text=True, cwd=str(ROOT))
    if r.returncode != 0 or not r.stdout.strip():
        return False, set(), 0, 0, "no diff"
    cur = None
    pending = []
    pairs = []
    for line in r.stdout.split("\n"):
        if line.startswith("+++ b/"):
            cur = line[6:]
            pending = []
            continue
        if line.startswith("--- a/") or line.startswith("diff --git") or line.startswith("@@"):
            continue
        if not cur or pathlib.PurePosixPath(cur).name == "MANIFEST.tsv":
            continue
        if line.startswith("-"):
            pending.append(line[1:])
        elif line.startswith("+"):
            old = pending.pop(0) if pending else None
            pairs.append((cur, old, line[1:]))
    if pairs and all(o is None for _p, o, _n in pairs):
        # Every added line stands alone: nothing was removed, so no correction was attempted and the word refused
        # would again be printed on a run that refused nothing (measured 2026-12-27 on the newest real cut).
        return False, set(), 0, 0, "nothing removed"
    ok, reason = correction_lines(pairs, declarations())
    if not ok:
        return False, set(), 0, 0, reason
    packets = {"/".join(p.split("/")[:2]) for p, _o, _n in pairs if p.count("/") >= 1}
    return True, packets, len({p for p, _o, _n in pairs}), len(pairs), "ok"


def self_test():
    """Two arms, and the negative is the one that matters."""
    ok = True
    good = [("packets/d/x/SPEC.md", "the blob 1a2b3c4 sits at the path", "the blob [product blob] sits at the path"),
            ("packets/d/x/TASK.md", "run files/check.py and compare", "run files/check.py and compare")]
    okk, why = correction_lines(good)
    print("SELFTEST correction_substitution %s reason=%s" % ("OK" if okk else "FAIL", why))
    ok = ok and okk
    bad = good + [("packets/d/x/SPEC.md", "a card asks for one thing", "a card asks for one thing and also this")]
    nok, why = correction_lines(bad)
    good_neg = (not nok)
    print("SELFTEST correction_with_added_sentence %s reason=%s" % ("OK" if good_neg else "FAIL", why))
    ok = ok and good_neg
    invented = [("packets/d/x/SPEC.md", "the blob 1a2b3c4", "the blob [product blob] and also a sentence")]
    lok, why = correction_lines(invented)
    good_dir = (not lok)
    print("SELFTEST correction_invents_text %s reason=%s" % ("OK" if good_dir else "FAIL", why))
    ok = ok and good_dir
    print("CUT_QUEUED_SELFTEST_%s" % ("OK" if ok else "FAIL"))
    return 0 if ok else 1


def ref_dirs():
    """The cut directories the diff in front of this tree adds or changes.

    2026-12-25 (main): the range was read from CUT_REF_RANGE with a name default and the git call's return code was
    never checked, so a clone whose origin/main was missing read an empty diff, printed CUT_QUEUED_NO_CUT and exited
    0 - and a clone whose origin/main was stale read 43 commits of other people's work as this push and printed five
    violations for cards the push never touched. The base is resolved once, as a sha, and a failed read is red.
    """
    base = gatebase.resolve()
    # cwd=ROOT: the git read used to run wherever the caller stood, so with CUT_ROOT pointing at another tree this
    # selection read the caller's repository instead of the tree the rest of the run reads.
    # --name-status, not --name-only: a DELETION is not a cut. On 2026-12-25 a push that removed 142 product-source
    # files under 22 packets read as 22 cut directories and was refused with 11 CUT_QUEUED_UNLABELLED lines for cards
    # cut months earlier - the purge could not land because the gate counted the files leaving as a card arriving.
    # Cutting a card means files arriving: added (A) or modified (M). A deletion, a rename or a copy is a change to
    # what a packet holds, not a new card, and the queue rule is about cards nobody queued.
    r = subprocess.run(["git", "diff", "--name-status", gatebase.range_args(base), "--", "packets/"],
                       capture_output=True, text=True, cwd=str(ROOT))
    if r.returncode != 0:
        raise gatebase.BaseUnresolved("git diff %s failed in %s: %s"
                                      % (gatebase.range_args(base), ROOT, (r.stderr or "").strip()[:200]))
    kept = []
    for line in r.stdout.split("\n"):
        if not line.strip():
            continue
        f = line.split("\t")
        status, path = f[0], f[-1]
        if status.startswith("D"):
            continue
        kept.append(path)
    red_ok, red_packets, red_blocks, red_lines, red_reason = redaction(base)
    if red_ok:
        # A redaction is not a re-cut. Named on the line with its counts, so the exception is visible in every run
        # rather than remembered by whoever wrote it.
        print("CUT_QUEUED_REDACTION blocks=%d lines=%d packets=%d (a diff that only removes fenced product code and "
              "adds the marker is a redaction, not a cut)" % (red_blocks, red_lines, len(red_packets)))
        kept = [p for p in kept if "/".join(p.split("/")[:2]) not in red_packets]
    elif kept and red_reason not in ("no diff", "no added line", "nothing removed", "nothing removed inside a fence"):
        # A push that removes fenced code and does not satisfy every condition is refused with the reason, because
        # the near-miss is the case that matters: a redaction commit that also edits a line of the card.
        NEAR_MISS_REFUSED.append("redaction: %s" % red_reason)
        print("CUT_QUEUED_REDACTION_REFUSED %s" % red_reason)
    cor_ok, cor_packets, cor_files, cor_lines, cor_reason = correction(base)
    if cor_ok:
        # A correction is not a cut. Named on the line with its counts, so the exemption is visible in every run
        # rather than remembered by whoever wrote it.
        print("CUT_QUEUED_CORRECTION files=%d lines=%d packets=%d declared=%d (a diff that only replaces a locator "
              "with a placeholder, or rewrites a line a queue file declares by sha256, is a correction, not a cut)"
              % (cor_files, cor_lines, len(cor_packets), len(DECLARED_USED)))
        for packet, head in sorted(DECLARED_USED):
            # Named per line in every run, so the exemption is visible rather than remembered.
            print("CUT_QUEUED_CORRECTION_DECLARED packet=%s line=%r" % (packet, head))
        kept = [p for p in kept if "/".join(p.split("/")[:2]) not in cor_packets]
    elif kept and not NEAR_MISS_REFUSED and cor_reason not in ("no diff", "no changed line pair", "nothing removed"):
        NEAR_MISS_REFUSED.append("correction: %s" % cor_reason)
        print("CUT_QUEUED_CORRECTION_REFUSED %s" % cor_reason)
    return [pathlib.Path(d) for d in cut_dirs_from_paths(kept)]


def window_dirs(hours):
    """Every packets/dia-<date>-<hhmm> stamped inside the window, committed by anyone."""
    if hours <= 0:
        return []
    now = datetime.datetime.now()
    out = []
    for d in sorted((ROOT / "packets").glob("dia-*")):
        if not d.is_dir():
            continue
        m = re.search(r"dia-(\d{8})-(\d{4})$", d.name)
        if not m:
            continue
        try:
            when = datetime.datetime.strptime(m.group(1) + m.group(2), "%Y%m%d%H%M")
        except ValueError:
            continue
        if (now - when).total_seconds() <= hours * 3600:
            out.append(pathlib.Path("packets") / d.name)
    return out


def worktree_dirs():
    """Cut directories this tree is holding, oldest first: the working tree's own changes under packets/."""
    out = subprocess.run(["git", "status", "--porcelain", "packets"], capture_output=True, text=True,
                         cwd=str(ROOT)).stdout
    paths = []
    for l in out.split("\n"):
        if not l.strip():
            continue
        path = l[3:] if len(l) > 3 else ""
        if " -> " in path:
            path = path.split(" -> ", 1)[1]
        paths.append(path.strip().strip('"'))
    # The working tree is a diff too, so a manifest renewal held uncommitted is not a cut here either.
    return [pathlib.Path(d) for d in cut_dirs_from_paths(paths)]


# A card is a directory that carries its own marker file; a subdirectory is not a card because it is a
# subdirectory. Measured 2026-12-26: packets/w-0218-photon-source-noise holds evidence/, media/, results/ and
# product-root-* as its BODY, and the gate counted each as a card and printed eight CUT_QUEUED_UNLABELLED lines
# for one packet that has a DISPATCH row. Writing DISPATCH rows for those directories would have made the ledger
# call a card something that is not one, which is worse than the gate being wrong.
# One definition of a card, shared with the other gates that ask the same question (tools/card_identity.py). This set
# used to carry MANIFEST.tsv, so a payload directory that another gate had asked for a manifest was read here as a card
# and refused for having no queue row (measured 2026-12-31 14:34).
CARD_MARKERS = card_identity.CARD_MARKERS


def carries_marker(d):
    return any((d / m).is_file() for m in CARD_MARKERS)


def cut_dirs(argv, use_ref=False, window=0):
    if argv:
        bad = [a for a in argv if not (ROOT / a).is_dir()]
        if bad:
            # A positional that is not a directory used to be accepted in silence, and the run then found no
            # packet under it and printed cards=0 violations=0 CUT_QUEUED_OK. That is a green about nothing:
            # `--ref HEAD` was read as a cut directory named HEAD for as long as this gate has existed.
            raise SystemExit("CUT_QUEUED_BAD_DIR %s: not a cut directory (--ref takes no value)" % ", ".join(bad))
        return [pathlib.Path(a) for a in argv]
    dirs = []
    if use_ref:
        dirs += ref_dirs()
    dirs += window_dirs(window)
    if use_ref or window:
        # 2026-12-24 (main): an uncommitted cut is in neither ref_dirs() (it is not in origin/main...HEAD) nor
        # window_dirs() (it is not a packets/dia-* stamped inside the window), so with --ref --window this gate
        # printed NO_CUT and returned 0 while precut's own PKT_DIRS was non-empty: green with a cut in hand.
        # The newest working-tree cut is unioned here, the same rule the fallback below uses.
        dirs += worktree_dirs()[-1:]
    seen, out = set(), []
    for d in dirs:
        if str(d) not in seen:
            seen.add(str(d))
            out.append(d)
    if use_ref or window:
        return out
    return worktree_dirs()[-1:]


def note_manifest_only():
    """Named, counted, and on every pass line: a directory this run did not read is not a directory it cleared."""
    if MANIFEST_ONLY:
        pkts = sum(len(v) for v in MANIFEST_ONLY.values())
        print("CUT_QUEUED_MANIFEST_ONLY %d date-director%s (%d packet%s) changed only MANIFEST.tsv and %s not read "
              "as a cut: renewing a record is not cutting a card (newest %s)"
              % (len(MANIFEST_ONLY), "y" if len(MANIFEST_ONLY) == 1 else "ies", pkts, "" if pkts == 1 else "s",
                 "was" if len(MANIFEST_ONLY) == 1 else "were", sorted(MANIFEST_ONLY)[-1]))


def main(argv):
    if "--self-test" in argv:
        return self_test()
    lab = labs()
    use_ref = "--ref" in argv
    if use_ref:
        # A GATE THAT CANNOT READ ITS OWN INVOCATION DOES NOT JUDGE THE WORLD (main, 2026-12-30 11:24). --ref takes no
        # value; a value passed after it used to be read as a cut directory named after that value, and the gate then
        # printed a verdict about queue rows when what it had failed to do was read its argument.
        _i = argv.index("--ref")
        if _i + 1 < len(argv) and not argv[_i + 1].startswith("-"):
            print("BAD_INVOCATION check-cut-is-queued.py: --ref takes no value, and %r was passed after it; this run "
                  "read no cut directory and makes no statement about queue rows" % argv[_i + 1])
            raise SystemExit(2)
    window = 0
    for i, a in enumerate(argv):
        if a == "--window" and i + 1 < len(argv):
            try:
                window = int(argv[i + 1])
            except ValueError:
                print("CUT_QUEUED_BAD_WINDOW --window needs a number of hours")
                return 1
    argv = [a for a in argv if not a.startswith("--")]
    if window:
        skip = {str(window)}
        argv = [a for a in argv if a not in skip]
    dirs = cut_dirs(argv, use_ref, window)
    if not dirs:
        # 2026-12-25 (main): this line read "no cut directory in this tree's diff and none stamped inside the
        # window", and on the desk it was read as "no cut" while two cut directories named 07:22 and 07:39 sat in
        # the tree. The sentence was true about the diff and the window and silent about the tree, which is the
        # half the reader supplied. What the run did not look at is now counted with it: the accusation a reader
        # needs is "packet var, queue row yok", and a green about a narrower scope must not read as a green about
        # the tree (rule 129: nothing measured is not a pass).
        held = sorted(p.name for p in (ROOT / "packets").glob("dia-*") if p.is_dir())
        unseen = ""
        if held:
            unseen = "; the tree holds %d cut director%s this run did not read (newest %s)" % (
                len(held), "y" if len(held) == 1 else "ies", held[-1])
        # A renewal that changed no card is still a fact this run saw, and it belongs on the line that would otherwise
        # read as though nothing under packets/ had moved at all. It prints BEFORE the verdict, not after: the prepush
        # reader takes the verdict word from the LAST line, and measured 2026-12-31 14:34 this note came after it, so a
        # gate that had measured correctly was read as "no verdict token". Same defect as a gate printing a count with
        # no verdict word - the verdict's place is a contract.
        note_manifest_only()
        print(gate_line.nothing("CUT_QUEUED", "no cut in this run's diff and none stamped inside the window",
                                cuts=0, judged=0) + unseen
              + ("" if not use_ref else " base=%s" % gatebase.resolve()))
        return 0
    cards = internal = 0
    no_lab = []
    bad = len(NEAR_MISS_REFUSED)
    markerless = []
    historical_dirs = historical_cards = 0
    for d in dirs:
        ok, why = stamp_ok(d)
        if not ok and str(d) in ahead_frozen():
            print(f"CUT_DIR_AHEAD_BASELINED {d}: {why}")
            ok = True
        if not ok:
            print(f"CUT_DIR_AHEAD {d}: {why}")
            bad += 1
        for sub in sorted(p for p in (ROOT / d).glob("*") if p.is_dir()):
            if not carries_marker(sub):
                # Not a card, and not silently either: the count is printed with the pass line so a directory
                # nobody counted cannot be mistaken for a directory nobody had to count.
                markerless.append("%s/%s" % (d, sub.name))
                continue
            cards += 1
            card = sub.name
            lab_name = lab.get(card, "")
            want = QUEUES.get(lab_name, "")
            if not want:
                if lab_name:
                    # 2026-12-25: this line said "no DISPATCH row names a lab" about a card whose row named the
                    # lab `desk` (implement-the-landing-helper-can-land-a-move, DISPATCH line 1053, and
                    # implement-a-ledger-pin-that-does-not-resolve-is-red on line 1052). A bridge-internal card
                    # has no lab queue by design, so it is not unqueued work; the sentence was wrong about the
                    # row, and two such cards made a window run red for a reason that is not this gate's rule.
                    # The class is printed and counted, and a card with NO row at all is still red below, which
                    # is the shape rule 189 exists for.
                    print(f"CUT_QUEUED_NO_LAB_QUEUE {card}: DISPATCH names lab {lab_name!r}, which has no queue "
                          f"file; a bridge-internal card, not unqueued work")
                    internal += 1
                    no_lab.append((card, lab_name))
                else:
                    print(f"CUT_QUEUED_UNLABELLED {card}: no DISPATCH row names this card, so there is no lab "
                          f"and no queue to check")
                    bad += 1
            elif not queued(card, want) and not closed_now(card):
                if not cut_today(pathlib.Path(d)):
                    # A directory stamped before today is not this run's cut: its cards are counted and named as
                    # historical, not refused.
                    historical_cards += 1
                    print(f"CUT_QUEUED_HISTORICAL {card}: no row in {want}, and the cut directory is not today's "
                          f"({d}); counted, not refused")
                    continue
                print(f"CUT_QUEUED_MISSING {card}: no row in {want} (cut in {d})")
                bad += 1
    note_manifest_only()
    if markerless:
        # Named, counted, on every pass line: a directory this run did not count as a card is not a directory it
        # checked, and a count that hides its own exclusions is how "cards=9" read as nine cards when it was one
        # packet's body. The list is capped so one large packet cannot flood the log.
        print("CUT_QUEUED_NO_MARKER %d director%s under packets/ carry no card marker (%s) and are not counted as "
              "cards: %s%s"
              % (len(markerless), "y" if len(markerless) == 1 else "ies", ", ".join(CARD_MARKERS),
                 ", ".join(markerless[:8]), "" if len(markerless) <= 8 else " (+%d more)" % (len(markerless) - 8)))
    if no_lab:
        # A COUNT IS NOT A LIST (main, 2026-12-29): this class was counted and never named, and `NO_LAB_QUEUE` reads
        # like a neutral fact. It is not neutral - a card whose lab has no queue file has nobody working on it, and a
        # reader has to be able to see which cards those are and which labs they name.
        print("NO_LAB_QUEUE n=%d cards=%s labs=%s - these cards have no lab queue, so nobody is working on them"
              % (len(no_lab), ", ".join(c for c, _ in no_lab), ", ".join(sorted({l for _, l in no_lab}))))
    print(f"cut_queued cards={cards} violations={bad} no_lab_queue={internal} no_marker={len(markerless)} "
          f"manifest_only={len(MANIFEST_ONLY)} date-directories ({sum(len(v) for v in MANIFEST_ONLY.values())} packets)")
    # 2026-12-25 (main): the token line was bare and the numbers sat on the line above it, so a green read as a
    # green about nothing in particular. Count and scope go on the pass line, the way PLACED_OK carries its own.
    _mo = "%d date-directories (%d packets)" % (len(MANIFEST_ONLY), sum(len(v) for v in MANIFEST_ONLY.values()))
    print(("CUT_QUEUED_RED cards=%d violations=%d no_lab_queue=%d no_marker=%d manifest_only=%s"
           % (cards, bad, internal, len(markerless), _mo)) if bad
          else ("CUT_QUEUED_OK cards=%d violations=0 no_lab_queue=%d no_marker=%d manifest_only=%s"
                % (cards, internal, len(markerless), _mo)))
    return 1 if bad else 0


if __name__ == "__main__":
    try:
        sys.exit(main(sys.argv[1:]))
    except gatebase.BaseUnresolved as _exc:
        # 2026-12-25 (main): a base that does not resolve is BASE_UNRESOLVED, not a traceback and not a count. The
        # gate used to reach `git diff origin/main...HEAD`, take the empty output as "no cut", and print
        # CUT_QUEUED_NO_CUT with exit 0 over a push it had not looked at.
        sys.exit(gatebase.refuse("check-cut-is-queued.py", _exc))

