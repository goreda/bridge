#!/usr/bin/env python3
"""Rule 187: a card packet carries at least one landing target - repo, path, symbol.

A card without a landing target cannot be answered by anyone: the tree owner is asked "is this in
the tree" with nothing to grep for, and the answer comes back "belirsiz", which is not an answer.
So the intake refuses the packet instead of the reader guessing later.

The scope this checker judges is the push's, not the format's. A row is in scope when the push being gated changed it,
relative to the ref that push is based on; the commit that introduced the format is a starting point only when no base is
named. Scoping from the format commit measures every row written since, across every push, and then reports the
accumulation as violations: measured on 2026-12-23, 47 rows in scope became 1026 and 0 violations became 332, on rewrites
that changed no row's meaning. A gate whose ruler is the format will always end up reporting history as debt.

A target is three things in the packet text: a repo name (gorav, gor, middots, in2tinct, bridge), a file
path with an extension, and a symbol (a backticked identifier). A landing target has three states and only the third is a fault: visible (the row names its own path and symbol),
private-declared (the row names a desk:card reference, so the requirement is met and following the reference is the
desk's verification rather than this checker's), and absent (no target at all, which is the violation). The
private-declared count prints on every run with the references named, because a number that only appears when it is
zero is a number nobody reads.

A card in the private-card format has no public card text,
so its DISPATCH row carries the declaration instead: `Landing target: private assignment <file>`, resolved by existence and
identity in the desk's private directory - the file is there and it names the same card. A bridge target is resolved rather than
matched: the path must be in the bridge tree and the symbol must be in that file, so a bridge card with an
invented target fails the same way a product card with no target does. The product repos are not cloned
here, so for those the triple is matched and the owner answers it. A row whose packet has no such triple is
red unless its card is named in tools/no-landing-target-baseline.txt, the frozen set counted when the
rule went in; that file shrinks each melt round and the gate is fully red at zero.
"""
import argparse
import os
import pathlib
import re
import subprocess
import sys
import gate_line

try:
    import git_depth
except ImportError:  # run from another directory: the module sits beside this file
    import os as _os, sys as _sys
    _sys.path.insert(0, _os.path.dirname(_os.path.abspath(__file__)))
    import git_depth


# A row written under the private-landing format is in scope whether it is dispatched or landed: the rule's value is highest
# after a card lands, because that is when someone wants to find what it became. Rows written before the format are the
# baseline's business, not this set's.
LIVE = {"dispatched", "placed", "sent", "ready", "held", "returned", "returned-unlanded",
        "landed", "accepted", "parked", "returned-accepted", "landed-verified", ""}
REPO = re.compile(r"\b(gorav|middots|in2tinct|gor|bridge)\b")
PRODUCT_REPO = re.compile(r"\b(gorav|middots|in2tinct|gor)\b")
BRIDGE_REPO = re.compile(r"\bbridge\b")
PATH = re.compile(r"(?:Sources/)?[A-Za-z0-9_][A-Za-z0-9_./-]*\.(?:swift|py|ts|tsx|mjs|js|json|md|tsv)")
# A symbol is a name that exists in a tree: it carries a dot or an underscore, or it is a call form. A backticked ordinary
# word from prose (`executed`, `failed`) is not a symbol, and accepting it made the matcher read English as code.
SYM = re.compile(r"`([A-Za-z_][A-Za-z0-9_]*(?:[._][A-Za-z0-9_]+)+|[A-Za-z_][A-Za-z0-9_]*\(\)?)`")
# A single-word span is how a product row names a real member (`feed`), and it is also how prose names a status
# (`executed`, `failed`). The words in tools/landing-symbol-exceptions.txt are the vocabulary these rows are written in, so a
# bare span that is one of them is the row talking, not a symbol; anything else that is long enough to grep is a symbol.
# The list lives in a file of its own, with a reason on every line, so adding a word is a deliberate edit that names the row it
# keeps honest - not a tweak inside a filter, which is how a baseline grows.
BARE_SYM = re.compile(r"`([A-Za-z_][A-Za-z0-9_]*)`")
EXCEPTIONS_FILE = pathlib.Path(os.environ.get("LANDING_SYMBOL_EXCEPTIONS",
                                              str(pathlib.Path(__file__).resolve().parent / "landing-symbol-exceptions.txt")))


def symbol_exceptions():
    """The words, each with the reason it is prose. A word without a reason is refused rather than skipped."""
    words, bare = [], []
    for line in EXCEPTIONS_FILE.read_text(encoding="utf-8").split("\n"):
        if not line.strip() or line.startswith("#"):
            continue
        word, _, why = line.partition("\t")
        word = word.strip()
        if not word:
            continue
        if not why.strip():
            bare.append(word)
        words.append(word)
    if bare:
        raise SystemExit(f"landing_symbol_exceptions_without_a_reason={' '.join(bare)}")
    return frozenset(words)


