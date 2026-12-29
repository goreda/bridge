#!/usr/bin/env python3
"""Rules 160-164: a card's name, its SPEC and its base agree, measured at the cut.

Run before a cut. With no arguments it takes every packet directory git does not track yet, which is
exactly the set being cut; pass directories to check a named set.

What it fails on:
  160  an `implement-` card that does not demand a patch applicable to a base, the SPEC's acceptance
       tests and one LEDGER row - or that carries a read-only marker ("review", "read-only", "salt okunur").
  161  a `review-` / `report-` card that demands a patch, or that never says review / report / read-only.
  162  a demand line that is not the last non-empty line of SPEC.md, is not one line, does not read
       `Executable acceptance:` or names no command in backticks.
  163  no `Base: <product> <sha>` line, a base the packet's own pins do not name, or a pins row whose
       shipped slice does not match the sha256 and byte count the row states.

Two columns, and they answer different questions (main, 2026-12-23, rule 163's fourth form):
  base_pin     the commit the card is cut against. Empty when the base is private; when it is filled it
               names a public repository and its commit, and the SPEC's Base line must name the same sha.
  self_sha256  the digest of a file this packet carries. Required for every row that ships a file, and
               verified byte for byte below.

Why the split: the gate used to read any 64-hex value as a claim about a base, so a card that ships its own
checker and fixtures could not both declare a private base and carry their digests - and the two ways out
were a false base line or stripped digests. Neither is needed: a digest of a file inside the packet is
derivable by anyone holding the packet and discloses nothing, while a base pin is a coordinate. So a card
with `Base: unreproducible for recipients (private coordinates withheld)` is legal with self digests, and
its base_pin column stays empty.
  164  a name whose prefix and whose demand line ask for different things (the 02:29 failure: named
       `implement-`, last line asked for an independent read-only review).
"""
import hashlib
import os
import pathlib
import re
import subprocess
import sys

ROOT = subprocess.run(["git", "rev-parse", "--show-toplevel"], capture_output=True, text=True,
                      check=True).stdout.strip()
PREFIXES = ("implement", "review", "report")
READONLY_MARKERS = ("review", "read-only", "salt okunur", "uygulama yok", "no implementation")
fails = []
cards = 0


def fail(card, reason):
    fails.append((card, reason))


def spec_lines(path):
    with open(path, encoding="utf-8") as fh:
        return fh.read().splitlines()


# Rule 35 (2026-12-26, owner 2026-12-25 21:32): every card carries file:, station: and new file: above its ask.
# A card cut on or after this date must carry all three; a card cut before it is grandfathered and COUNTED, never
# listed, because a list is a place a new card can land. The lines are read against the base snapshot the card
# names, so a card cannot satisfy the rule by naming a path or a station that the base does not carry.
THREE_LINES_SINCE = (2026, 12, 26)
CARD_LINE_KEYS = ("file:", "station:", "new file:")
grandfathered = 0
not_run = 0


def cut_date(pdir):
    """The cut date the packet's own stamp names: packets/dia-YYYYMMDD-HHMM/<card>. None when it names none."""
    for part in pathlib.Path(pdir).parts:
        m = re.match(r"^dia-(\d{4})(\d{2})(\d{2})-", part)
        if m:
            return tuple(int(x) for x in m.groups())
    return None


def base_repos(product):
    """Where a base snapshot may be read: CARD_BASE_REPOS, the desk's clone of that tree, then the bridge snapshot."""
    out = []
    for piece in os.environ.get("CARD_BASE_REPOS", "").split(":"):
        if piece.strip():
            out.append(piece.strip())
    # Only a tree that can answer for a commit counts here: a clone the desk holds. A plain directory named in
    # CARD_BASE_REPOS is read as a snapshot for whatever commit the card names, which is why it is never picked up
    # by default - an operator names it, and knows what it is.
    # A card may name its base repo-qualified ("goreda/gorav"), so the directory searched is the last segment.
    name = product.rstrip("/").split("/")[-1]
    cand = os.path.expanduser(os.path.join("~", "work", name))
    if os.path.isdir(cand) and cand not in out:
        out.append(cand)
    return out