PROSE_SYM = symbol_exceptions()
NOT_A_SYMBOL = (".swift", ".py", ".ts", ".md", ".json", ".tsv", ".sh")
# A bridge record names its rows and its files, and those carry hyphens: `returned-accepted`, `packets/...`. The
# product symbol form stays as it was; this wider form is used only where a bridge target is resolved.
PRIVATE_DECL = re.compile(r"(?i)landing target:\s*private assignment(?:\s+`?([A-Za-z0-9_./-]+)`?)?")
# Rule 187 has two legal shapes. Shape 1 publishes the target: a repo, a path and a symbol, or the private assignment file
# whose contents carry them. Shape 2 is for a card whose target cannot be published at all: the row names the repo, refers to
# the private record the desk holds, and records why the target is not public. The gate cannot verify a shape-2 landing - that
# is the guarantee a shape-2 card gives up - so it checks the three things it can: a repo, a reference, and a reason.
PRIVATE_LANDING = re.compile(r"(?i)landing target:\s*private\b(?!\s+assignment)")
PRIVATE_REF = re.compile(r"`desk:card/([A-Za-z0-9_.\-]+)`")
PRIVATE_REASON = re.compile(r"(?i)\breason:\s*\S")
# Where the desk keeps a card's private half. The gate does not read the contents for secrets; it checks that the file the
# declaration names exists and that it names the same card. A declaration that cannot be false is not a check.
PRIVATE_DIR = pathlib.Path(os.environ.get("DESK_PRIVATE_DIR", str(pathlib.Path.home() / "desk-private")))
# Where the desk keeps a card's record. A shape-2 row is a target because a record of it exists, so the gate resolves the
# reference instead of reading it: desk:card/<name> is private/card-records/<name>.md. The records live in the private tree, so
# a run that cannot see them says so rather than printing a plausible word - a verdict that depends on which machine ran it is
# not a verdict about the tree.
# 2026-12-25: no default local private path in a public repository. The records directory is named by the run
# (DESK_CARD_RECORDS, or CARD_RECORDS_HOME as the parent to look under); with neither, card_record_dir() is None and the
# three states below say so instead of reading whatever sits at a path written down here.
CARD_RECORD_DIRS = [os.environ.get("DESK_CARD_RECORDS", ""),
                    str(pathlib.Path(os.environ["CARD_RECORDS_HOME"]) / "card-records")
                    if os.environ.get("CARD_RECORDS_HOME") else ""]


def card_record_dir():
    for cand in CARD_RECORD_DIRS:
        if cand and pathlib.Path(cand).is_dir():
            return pathlib.Path(cand)
    return None


SCOPE = {"commit": None, "state": "unknown", "redated_by": None, "redated_share": None}


def card_record_display(d):
    """The directory as a reader may see it: relative to this repo, or its own last name. Never an absolute path - this gate
    prints into a public CI log, and a machine path is a private identifier at every length."""
    top = subprocess.run(["git", "rev-parse", "--show-toplevel"], capture_output=True, text=True).stdout.strip()
    if top and str(d).startswith(top + "/"):
        return str(d)[len(top) + 1:]
    # Not in this repo: the last two components name the place (private/card-records) and nothing above it.
    return "/".join(pathlib.Path(d).parts[-2:])


def card_record_check(card, repo):
    """None when this run cannot see the records; "ok"; or the reason the reference does not resolve.

    A shape-2 row is a target because a record of it exists, so the record is read rather than the filename trusted: it names its
    card on its first line, and it names the repo the artefact is in. A row whose target_tree disagrees with its own record sends
    the reader to a tree where the file is not there, which is the same fault as a gate that passes anything that exists anywhere.
    """
    d = card_record_dir()
    if d is None:
        return None
    for cand in (d / f"{card}.md", d / f"{card}"):
        if cand.is_file():
            lines = cand.read_text(encoding="utf-8", errors="replace").split("\n")
            if not lines or lines[0].strip() != f"card: {card}":
                return "names-another-card"
            rec_repo = ""
            for line in lines[1:]:
                if line.lower().startswith("repo:"):
                    rec_repo = line.split(":", 1)[1].strip()
                    break
            if repo and rec_repo and rec_repo.lower() != repo.lower():
                # The record's own repo came out of the private tree: the kind of fault is printed, its value is not.
                return "repo-mismatch"
            return "ok"
    return "missing"
BRIDGE_SYM = re.compile(r"`([A-Za-z_][A-Za-z0-9_.-]{3,60})`")


_TREE = None
_TEXTS = {}


def packet_text(card):
    """One ls-tree for the run, then one cat-file --batch for the blobs it needs."""
    global _TREE
    if card in _TEXTS:
        return _TEXTS[card]
    if _TREE is None:
        out = subprocess.run(["git", "ls-tree", "-r", "--name-only", "origin/main"], capture_output=True, text=True).stdout
        _TREE = out.split("\n")
    picks = sorted(f for f in _TREE if f.endswith((f"/{card}/TASK.md", f"/{card}/SPEC.md", f"/{card}/pins.tsv", f"/{card}/MANIFEST.tsv")))[-6:]
    if not picks:
        # a packet cut in the working tree is not on origin yet; read it from disk so a pre-cut row is measurable
        local = sorted(pathlib.Path("packets").glob(f"*/{card}/TASK.md")) + sorted(pathlib.Path("packets").glob(f"*/{card}/SPEC.md")) + sorted(pathlib.Path("packets").glob(f"*/{card}/pins.tsv")) + sorted(pathlib.Path("packets").glob(f"*/{card}/MANIFEST.tsv"))
        if local:
            text = ""
            for f in local[-6:]:
                text += f.read_text(encoding="utf-8", errors="replace")
            _TEXTS[card] = text
            return text
    text = ""
    if picks:
        want = "".join(f"origin/main:{f}\n" for f in picks)
        r = subprocess.run(["git", "cat-file", "--batch"], input=want, capture_output=True, text=True)
        text = r.stdout
    _TEXTS[card] = text
    return text


_BRIDGE_TREE = None


KIND = re.compile(r"^\s*Kind:\s*([A-Za-z][A-Za-z-]*)", re.M)


def card_kind(card):
    """The kind the packet declares for itself. A report card asks for a reading, and a reading has no landing target.

    This is the fourth state, and unlike the other three it is checkable from the tree: the packet says what it is. A card that
    declares no kind gets no exemption - an unstated kind is not a report, it is a card nobody classified.
    """
    m = KIND.search(packet_text(card) or "")
    return m.group(1).lower() if m else None


def bridge_tree():
    global _BRIDGE_TREE
    if _BRIDGE_TREE is None:
        out = subprocess.run(["git", "ls-tree", "-r", "--name-only", "origin/main"],
                             capture_output=True, text=True).stdout
        _BRIDGE_TREE = set(out.split("\n"))
    return _BRIDGE_TREE


def bridge_resolves(paths, syms):
    """A bridge target the bridge cannot answer is not a target: the path is in the tree and the symbol is in the file."""
    tree = bridge_tree()
    for path in paths:
        if path not in tree:
            continue
        text = subprocess.run(["git", "show", "origin/main:" + path], capture_output=True, text=True).stdout
        for sym in syms:
            if sym in text:
                return True
    return False


def private_assignment_resolves(card, name):
    """The declared private assignment exists in the desk's private directory and names this card."""
    if not card or not name:
        return False
    for cand in (PRIVATE_DIR / name, PRIVATE_DIR / (name + ".md")):
        if cand.is_file():
            try:
                return card in cand.read_text(encoding="utf-8", errors="replace")
            except OSError:
                return False
    return False


FORMAT_COMMIT_ENV = "LANDING_FORMAT_COMMIT"


DECLARATION_TSV = pathlib.Path(os.environ.get(
    "LANDING_SCOPE_DECLARATIONS", str(pathlib.Path(__file__).resolve().parent / "landing-scope-declarations.tsv")))
DECLARATION_CHECKER = pathlib.Path(os.environ.get(
    "LANDING_SCOPE_CHECKER", str(pathlib.Path(__file__).resolve().parent / "check-landing-scope-declaration.py")))
DEFAULT_BASE = os.environ.get("LANDING_SCOPE_BASE", "origin/main")


def lines_changed_since(base, path):
    """The lines of `path` this push changed, relative to the ref it is based on.

    Scope belongs to the push. A gate that scopes from the commit that introduced a format measures every row written since,
    across every push, and then reports the accumulation as violations; measured on 2026-12-23, 47 rows in scope became 1026
    and 0 violations became 332, on rewrites that changed no row's meaning. The diff against the base is small by nature, so
    it is the ruler.
    """
    if subprocess.run(["git", "rev-parse", "--verify", "-q", base + "^{commit}"], capture_output=True).returncode != 0:
        return None, "%s does not resolve to a commit in this clone" % base
    out = subprocess.run(["git", "diff", "--unified=0", base, "HEAD", "--", str(path)],
                         capture_output=True, text=True)
    if out.returncode != 0:
        return None, "git diff against %s failed: %s" % (base, out.stderr.strip()[:120])
    changed = set()
    for line in out.stdout.split("\n"):
        m = re.match(r"^@@ -\d+(?:,\d+)? \+(\d+)(?:,(\d+))? @@", line)
        if not m:
            continue
        start = int(m.group(1))
        count = int(m.group(2)) if m.group(2) is not None else 1
        for n in range(start, start + count):
            changed.add(n)
    return changed, ""