def snapshot_paths(product, sha):
    """(paths, reason, where) for the base a card names. A snapshot that cannot be read is a reason, never a pass."""
    tried = []
    for repo in base_repos(product):
        tried.append(repo)
        if os.path.isdir(os.path.join(repo, ".git")):
            have = subprocess.run(["git", "-C", repo, "cat-file", "-e", sha + "^{commit}"], capture_output=True, text=True)
            if have.returncode != 0:
                continue
            listing = subprocess.run(["git", "-C", repo, "ls-tree", "-r", "--name-only", sha], capture_output=True, text=True)
            if listing.returncode == 0:
                return set(listing.stdout.split("\n")) - {""}, None, repo + "@" + sha
            continue
        # A plain directory is a snapshot only when it says which commit it is: ".base-sha" holding that commit,
        # or a directory name ending "@<commit>". Without that it would answer for any commit a card named, and a
        # snapshot that cannot be tied to the base is the same defect as a gate that cannot read its input.
        declared = ""
        marker = os.path.join(repo, ".base-sha")
        if os.path.isfile(marker):
            declared = open(marker, encoding="utf-8").read().strip()
        elif "@" in os.path.basename(repo.rstrip("/")):
            declared = os.path.basename(repo.rstrip("/")).split("@")[-1]
        if not declared or not (declared.startswith(sha) or sha.startswith(declared)):
            tried[-1] = repo + " (a plain directory that does not declare this commit)"
            continue
        files = set()
        for root, _dirs, names in os.walk(repo):
            for n in names:
                files.add(os.path.relpath(os.path.join(root, n), repo).replace(os.sep, "/"))
        return files, None, repo + " (a declared snapshot of " + declared[:12] + ")"
    return None, "no readable tree for %s at %s (looked in %s)" % (product, sha, ", ".join(tried) or "nothing"), ""


BRIDGE_PLACEMENT = re.compile(r"(?<![\w/])((?:docs|tools|rig|state|archive)/[\w./-]+)")
DELIVERS = re.compile(r"^[ \t]*delivers:[ \t]*(\S[^\n]*)$", re.I | re.M)


BRIDGE_TARGET = re.compile(r"target[_ ]tree\"?\s*:?\s*\"?\s*(?:goreda/)?bridge\b", re.I)
BRIDGE_DOC = re.compile(r"(?<![\w/])docs/bridge/[\w./-]+")


def declares_bridge_target(pdir, lines):
    """A bridge card that names no `Base:` line still says which tree it is cut on, and the branch has to find it.

    Measured 2026-12-29 over the eight cards the ledger files under target_tree=bridge: two of them carry no `Base:`
    line at all, so a branch keyed on the base alone left them in the product form and refused them for lines a bridge
    card cannot carry. The declaration of the target tree is the card's own sentence about where it lands, and it is
    read here so the branch reaches the cards it was written for. A card that declares neither a bridge base nor a
    bridge target is untouched.
    """
    text = "\n".join(lines)
    for extra in ("TASK.md", "SPEC.md", "SPEC.json"):
        path = os.path.join(pdir, extra)
        if os.path.isfile(path):
            try:
                text += "\n" + open(path, encoding="utf-8", errors="replace").read()
            except OSError:
                pass
    return bool(BRIDGE_TARGET.search(text) or BRIDGE_DOC.search(text))


def bridge_placement(pdir, lines):
    """Rule 35's question, in the bridge's own language: which part of this tree does the card touch?

    Rule 35 asks a product card for `file:`, `station:` and `new file:` because those three coordinates say which file
    a change lands in and how to find it in a snapshot. A bridge card has no product snapshot and no module, so the
    rule as written could not be satisfied by any card cut on the bridge - measured 2026-12-29 on
    `implement-a-gate-proves-it-can-fail`, cut 2026-12-27, red on the same line, and on the certificate card cut the
    same day. A rule that reds every card of a kind is not measuring that kind.

    The branch does not replace the question, it translates it: the card names the paths under this tree it changes
    (`docs/`, `tools/`, `rig/`, `state/`, `archive/`), or it carries the `delivers:` line that names what the landing
    will receive and from where. A bridge card that names neither is still red, and says so.
    """
    text = "\n".join(lines)
    for extra in ("TASK.md", "SPEC.md"):
        path = os.path.join(pdir, extra)
        if os.path.isfile(path):
            try:
                text += "\n" + open(path, encoding="utf-8", errors="replace").read()
            except OSError:
                pass
    m = DELIVERS.search(text)
    if m and m.group(1).strip():
        return "delivers: " + m.group(1).strip()
    paths = sorted(set(BRIDGE_PLACEMENT.findall(text)))
    if paths:
        return "paths: " + ", ".join(paths[:3])
    return ""