def declared_lines(base, path):
    """What the declaration says, and whether its refusal is a fault in the push or only a stale file.

    The verifier owns the verification; this reads its verdict and does not repeat it. Two kinds of refusal are not the same
    thing: a changed line the declaration does not cover means the declaration was narrowed to skip work, and that is a red;
    a declared line that no longer differs means the declaration outlived the push it described, which is a file to prune, not
    a push to block. Treating the second like the first makes every landing leave the gate red, and a gate that is red after
    every landing is a gate people learn to route around.
    """
    if not DECLARATION_TSV.exists():
        return None, "", ""
    if not DECLARATION_CHECKER.exists():
        return None, ("the declaration file exists and its verifier %s does not, so nothing here can say the declaration "
                      "is honest" % DECLARATION_CHECKER.name), ""
    run = subprocess.run([sys.executable, str(DECLARATION_CHECKER), "--base", base],
                         capture_output=True, text=True)
    lines = [l for l in run.stdout.split("\n") if l.startswith("SCOPE_")]
    if run.returncode != 0:
        blocking = [l for l in lines if l.startswith(("SCOPE_UNDECLARED_CHANGE", "SCOPE_LINE_GONE", "SCOPE_UNREADABLE"))]
        stale = [l for l in lines if l.startswith(("SCOPE_DECLARATION_UNCHANGED", "SCOPE_DECLARATION_STALE"))]
        if blocking:
            return None, ("the verifier refused the declaration (%s): a changed line outside the declaration is how a "
                          "declaration is narrowed to skip work" % " ".join(blocking[:4])), ""
        if stale:
            return None, "", ("the declaration outlived its push: %d declared line(s) no longer differ from %s, so they are "
                              "not in this push's scope; the file is for the desk to prune" % (len(stale), base))
        return None, ("the verifier refused the declaration with no finding this gate can read (exit %d): %s"
                      % (run.returncode, " ".join(lines[:3]) or "no SCOPE_ line")), ""
    want = str(path)
    found = set()
    for line in DECLARATION_TSV.read_text(encoding="utf-8").split("\n"):
        if not line.strip() or line.lstrip().startswith("#"):
            continue
        cells = line.split("\t")
        if len(cells) < 3 or cells[0].strip() == "card":
            continue
        if cells[1].strip() != want:
            continue
        if cells[2].strip().isdigit():
            found.add(int(cells[2].strip()))
    return found, "", ""


def scoped_lines(dispatch_path, base=None):
    """Line numbers whose last touch is at or after the commit that introduced the private-landing format.

    A row written under a rule is held to it; a row written before it is measured and named rather than failed. The alternative -
    growing a frozen baseline that says it never grows - would be a baseline wearing the rule's clothes.
    """
    stated = os.environ.get("LANDING_IN_SCOPE_LINES")
    if stated is not None:
        # A hand-set scope, used by tests and by a manual measurement. It is not verified here and the run says so, because an
        # unchecked scope is the escape hatch this whole file exists to close.
        SCOPE["state"] = "stated-unverified"
        SCOPE["commit"] = "(none: the scope was stated on the command line)"
        return {int(n) for n in stated.replace(",", " ").split() if n.strip().isdigit()}
    base = DEFAULT_BASE if base is None else base
    declared, why, stale = declared_lines(base, dispatch_path)
    if why:
        SCOPE["state"] = "declaration-refused"
        SCOPE["declaration_problem"] = why
        SCOPE["commit"] = base
        return set()
    SCOPE["declaration_stale"] = stale
    if declared is not None:
        SCOPE["state"] = "declared"
        SCOPE["commit"] = base
        return declared
    if base:
        changed, why = lines_changed_since(base, dispatch_path)
        if changed is None:
            SCOPE["state"] = "base-unreadable"
            SCOPE["base_problem"] = why
            SCOPE["commit"] = base
            return set()
        SCOPE["state"] = "base-diff"
        SCOPE["commit"] = base
        return changed
    SCOPE["state"] = "stated"
    fmt = os.environ.get(FORMAT_COMMIT_ENV)
    if not fmt:
        out = subprocess.run(["git", "log", "--format=%H", "-1", "--grep=rule 187 gets a private-landing shape"],
                             capture_output=True, text=True).stdout.strip().split("\n")[0]
        fmt = out
    SCOPE["commit"] = fmt
    if not fmt:
        # No commit in this clone introduced the format. That is not "no rows are in scope", it is "this clone cannot say".
        SCOPE["state"] = "no-history"
        return set()
    if subprocess.run(["git", "cat-file", "-e", fmt + "^{commit}"], capture_output=True).returncode != 0:
        SCOPE["state"] = "commit-not-in-clone"
        return set()
    try:
        blame = subprocess.run(["git", "blame", "--line-porcelain", str(dispatch_path)],
                               capture_output=True, text=True, check=True).stdout
    except (subprocess.CalledProcessError, OSError):
        SCOPE["state"] = "no-blame"
        return set()
    found = set()
    line_no = 0
    cache = {}
    owners = {}
    total = 0
    for row in blame.split("\n"):
        m = re.match(r"^([0-9a-f]{40}) \d+ (\d+)", row)
        if not m:
            continue
        commit, line_no = m.group(1), int(m.group(2))
        owners[commit] = owners.get(commit, 0) + 1
        total += 1
        if commit not in cache:
            cache[commit] = subprocess.run(["git", "merge-base", "--is-ancestor", fmt, commit],
                                           capture_output=True).returncode == 0
        if cache[commit]:
            found.add(line_no)
    # A whole-file rewrite re-dates every row into scope without a single row being written under the format. Measured
    # 2026-12-23: a commit that added a column to every row took rows_in_scope from 47 to 1026 and the violations from 0 to
    # 332, none of them new. Blame cannot see through that (--ignore-rev only reattributes lines the commit left unchanged,
    # and a column added to every row leaves none), so the gate says the scope cannot be computed instead of failing rows
    # that were never in scope. It stays red: an unmeasurable scope is not a pass.
    if owners:
        top, share = max(((c, n / max(total, 1)) for c, n in owners.items()), key=lambda x: x[1])
        if top != fmt and share > 0.5 and len(found) > 0.9 * max(total, 1):
            SCOPE["state"] = "re-dated"
            SCOPE["redated_by"] = top
            SCOPE["redated_share"] = share
            return set()
    # The share is kept whatever the state, because it is what tells a reader whether a scope number is a measurement or the
    # ledger's age. A rewrite that touches every line is invisible in the count and obvious in this one.
    if owners:
        top, share = max(((c, n / max(total, 1)) for c, n in owners.items()), key=lambda x: x[1])
        SCOPE["top_owner"], SCOPE["top_share"] = top, share
    SCOPE["state"] = "ok"
    return found


def has_target(text, card=None, repo=None):
    # A card whose private half carries the target declares the file it lives in, and the gate checks that the file exists
    # and names the same card. Any card can write the sentence; only a card with a real private half passes it.
    if PRIVATE_LANDING.search(text):
        # Shape 2. It counts only with a repo, a reference the desk holds, and a reason on the row: no path, no symbol, no
        # hash of either. An empty repo makes it a sentence rather than a declaration, so it does not count.
        ref = PRIVATE_REF.search(text)
        # The reference has one legal form, desk:card/<card-name>, and it must name the card whose row this is: a reference
        # that points at some other record, or at a bare filename that may correspond to nothing, is not a reference.
        return bool((repo or "").strip() and ref and (card is None or ref.group(1) == card)
                    and PRIVATE_REASON.search(text))
    decl = PRIVATE_DECL.search(text)
    if decl:
        named = decl.group(1)
        if named:
            return private_assignment_resolves(card, named)
        # The row names no file, which rule 187 allows when the name would not be derivable from public material. The gate
        # still has something to check: the standard names a card produces must exist and must name this card.
        return any(private_assignment_resolves(card, cand)
                   for cand in ("PRIVATE-CARD-%s.md" % card, "PRIVATE-ASSIGNMENT-%s.md" % card))
    paths = [p for p in PATH.findall(text) if not p.startswith(("packets/", "files/"))]
    syms = [s for s in SYM.findall(text) if not s.endswith(NOT_A_SYMBOL)]
    if not paths or not REPO.search(text):
        return False
    if PRODUCT_REPO.search(text):
        if syms:
            return True
        return any(len(w) >= 4 and w.lower() not in PROSE_SYM for w in BARE_SYM.findall(text))
    bridge_syms = [s for s in BRIDGE_SYM.findall(text) if not s.endswith(NOT_A_SYMBOL)]
    return bridge_resolves(paths, bridge_syms)