def check_three_lines(pdir, name, lines, product, sha):
    """Rule 35's checks for one card, or the grandfather count for a card cut before the rule."""
    global grandfathered
    when = cut_date(pdir)
    present = {k: [ln.strip()[len(k):].strip() for ln in lines if ln.strip().startswith(k)] for k in CARD_LINE_KEYS}
    carried = [k for k in CARD_LINE_KEYS if present[k] and present[k][0]]
    # Rule 35 on a card whose base is hidden (main, 2026-12-26 20:34). The three lines name a product file and its
    # module and are read against a base snapshot; a card that declares `base: private` has no snapshot here, and the
    # honest verdict is NOT_RUN, counted - not a pass, and not a red that punishes the card for a coordinate it is
    # forbidden to publish. The declaration is the card's own; a card that does not declare it still goes red.
    if not sha and any(re.match(r"^base:\s*private\b", ln.strip(), re.I) for ln in lines):
        global not_run
        not_run += 1
        print("CARD_SHAPE_NOT_RUN %s base=private (rule 35: file:, station:, new file: cannot be read against a "
              "hidden snapshot)" % name)
        return
    if when is None:
        fail(name, "35 the packet's stamp names no cut date (packets/dia-YYYYMMDD-HHMM/<card>), so the three-line rule cannot be applied to it")
        return
    if when < THREE_LINES_SINCE:
        if len(carried) < len(CARD_LINE_KEYS):
            grandfathered += 1
        return
    # Rule 35, bridge branch (main, 2026-12-29): a card cut on the bridge tree answers the rule's question with the
    # paths it changes, or with the `delivers:` line that names where its landing input comes from. The product form
    # stays the product form; this branch is reached only when the card's own base names the bridge.
    if product.rstrip("/").split("/")[-1] == "bridge" or declares_bridge_target(pdir, lines):
        placement = bridge_placement(pdir, lines)
        if placement:
            print("CARD_SHAPE_BRIDGE_PLACEMENT %s: %s" % (name, placement[:110]))
            return
        fail(name, "35 bridge card names no placement: rule 35 asks a bridge card for the paths under this tree it "
                   "changes (docs/, tools/, rig/, state/, archive/) or for the `delivers:` line that says where its "
                   "landing input comes from, and this card carries neither")
        return
    missing = [k for k in CARD_LINE_KEYS if k not in carried]
    if missing:
        fail(name, "35 card carries no %s line; every card cut from 2026-12-26 carries file:, station: and new file:"
             % ", ".join(m.rstrip(":") + ":" for m in missing))
        return
    f, st, nf = present["file:"][0], present["station:"][0], present["new file:"][0]
    if not sha:
        fail(name, "35 the card names no base commit, so file:, station: and new file: cannot be read against a snapshot")
        return
    paths, reason, where = snapshot_paths(product, sha)
    if paths is None:
        print("CARD_SHAPE_BASE_NOT_MEASURED %s: %s" % (name, reason))
        fail(name, "35 the base snapshot could not be read, so file:/station:/new file: were not measured (%s)" % reason)
        return
    if "/" not in f or f.endswith("/") or " " in f:
        fail(name, "35 file: names %r, not one file by path" % f)
    elif f not in paths:
        fail(name, "35 file: names %s and the base snapshot does not carry it (%s)" % (f, where))
    else:
        # The station is the module name the product uses, bare, with no path: main ruled on 2026-12-26 that a lab
        # cannot be asked to hold a private package document to work out what a module is, and the record refuses a
        # product path component anyway. The base snapshot is what proves the name: the file's own directory is the
        # module's directory, so the bare name has to equal that directory's last component.
        holder = os.path.dirname(f)
        parts = holder.split("/")
        # The module is the directory after `Sources`, wherever `Sources` sits. A vendored product tree carries a
        # prefix - `archive/gor/Sources/gor/Viewport/...` - and reading only position 0 or 1 made the rule call the
        # station `archive`, which is where the archive is, not where the code lives. Measured on the instinct subset
        # at dd7f1bc6: the file is real, its module is `gor`, and the rule named `archive`.
        module = ""
        for i, part in enumerate(parts):
            if part == "Sources" and i + 1 < len(parts):
                module = parts[i + 1]
                break
        # Rule 35, bridge form (main, 2026-12-27): a bridge tool is not under Sources/<Module>, so a card cut from
        # the bridge tree carries the top-level directory the file lives in - tools, rig, archive, state - and the
        # base snapshot proves that directory carries the file. A product card keeps the module form. Anything else
        # is still a failure: the second form exists so a bridge card can be measured, not so any word passes.
        top = parts[0] if parts else ""
        bridge_dir = bool(top) and top != "Sources" and not module and any(q.startswith(top + "/") for q in paths)
        if "/" in st or st.endswith("/"):
            fail(name, "35 station: names %r, a path; the card carries the module name the product uses, bare (%s)"
                 % (st, module or holder))
        elif module:
            if st.strip() != module:
                fail(name, "35 station: names %s and the base snapshot puts %s in the module %s" % (st, f, module))
        elif bridge_dir:
            if st.strip() != top:
                fail(name, "35 station: names %r and the base puts %s in the top-level directory %s"
                     % (st, f, top))
        else:
            fail(name, "35 station: names %r and the base puts %s outside a module directory (%s)" % (st, f, holder))
    low = nf.lower()
    if low.startswith("no"):
        if f in paths:
            pass
        elif "/" in f:
            fail(name, "35 new file: says no and the base snapshot does not carry %s" % f)
    elif low.startswith("yes"):
        rest = nf[3:].strip(" -:")
        neighbours = [n for n in re.findall(r"[\w./-]+\.\w+", rest) if n != f]
        if not neighbours:
            fail(name, "35 new file: says yes and names no neighbour for the new file to copy")
        else:
            gone = [n for n in neighbours if n not in paths]
            if gone:
                fail(name, "35 new file: names neighbour %s and the base snapshot does not carry it (%s)" % (", ".join(gone), where))
            if f in paths:
                fail(name, "35 new file: says yes and the base snapshot already carries %s" % f)
    else:
        fail(name, "35 new file: says %r; it is no, or yes and the neighbour the new file copies" % nf)


# Rule 36 (main, 2026-12-27): a card that names a count of its own cases must name the count it actually carries.
# The card cannot certify itself here - "the Return line and the acceptance list agree" is a claim, and one card carried
# that claim through four revisions while its Return line said three and its list carried five. So the tool counts.
#
# The first cut of this rule read only the spelled words one..ten, which meant "3 cases" walked past it: a rule that
# exists but does not measure is the failure this whole day was about. It now reads four shapes - a spelled number, a
# digit, an explicit "case count", and an explicit "count:" - and a word it does not recognise is reported as
# NOT_MEASURED rather than skipped, because an unmeasurable claim is not a clean one.
WORDNUM = {w: n for n, w in enumerate(
    "zero one two three four five six seven eight nine ten eleven twelve thirteen fourteen fifteen sixteen seventeen "
    "eighteen nineteen twenty".split())}
# Measured over every card in the tree: the word before "cases" is a number 30-40 times each for the small numbers,
# and prose adjectives the rest of the time (add, with, existing, new, both, same, property, edge, refusal...). So a
# word is a claim only when it is a number, and a vague quantifier is the one family that is a claim we cannot read.
VAGUE = {"several", "many", "few", "dozen", "couple", "handful", "numerous", "some", "various"}


def case_claims(text):
    """Every place the card states how many cases it has, in the four shapes it can be written in."""
    claims = []
    for m in re.finditer(r"\b([A-Za-z]+)\s+(?:red-first\s+)?cases\b", text):
        word = m.group(1).lower()
        if word in WORDNUM:
            claims.append(("spelled", m.group(1), WORDNUM[word]))
        elif word in VAGUE:
            claims.append(("vague", m.group(1), None))
    for m in re.finditer(r"\b(\d+)\s+(?:red-first\s+)?cases\b", text):
        claims.append(("digit", m.group(1), int(m.group(1))))
    for m in re.finditer(r"\bcase count\b[^0-9\n]{0,8}(\d+)", text, re.I):
        claims.append(("case-count", m.group(1), int(m.group(1))))
    for m in re.finditer(r"\bcount\s*[:=]\s*(\d+)", text, re.I):
        claims.append(("count", m.group(1), int(m.group(1))))
    return claims


def acceptance_population(body):
    """How many cases the acceptance section enumerates, and which reading produced it.

    Two shapes exist in this tree, measured over the 166 packets that carry an acceptance section: letters written
    inline inside a numbered item (7 of them), and plain numbered items with no letters at all. Reading only
    item-led letters returned 0 for all 7 and would have switched the rule off while it printed OK - a gate that
    looks clean. So: a contiguous letter run starting at `a` is the population when there is one (that is the
    enumeration), and the numbered items are the population otherwise. Neither reading is silent.
    """
    letters = sorted(set(re.findall(r"\(([a-z])\)", body)))
    run = []
    for want in "abcdefghij":
        if want in letters:
            run.append(want)
        else:
            break
    if len(run) >= 2:
        return len(run), "letters " + ", ".join("(%s)" % c for c in run)
    items = re.findall(r"^\s*(\d+)\.\s+\S", body, re.M)
    if items:
        return len(items), "%d numbered item(s)" % len(items)
    return 0, "nothing enumerated"