def has_target_without_the_exception_list(text, card=None, repo=None):
    """The same question with the exception list switched off: used only to count what the list swallows."""
    if PRIVATE_LANDING.search(text) or PRIVATE_DECL.search(text):
        return has_target(text, card, repo)
    paths = [p for p in PATH.findall(text) if not p.startswith(("packets/", "files/"))]
    if not paths or not REPO.search(text) or not PRODUCT_REPO.search(text):
        return False
    syms = [x for x in SYM.findall(text) if not x.endswith(NOT_A_SYMBOL)]
    return bool(syms) or any(len(w) >= 4 for w in BARE_SYM.findall(text))


def main():
    _refused = git_depth.refuse_if_shallow("check-landing-target")
    if _refused:
        return _refused
    ap = argparse.ArgumentParser()
    ap.add_argument("--base", default=DEFAULT_BASE,
                    help="the ref this push is based on; scope is the rows this push changed against it")
    ap.add_argument("--dispatch", default="docs/DISPATCH.tsv")
    ap.add_argument("--baseline", default="tools/no-landing-target-baseline.txt")
    a = ap.parse_args()
    text = pathlib.Path(a.dispatch).read_text(encoding="utf-8")
    lines = [l for l in text.split("\n") if l.strip()]
    head = lines[0].split("\t")
    idx = {k: n for n, k in enumerate(head)}
    frozen = set()
    bp = pathlib.Path(a.baseline)
    if bp.exists():
        frozen = {l.split("\t")[0].strip() for l in bp.read_text(encoding="utf-8").split("\n") if l.strip() and not l.startswith("#")}
    with_t = no_t = 0
    no_target_in_scope = 0
    live_in_scope = 0
    bad = []
    named_without = []
    dropped_by_exceptions = []
    shape2_unchecked = []
    not_applicable = []
    shape2_missing = []
    # A private-declared row is the third state: the requirement is met and the verification cannot happen here. It is
    # counted and named on every run so the number never goes invisible; only an absent target is a violation.
    shape2_declared = []
    in_scope = scoped_lines(a.dispatch, getattr(a, "base", None))
    # A scope nobody can resolve is not an empty scope. Printing the commit and the row count is what makes that visible; a green
    # with a zero in it is an empty result standing in for a pass, which is the fault this whole night has been about.
    print(f"landing_target_scope_commit={(SCOPE['commit'] or 'UNRESOLVED')[:12]} state={SCOPE['state']} "
          f"rows_in_scope={len(in_scope)}")
    # The rule prints beside the count, because a count without its rule is not comparable with tomorrow's: the number can
    # move because the debt grew or because the definition moved, and only the rule tells them apart.
    rule = ("a row is in scope when this push changed it, relative to the ref the push is based on (%s); the commit that "
            "introduced the format is the ruler only when no base is named" % (getattr(a, "base", "") or "(no base named)"))
    if SCOPE["state"] == "declared":
        rule = ("a row is in scope when it is declared in tools/landing-scope-declarations.tsv for this file and the "
                "declaration verifier accepts it against the base (%s)" % (getattr(a, "base", "") or "(no base named)"))
    elif SCOPE["state"] == "stated-unverified":
        rule = "a row is in scope when its line number is in LANDING_IN_SCOPE_LINES, which is unchecked and says so"
    elif SCOPE["state"] in ("stated", "ok", "re-dated"):
        rule = ("a row is in scope when the last commit that touched it (git blame) is at or after the commit that introduced "
                "the private-landing format; this is the fallback used only when no base is named")
    print("landing_target_scope_rule=" + rule)
    if not in_scope:
        # Zero is not a pass and it is not a failure: it is this push not touching this file. Said out loud, because a green
        # with a zero in it is otherwise read as "everything was checked".
        print("landing_target_scope_empty=this push changed no row of %s against %s, so this run judged no row; the verdict is "
              "about nothing, not about everything" % (a.dispatch, getattr(a, "base", "") or "(no base named)"))
    if SCOPE.get("declaration_stale"):
        print("LANDING_TARGET_SCOPE_DECLARATION_STALE_IGNORED " + SCOPE["declaration_stale"])
    # The ruler, printed beside the rule it measures with. The base is the push, not the format: a gate that scopes from the
    # commit that introduced a format accumulates every row written since and then reports the accumulation as violations,
    # which is what happened twice on 2026-12-23 from two directions. A reader who sees a scope number should see which
    # question it answers.
    print("landing_target_scope_ruler=the push's base, not the format commit: a row is in scope when the push being gated "
          "changed it relative to the ref that push is based on; the format commit is a starting point only when no base is "
          "named, and a scope taken from it is a measurement of history rather than of this push")
    # The number below is only as good as the scope it is counted in. When one commit that is not the format commit owns most
    # of the ledger's lines, the scope is the ledger's age rather than the rule's reach, and a reader who takes the violation
    # count as debt is reading a rewrite as a finding. Measured 2026-12-23: 47 rows in scope became 1026, and 0 violations
    # became 332, on a commit that added a column to every row - and stayed so after the restore that followed.
    if (SCOPE.get("top_share") or 0) > 0.5 and SCOPE.get("top_owner") != SCOPE["commit"]:
        print("LANDING_TARGET_SCOPE_SUSPECT %s owns %.0f%% of the ledger's lines and is not the commit that introduced the "
              "format: rows this run fails may have been re-dated into scope by a rewrite rather than written under the rule, "
              "so read the violation count beside this line and not on its own"
              % (SCOPE["top_owner"][:12], 100 * SCOPE["top_share"]))
    if SCOPE["state"] == "base-unreadable":
        print("LANDING_TARGET_SCOPE_BASE_UNREADABLE %s: the scope is the rows this push changed against its base, and without "
              "that ref this run cannot say which rows those are. No row is failed here, and the verdict stays red."
              % SCOPE.get("base_problem", ""))
        print("LANDING_TARGET_RED")
        return 1
    if SCOPE["state"] == "declaration-refused":
        print("LANDING_TARGET_SCOPE_DECLARATION_REFUSED %s. The declaration is the scope and the verifier refused it, so this "
              "run judges nothing and passes nothing." % SCOPE.get("declaration_problem", ""))
        print("LANDING_TARGET_RED")
        return 1
    if SCOPE["state"] in ("no-history", "commit-not-in-clone", "no-blame"):
        print("LANDING_TARGET_NO_HISTORY this clone cannot say which rows were written under the format, so this run does not pass")
        return 1
    if SCOPE["state"] == "re-dated":
        # Name the rewrite and the share, and say plainly that no row was failed: the number a reader would otherwise carry
        # away is "332 rows without a target", which this run did not measure.
        # The run continues so the counters still print: a red that carries no numbers is a red nobody can act on. The verdict
        # is red at the end, and the line above says no row was failed, so violations=0 here cannot be read as a pass.
        print("LANDING_TARGET_SCOPE_REDATED %s owns %.0f%% of the ledger's lines and is not the commit that introduced the "
              "format, so blame cannot tell which rows were written under it: no row is failed in this run, and the scope "
              "is unresolved rather than empty" % (SCOPE["redated_by"][:12], 100 * SCOPE["redated_share"]))
    for line_no, line in enumerate(lines[1:], start=2):
        row = line.split("\t")
        card = row[idx["card"]].strip()
        first = (row[idx["status"]].strip().split() or [""])[0].strip(";,")
        if first not in LIVE:
            continue
        row_text = row[idx["status"]] if idx.get("status") is not None and len(row) > idx["status"] else ""
        if line_no in in_scope:
            live_in_scope += 1
        repo = row[idx["target_tree"]].strip() if "target_tree" in idx and len(row) > idx["target_tree"] else ""
        # The row is the only source of a target. A packet directory carries prose that happens to contain paths,
        # symbol-shaped words and a repo name, and reading it here counted rows in as having a target they never had.
        if has_target(row_text, card, repo):
            with_t += 1
            # A shape-2 target is a record, not a sentence: resolve the reference the row names.
            ref = PRIVATE_REF.search(row_text)
            if PRIVATE_LANDING.search(row_text) and ref:
                shape2_declared.append((card, 'desk:card/' + ref.group(1)))
                verdict = card_record_check(ref.group(1), repo)
                if verdict is None:
                    shape2_unchecked.append(card)
                elif verdict != "ok":
                    shape2_missing.append((card, verdict))
                    if line_no in in_scope:
                        bad.append(card)
            continue
        # Did the exception list swallow this row? A word doing honest work and a word swallowing a real target look identical
        # from outside; the only way to tell them apart is to see how much falls through, on every run.
        if has_target_without_the_exception_list(row_text, card, repo):
            dropped_by_exceptions.append(card)
        no_t += 1
        if line_no in in_scope:
            no_target_in_scope += 1
        # A report card lands nothing, so the requirement does not apply to it. Read the kind the packet declares rather than
        # inferring it from the card's name or the row's prose, and exempt only a card that says "report".
        kind = card_kind(card)
        if kind == "report":
            not_applicable.append(card)
            continue
        if card in frozen:
            continue
        named_without.append(card)
        # Only a row written under this format is held to it. An old row that never had a target is counted and named below,
        # not failed: the count is the measure of the debt, and a row written from the format onward cannot be counted there
        # instead of fixed.
        if line_no in in_scope:
            bad.append(card)
    for card in bad:
        print(f"NO_LANDING_TARGET {card}")
    for card, why in shape2_missing:
        print(f"DESK_CARD_RECORD_UNRESOLVED {card} ({why})")
    # The verdict and the debt print on one line: a reader who sees violations=0 alone learns something false when the
    # scope is three rows, and a green that gets quieter by getting narrower is the class this file exists to expose.
    print(f"landing_target live_rows={with_t + no_t} with_target={with_t} without_target={no_t} "
          f"baselined={no_t - len(named_without)} closed={len(in_scope) - live_in_scope} "
          f"in_scope={live_in_scope} violations={len(bad)}")
    # in_scope counts every line the format touched; only the live ones are rows this run evaluated. Printed apart so the
    # line adds up: in_scope = with_target + in-scope-without-a-target, and a closed line is named as skipped rather than
    # silently inflating the scope.
    print("landing_target_not_evaluated=two doors, and both are printed: baselined=%d rows in the frozen list, closed=%d rows "
          "whose status stops them being a live row; %d of the %d lines touched under the format are the closed ones"
          % (no_t - len(named_without), len(in_scope) - live_in_scope, len(in_scope) - live_in_scope, len(in_scope)))
    # What the verdict does not cover, in the same breath: without this, violations=3 reads as "the debt is three" when
    # it is 807 rows without a target of which this checker is licensed to look at eight.
    print("landing_target_not_covered=%d of the %d rows without a target are outside the scope the rule licenses this "
          "checker to fail; they are named, not passed" % (no_t - no_target_in_scope, no_t))
    # And what a baseline is, because 443 is otherwise a place rows go to stop being looked at.
    print("landing_target_baseline_rule=baselined rows are the frozen list in tools/no-landing-target-baseline.txt, "
          "counted when the rule went in; the list may only shrink and the gate is fully red at zero, but nothing expires "
          "a row automatically - a row leaves it when someone routes it, so a row that stays there stays unread")
    # Printed on every run, whether or not it changed, and not a baseline: the number of live rows with no landing target
    # is a debt with a size. A number that only appears when someone opens a file is the failure this line exists to avoid.
    print(f"landing_target_named_without_a_target={len(named_without)} (live rows with no landing target; rows written "
          f"before the private-landing format are measured here and not failed)")
    # The exception list prints beside the count for the same reason the count does: a filter that changes without a reader is
    # how a gate stops measuring. A word added here shows up in every run's output and in the diff of a file whose header says
    # what an addition means.
    print(f"landing_target_symbol_exceptions={len(PROSE_SYM)} {' '.join(sorted(PROSE_SYM))}")
    print(f"landing_target_dropped_by_symbol_exceptions={len(dropped_by_exceptions)}"
          + (f" {' '.join(dropped_by_exceptions)}" if dropped_by_exceptions else "")
          + " (live rows with a path, a repo and only a word the exception list calls prose; these are the rows the list swallows)")
    # A shape-2 row whose record this run cannot see is printed, not passed: a field that cannot be right on some path says it
    # could not be determined rather than a plausible word.
    where = card_record_dir()
    # A state, not a path: the directory can be inside the private tree, and a diagnostic is not the place for it.
    # Three states, and only the third is a fault: visible (the row names its own target), private-declared (the row names a
    # reference, the requirement is met, and following it is not this checker's to do), absent (no target at all).
    print("landing_target_private_declared=%d%s" % (len(shape2_declared),
          (" refs=" + " ".join(ref for _, ref in shape2_declared)) if shape2_declared else ""))
    print(f"landing_target_not_applicable={len(not_applicable)} kind=report"
          + (f" {' '.join(not_applicable)}" if not_applicable else "")
          + " (the packet declares itself a report: a reading lands nothing, so it has no target to have)")
    print(f"landing_target_desk_card_records={'visible' if where else 'NOT_VISIBLE'}"
          + f" unchecked={len(shape2_unchecked)}" + (f" {' '.join(shape2_unchecked)}" if shape2_unchecked else ""))
    if bad:
        print("LANDING_TARGET_RED")
        return 1
    if SCOPE["state"] == "re-dated":
        print("LANDING_TARGET_RED")
        return 1
    # 2026-12-25 (main): bare pass token; the live rows this run evaluated go on the verdict line.
    print(gate_line.ok("LANDING_TARGET", live_in_scope, violations=0) if live_in_scope else gate_line.nothing("LANDING_TARGET", "no landing row in scope"))
    return 0


if __name__ == "__main__":
    sys.exit(main())