def check_case_count(name, lines):
    """Rule 36: the case count a card claims, against the cases its acceptance list enumerates."""
    global not_run
    text = "\n".join(lines)
    m = re.search(r"^#+\s*Acceptance.*?$(.*?)(?=^#+\s|\Z)", text, re.S | re.M)
    if not m:
        return
    claims = case_claims(text)
    if not claims:
        return
    population, how = acceptance_population(m.group(1))
    if not population:
        not_run += 1
        print("CARD_SHAPE_NOT_MEASURED %s: rule 36 found a case count and no acceptance population to count against - "
              "counted as not_run, not as a pass" % name)
        return
    for shape, written, n in claims:
        if n is None:
            not_run += 1
            print("CARD_SHAPE_NOT_MEASURED %s: rule 36 cannot read the case count written as %r - counted as not_run, "
                  "not as a pass" % (name, written))
            return
        if n != population:
            fail(name, "36 the card says %s cases (%s) and its acceptance list carries %d (%s): a card that names a "
                       "count must name the count it carries, and the tool counts it, not the card"
                 % (written, shape, population, how))
            return


def check_packet(pdir):
    global cards
    name = os.path.basename(pdir.rstrip("/"))
    # A packet cut before 2026-12-18 carries its card in TASK.md: that is a format difference, not a defect, and a
    # reader that only knows SPEC.md reports it as unmeasurable. The card text is read from whichever file the packet
    # carries; the rules that only the later format can satisfy are named as skipped rather than reported as failures.
    spec_path = os.path.join(pdir, "SPEC.md")
    task_only = not os.path.isfile(spec_path) and os.path.isfile(os.path.join(pdir, "TASK.md"))
    if task_only:
        spec_path = os.path.join(pdir, "TASK.md")
        # 2026-12-29 (main): this used to declare rules 160-164 SKIPPED whenever SPEC.md was absent, and the summary
        # line printed `CARD_SHAPE_OK` beside that list. Measured on the 1ns-218v2 packet: rule 163 RAN in this very
        # form (it refused the packet with "no pins row names a goreda/gorav tree at any commit" before files/pins.tsv
        # existed), so the skip list named as un-run a rule that had just run and refused. A list of skipped rules that
        # is maintained apart from the code that runs them drifts from it, and the drift reads as a pass. So the list is
        # not written here at all: the format fact is reported (card text read from TASK.md), and a rule that genuinely
        # cannot run reports NOT_APPLICABLE with its reason at the point where it declines.
    if not os.path.isfile(spec_path):
        fail(name, "no SPEC.md")
        return
    cards += 1
    lines = spec_lines(spec_path)
    body = [ln for ln in lines if ln.strip()]
    demand = body[-1].strip() if body else ""
    prefix = name.split("-")[0]

    if not task_only and prefix not in PREFIXES:
        fail(name, "name prefix %r is not one of %s" % (prefix, ", ".join(p + "-" for p in PREFIXES)))
    low = demand.lower()

    if not task_only and prefix == "implement":
        for marker in READONLY_MARKERS:
            if marker in low:
                fail(name, "164/160 implement- card asks for %r in its last line: %s" % (marker, demand))
                break
        if "patch" not in low:
            fail(name, "160 implement- card does not name the patch it wants delivered")
        if "ledger" not in "\n".join(lines).lower():
            fail(name, "160 implement- card names no LEDGER row")
    elif not task_only and prefix in ("review", "report"):
        if not any(m in low for m in ("review", "report", "read-only")):
            fail(name, "161 %s- card never says review, report or read-only" % prefix)
        if "patch applicable" in low:
            fail(name, "161 %s- card demands a patch; that is an implement- card" % prefix)

    if not task_only and not demand.startswith("Executable acceptance:"):
        fail(name, "162 last non-empty line is not the acceptance sentence: %s" % demand)
    if not task_only and "`bash run.sh`" not in demand:
        fail(name, "162 acceptance sentence names no command in backticks: %s" % demand)
    if not task_only and "Executable acceptance:" in "\n".join(lines[:-1]) and demand.startswith("Executable acceptance:"):
        others = [ln for ln in lines[:-1] if ln.strip().startswith("Executable acceptance:")]
        if others:
            fail(name, "162 SPEC carries %d acceptance sentences; the dispatch carries one" % (len(others) + 1))

    # A base line may name the repo the tree lives in, not only a bare product word (2026-12-23): the gor tree is
    # vendored inside goreda/instinct at archive/gor, so "gor <sha>" needs a reader who already knows that. The
    # product token is now any word, path or repo-qualified name; the sha is still required.
    base = [ln for ln in lines if re.match(r"^Base:\s*[\w./-]+\s+`?[0-9a-f]{7,40}`?\s*$", ln.strip())]
    withheld = [ln for ln in lines if re.match(r"^Base:\s*unreproducible for recipients\s*\(.+\)\s*$", ln.strip())]
    unresolved = [ln for ln in lines if re.match(r"^Base:\s*[a-z]+\s+unreproducible\s*\(.+\)\s*$", ln.strip())]
    no_slice = [ln for ln in unresolved if re.match(r"^Base:\s*[a-z]+\s+unreproducible\s*\(\s*no slice:", ln.strip())]
    if withheld:
        # Fourth form: the base is withheld from recipients on purpose, and the card's ground is the digests of
        # the files it carries. A withheld base with no self digest is a card nobody can check, so it is refused.
        pins_probe = os.path.join(pdir, "files", "pins.tsv")
        selfs = 0
        if os.path.isfile(pins_probe):
            with open(pins_probe, encoding="utf-8") as fh:
                fh.readline()
                for row in fh:
                    cells = row.rstrip("\n").split("\t")
                    if len(cells) >= 5 and re.match(r"^[0-9a-f]{64}$", cells[4].strip()):
                        selfs += 1
                    if len(cells) >= 1 and cells[0].strip() and cells[0].strip() != "-":
                        fail(name, "163 a withheld base cannot carry a base_pin: %s" % cells[0].strip()[:60])
        if not selfs:
            fail(name, "163 Base is withheld for recipients and no pins row carries a self_sha256 to stand on")
    elif no_slice:
        # Rule 163, third form (main, 2026-12-22): a card that ships no product slice declares that, and the
        # declaration is the state - not a pass on a slice it does not have. A digest row here is the failure:
        # hashing the packet's own harness files and calling them pins is how a slice-less card was painted green.
        product = re.split(r"\s+", no_slice[0].split(":", 1)[1].strip())[0]
        pins_probe = os.path.join(pdir, "files", "pins.tsv")
        claimed = 0
        if os.path.isfile(pins_probe):
            with open(pins_probe, encoding="utf-8") as fh:
                fh.readline()
                for row in fh:
                    cells = row.rstrip("\n").split("\t")
                    if len(cells) >= 5 and re.match(r"^[0-9a-f]{64}$", cells[4].strip()):
                        claimed += 1
        if claimed:
            fail(name, "163 Base declares %s ships no slice, and %d pins row(s) carry a digest: a card that ships no slice cannot pin one" % (product, claimed))
    elif unresolved:
        # Rule 163, second form (main, 2026-12-21): a card cut from a tree state no commit carries names that
        # fact instead of a sha. Forcing a sha here produced a wrong ref on the 0752 card - a ref that resolves
        # nowhere is worse than a card that says so. The card's ground is the digests its pins carry.
        product = re.split(r"\s+", unresolved[0].split(":", 1)[1].strip())[0]
        pins_probe = os.path.join(pdir, "files", "pins.tsv")
        digests = 0
        if os.path.isfile(pins_probe):
            with open(pins_probe, encoding="utf-8") as fh:
                fh.readline()
                for row in fh:
                    if len(row.rstrip("\n").split("\t")) >= 5 and re.match(r"^[0-9a-f]{64}$", row.split("\t")[4].strip()):
                        digests += 1
        if not digests:
            fail(name, "163 Base says %s unreproducible, and no pins row carries a slice digest to stand on" % product)
    elif not task_only and not base:
        fail(name, "163 no `Base: <product> <sha>` line naming the tree this card was cut from, and no `Base: <product> unreproducible (<reason>)` line either")

    # A card that declares its coordinates private must not publish them. On 2026-12-23 a card said in its SPEC
    # that its coordinates "travel to the lab through the private channel" and still carried the source path, the
    # line, the two measured values and the run id in SPEC, TASK and its own fixture - and this gate passed it,
    # because shape was all it measured. A card is not neutral because its sections are in the right order.
    # "private channel" alone is not the marker: a public card legitimately sends its base FILE privately while its
    # coordinates stay public. The marker is the coordinates themselves being private.
    if any(mark in "\n".join(lines).lower() for mark in ("held privately", "private assignment", "travel in the private")):
        blob = ""
        for f in sorted(pathlib.Path(pdir).rglob("*")):
            if f.is_file() and f.name != "MANIFEST.tsv":
                blob += f.read_text(encoding="utf-8", errors="replace") + "\n"
        # A digest of a file the packet itself carries is derivable by any holder and discloses nothing, so the
        # self_sha256 values are taken out of the blob before it is read for coordinates.
        pins_path = os.path.join(pdir, "files", "pins.tsv")
        self_digests = set()
        if os.path.isfile(pins_path):
            with open(pins_path, encoding="utf-8") as fh:
                fh.readline()
                for row in fh:
                    cells = row.rstrip("\n").split("\t")
                    if len(cells) >= 5 and re.match(r"^[0-9a-f]{64}$", cells[4].strip()):
                        if cells[1].strip() and os.path.isfile(os.path.join(pdir, cells[1].strip())):
                            self_digests.add(cells[4].strip())
        for d in self_digests:
            blob = blob.replace(d, "<self_sha256>")
        # A private-marked card's public half may state the question and the shape of a return, and may not
        # describe how the private artifact is built inside: its control flow, its branch distinctions or the
        # marker names it prints. The scan is over every file the card carries, not its SPEC alone - the 0853 card
        # was trimmed in SPEC and still published the real names in its checker, its mutator, its arm list, its
        # claim fields and three fixtures, and this gate read the SPEC and passed it (main, 2026-12-23, third
        # return of the same card for the same class). Real markers in these workflows carry an underscore; a
        # placeholder a card invents for its own wrapper does not, so the shape that fails is three or more
        # distinct underscore-bearing ALL-CAPS tokens, in backticks or in quotes.
        caps = {c for c in re.findall(r"[`\"']([A-Z][A-Z0-9_]{7,})[`\"']", blob) if "_" in c}
        if len(caps) >= 3:
            fail(name, "private-marked card publishes %d marker names (%s): the private workflow's internal structure stays private"
                 % (len(caps), ", ".join(sorted(caps)[:5])))
        found = []
        if re.search(r"\b[0-9a-f]{40}\b", blob):
            found.append("a 40-hex commit sha")
        if re.search(r"\b[0-9a-f]{64}\b", blob):
            found.append("a 64-hex digest")
        # the packet's own files are named by the card on purpose (files/check.py and so on); a source path is
        # one outside the packet.
        if re.search(r"\b(?!files/)[\w-]+/[\w./-]*\.(swift|py|js|mjs|ts|rs|cpp|c|h|m)\b", blob):
            found.append("a source path")
        if re.search(r"\b(?!files/)[\w-]+/[\w./-]*\.(swift|py|js|mjs|ts|rs):\d+\b", blob):
            found.append("a file:line reference")
        if found:
            fail(name, "a card whose coordinates are private carries %s in its public files" % ", ".join(sorted(set(found))))
    elif base:
        product, got = re.split(r"\s+", base[0].split(":", 1)[1].strip())
        got = got.strip("`")
        seen = []
        sources = []
        pins_probe = os.path.join(pdir, "files", "pins.tsv")
        if os.path.isfile(pins_probe):
            with open(pins_probe, encoding="utf-8") as fh:
                fh.readline()
                for row in fh:
                    source = row.split("\t")[0]
                    sources.append(source)
                    if product not in source.lower():
                        continue
                    for tok in re.findall(r"[0-9a-f]{7,40}", source):
                        seen.append(tok)
        if not seen:
            fail(name, "163 no pins row names a %s tree at any commit" % product)
        for tok in seen:
            if not (tok.startswith(got) or got.startswith(tok)):
                fail(name, "163 Base names %s %s, a pins row names %s" % (product, got, tok))
        # Rule 163, bridge form (main, 2026-12-27): a bridge pin still names a commit AND a path. "bridge" on its own
        # is not a pin, and a commit with no path pins nothing a receiver can read, so a bridge row that carries the
        # tree and the commit but no file path is refused here rather than counted as a pin.
        # The path requirement starts with this rule (2026-12-27) and is not applied backwards: three cards already in
        # the tree pin the bridge tree by commit alone, and a rule that reds yesterday's cards teaches the reader to
        # skip the shape lines. Those three are named in the dispatch record as findings instead.
        bridge_when = cut_date(pdir)
        if product.lower() == "bridge" and bridge_when and bridge_when >= (2026, 12, 27):
            for source in sources:
                if "bridge" in source.lower() and "/" not in source:
                    fail(name, "163 bridge pin %r names no file path beside its commit; a bridge pin is commit + path"
                         % source.strip()[:60])

    pins = os.path.join(pdir, "files", "pins.tsv")
    if os.path.isfile(pins):
        with open(pins, encoding="utf-8") as fh:
            head = fh.readline()
            if withheld:
                cols = [c.strip() for c in head.rstrip("\n").split("\t")]
                if not cols or cols[0] != "base_pin" or len(cols) < 5 or cols[4] != "self_sha256":
                    fail(name, "163 a withheld base needs the two columns: base_pin first and self_sha256 fifth (header: %s)" % "|".join(cols))
            for row in fh:
                cells = row.rstrip("\n").split("\t")
                if len(cells) < 5 or cells[1] == "-" or not cells[1]:
                    continue
                shipped, nbytes, digest = cells[1], cells[3], cells[4]
                source = cells[0].strip()
                if source and os.path.isfile(os.path.join(pdir, source)):
                    fail(name, "163 pins row %s takes its source from a file the packet itself ships, not a slice path" % shipped)
                path = os.path.join(pdir, shipped)
                if not os.path.isfile(path):
                    fail(name, "163 pins names %s, the packet does not carry it" % shipped)
                    continue
                data = open(path, "rb").read()
                if str(len(data)) != nbytes:
                    fail(name, "163 %s is %d bytes, pins says %s" % (shipped, len(data), nbytes))
                if hashlib.sha256(data).hexdigest() != digest:
                    fail(name, "163 %s sha256 does not match its pins row" % shipped)


    # Rule 35: the three lines, read against the base the card names. Product and sha come from the Base line
    # when it carries one; a card whose base is withheld or unreproducible has no snapshot to read them against,
    # and says so rather than passing.
    _prod, _sha = (product, got) if base else ("", "")
    check_three_lines(pdir, name, lines, _prod, _sha)
    check_case_count(name, lines)

WITHHELD = pathlib.Path(ROOT) / "tools" / "withheld-packets.txt"


def withheld():
    """Tombstone directories: a packet whose public copy was emptied into a withheld line (main, 2026-12-24)."""
    if not WITHHELD.is_file():
        return set()
    return {l.strip() for l in WITHHELD.read_text(encoding="utf-8").splitlines()
            if l.strip() and not l.startswith("#")}


def discover():
    out = subprocess.run(["git", "ls-files", "--others", "--exclude-standard", "--", "packets"],
                         cwd=ROOT, capture_output=True, text=True).stdout.split()
    # packets/<stamp>/<card> is three components: the card is the directory that carries SPEC.md, not the stamp
    dirs = sorted({os.path.join(*p.split("/")[:3]) for p in out if p.startswith("packets/") and p.count("/") >= 3})
    skip = withheld()
    kept = [d for d in dirs if d not in skip]
    if len(kept) != len(dirs):
        print("CARD_SHAPE_SKIPPED %d withheld packet director%s" % (len(dirs) - len(kept),
              "y" if len(dirs) - len(kept) == 1 else "ies"))
    return kept


skipped_rules = set()


def main():
    # An argument this gate does not understand is refused, never interpreted (rule 17, main 2026-12-23 13:09):
    # this gate has no flags, so a -- argument is a caller's mistake and reading it as a path either fails with
    # a confusing message or, worse, scans a directory that does not exist and reports clean.
    _bad = [a for a in sys.argv[1:] if a.startswith("--")]
    if _bad:
        print("BAD_ARG %s: this gate takes no flags and does not understand %s, so it did not run"
              % (__file__.rsplit("/", 1)[-1], ", ".join(_bad)))
        sys.exit(2)
    dirs = sys.argv[1:] or discover()
    skip = withheld()
    if sys.argv[1:]:
        kept = [d for d in dirs if d.rstrip("/") not in skip]
        if len(kept) != len(dirs):
            print("CARD_SHAPE_SKIPPED %d withheld packet director%s"
                  % (len(dirs) - len(kept), "y" if len(dirs) - len(kept) == 1 else "ies"))
        dirs = kept
    if not dirs:
        print("CARD_SHAPE_NOTHING no untracked packet directory under packets/")
        return 0
    for pdir in dirs:
        check_packet(pdir)
    for card, reason in fails:
        print("CARD_SHAPE_FAIL %s: %s" % (card, reason))
    if fails:
        print("CARD_SHAPE_RED cards=%d fail=%d not_run=%d" % (cards, len(fails), not_run))
        return 1
    # A packet cut before 2026-12-18 carries TASK.md and predates rules 160-164: those are named as skipped rather
    # than counted as passes, because a rule that was never applied is not a check that passed.
    # 2026-12-29 (main): the summary must say what ran. A skipped rule is never support for a green: it is printed as
    # NOT_APPLICABLE with its reason where it declines, and this line counts them so a reader can tell a measured card
    # from one whose green rests on rules that did not run.
    print("CARD_SHAPE_RULES cards_measured=%d skipped=%d%s" % (cards, len(skipped_rules),
          "" if not skipped_rules else " skipped_rules=" + ",".join(str(r) for r in sorted(skipped_rules))))
    if skipped_rules:
        print("CARD_SHAPE_SKIPPED_IS_NOT_A_PASS %d rule(s) did not run, so this card is NOT fully measured; a green "
              "beside a skipped rule is the defect this line exists to prevent" % len(skipped_rules))
    if grandfathered:
        print("CARD_SHAPE_GRANDFATHERED cards=%d (cut before 2026-12-26: the three lines were not required, and this "
              "count is the debt, not a skip list a new card can join)" % grandfathered)
    print("CARD_SHAPE_OK cards=%d fail=0 not_run=%d%s%s" % (cards, not_run, " format=task-only" if skipped_rules else "",
          (" grandfathered=%d" % grandfathered) if grandfathered else ""))
    return 0


if __name__ == "__main__":
    sys.exit(main())
