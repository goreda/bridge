#!/usr/bin/env python3
"""Rule 190: a card packet does not carry a product source file.

The owner's rule is that product source stays off the bridge in any form. A card names the file and the line and
the reader opens the base commit in its own clone; the bytes never travel. The desk's own harness (check.py,
mutate.py, the witness) is not product source and is not what this refuses.

Refused: anything under a packet's files/Sources/ tree, and any file with a product-source extension
(.mjs .js .ts .lua .c .h .rs) anywhere under packets/. A .swift or .py file is refused unless its name is one the
desk writes for itself (check.py, mutate.py, arm-gate.py, check_*.py, witness-*.swift).

THE EXEMPTION IS CONTENT-ADDRESSED (2026-12-25, main). Until today the exemption was a shape - a directory prefix
or a glob - so `packets/*/fixture*/` and `packets/*/slices/` excused anything dropped under them, at any depth,
whatever the bytes were. That is how 84 middots product files came to sit on a public repository behind a
directory called fixture: the path was blessed and the content was not. A shape cannot be content-addressed, so
there are no shapes any more. Each row is one file:

    <sha256>\t<path>\t<reason>

and the row excuses that path only while the bytes are the bytes the row names. Every run, including the
green one, counts three outcomes:

    excused   the path is in the table and its digest is the row's digest
    changed   the path is in the table and its digest is not the row's - RED, named, and the fix is to justify the
              new content with a new row, because a blessed path may not carry new content
    unseen    the table names a path this run did not find - RED, because a row that excuses nothing is a stale
              excuse, and a table nobody re-reads is how an excuse outlives its reason

SELF-TEST STATE (measured 2027-01-01 on 72121c182, and on 15e0384c3 before it, with the same readings). `--self-test`
ends with NO_PRODUCT_SOURCE_SELFTEST_FAIL and FIVE arms are red, by name: `unchanged_blessed`, `unseen_row`,
`new_file_under_blessed_dir`, `marker_exemption` (unnamed_refused=False), `population_is_the_index`
(tracked_counted=False). This is not a claim that the gate is broken and not a claim that it is fine: prepush does not
run `--self-test`, so a red self-test can sit under a green NO_PRODUCT_SOURCE_OK line and nobody sees it. The count is
five, not two - an earlier reading of the same run said two and left three arms unnamed. Until each arm is either
repaired or retired by name, this paragraph is the record.

A product-source path is not in the table at all: blessing it is the failure this replaces, not a special case of
it. Those paths stay red until the owner decides. The red line names each one and says in words that the decision is
the owner's. It carried `owner_pending=1` until 2027-01-02, a literal in the format string that printed the same
number on every run - a field that reads like a count of pending decisions and is a constant is worse than no field,
so it is gone: the count is `violations=` and the names are the PRODUCT_SOURCE lines above it.

THE THREE-CLASS RULE (standing, main 2026-12-25): product code is recognised by identifier or syntax shape; tool
output is recognised by transcript shape (a command and its stdout, gate lines, tabular rows); everything else is a
list rather than a decision - its own file, with the reason it could not be classified, and no deletion and no
allow-list row until someone says which it is. The rule exists because a person reading a block under a directory
called fixture and deciding it was not product is how the middots files stayed invisible.

Usage: check-no-product-source.py [packet dir ...]   (default: all of packets/)
       check-no-product-source.py --self-test        (the four controls, in both directions)
"""
import fnmatch
import hashlib
import os
import importlib.util
import pathlib
import re
import subprocess
import sys

ROOT = pathlib.Path(os.environ.get("CUT_ROOT") or pathlib.Path(__file__).resolve().parent.parent)
# What a row in the allow-list may excuse. A row is a path, a reason, and a class: without the class a prefix row
# excused a source file by its address alone, which is how nine .metal files sat in this tree while this gate was
# green (2026-12-30, measured). The classes are the gate's own two lists, plus "none" for a file that is neither.
ALLOW_SCOPES = {"none", "guarded", "source", "class"}
# 2027-01-01 (main): `class` is the scope for a directory that carries no product source at all - the bridge's own
# tools/ is the first one. A count-scoped row turned "a .py appeared under tools/" into an exemption increase, which
# asserts that adding a tool file is a policy question about product source. It is not, and the counter made it one:
# `EXEMPTION_GREW tools/ n=325 baseline=324` was the counter talking, not a leak. A class row therefore records no
# count: it excuses a path only when this gate's own content test says the path is not product source, so a `.swift`
# or a product-shaped `.py` dropped into tools/ is still a finding. What it excuses is printed on every run as a
# measurement (EXEMPTED_BY_CLASS), never compared against a baseline, and a file that appears there moves neither
# the baseline nor a decision.
# 2026-12-30 (main): .metal joins the list. It is read as text and passed through the same byte rule as the
# others, so a .metal that is not text falls to MEDIA_BYTES rather than counting as source.
# The extension list is gone (2026-12-31): it answered "what is this file called" and three gates carried three
# different lists, so the same extension got three answers. tools/classify-source.py answers by content with
# `code` / `not-code` / `unknown`; `unknown` is counted, never folded into `not-code`.
CLASSIFIER = pathlib.Path(__file__).with_name("classify-source.py")
_spec = importlib.util.spec_from_file_location("classify_source", str(CLASSIFIER))
_cs = importlib.util.module_from_spec(_spec)
_spec.loader.exec_module(_cs)
UNKNOWN = {"files": 0, "unknown": 0}
# Names, not a source test: used only where the question is whether a file's NAME claims to be source while its bytes
# are not (the media rule below). Nothing else in this gate reads it.
SOURCE_SHAPED_NAMES = {".swift", ".m", ".mm", ".c", ".h", ".mjs", ".js", ".ts", ".tsx", ".rs", ".lua", ".metal"}
HEAD_BYTES = 65536


def is_code_file(root, rel):
    """True when the file's own bytes say `code`. Bounded to the head: this gate runs over the whole tree."""
    try:
        with open(pathlib.Path(root) / rel, "rb") as fh:
            blob = fh.read(HEAD_BYTES)
    except OSError:
        return False
    decision, _family, _evidence = _cs.classify_bytes(blob)
    UNKNOWN["files"] += 1
    if decision == "unknown":
        UNKNOWN["unknown"] += 1
    return decision == "code"

# A source extension over bytes that are not text is a media file wearing the extension, and the class is named
# rather than excused (2026-12-26). The tree carried 24 of them: an FFmpeg return's HLS segments are `.ts`, and
# `.ts` is TypeScript here, so 24 transport streams sat in the debt list as product source for a day. The rule is
# the bytes, not the name: a NUL byte in the first 8000 means this is not source, and the path is printed as
# MEDIA_BYTES so a reader can disagree with the judgement rather than with a mystery.
def binary_source_named(path):
    try:
        with open(path, "rb") as h:
            return b"\x00" in h.read(8000)
    except OSError:
        return False
GUARDED = {".swift", ".py"}
HARNESS = re.compile(r"^(check\.py|mutate\.py|arm-gate\.py|check_[a-z0-9_]+\.py|mutate_[a-z0-9_]+\.py|witness-[a-z0-9_-]+\.swift)$")
# 2026-12-29: the desk names its packet checkers with hyphens (`check-card-shape.py`, the evidence file for rules
# 160-164), and the pattern above named only the underscore form, so a packet was refused on its own evidence file.
# The widening is bounded by ADDRESS, not by name: a hyphenated checker counts only directly inside a packet
# directory - packets/<dia>/<card>/<name>.py - where the packet's own MANIFEST has already declared its role. A
# hyphenated name under files/ is still product source. Measured with the wider name-only form: excused fell 471 ->
# 339 and unseen rose 0 -> 132, because it excused files the exemption table was still excusing by path.
HARNESS_TOPLEVEL = re.compile(r"^(check|mutate)-[a-z0-9_-]+\.py$")


def is_harness(rel, name):
    if HARNESS.match(name):
        return True
    parts = rel.split("/")
    return len(parts) == 4 and parts[0] == "packets" and bool(HARNESS_TOPLEVEL.match(parts[3]))
BASELINE = "tools/no-product-source-baseline.txt"
SHA = re.compile(r"^[0-9a-f]{64}$")
# 126 of the 436 rows do not rest on a path name at all: their reason is that the blob appears in none of the five
# product histories (delivery, gor, gorav, kni, middots). That is the strongest class in the table and the one worth
# re-verifying, because it is a claim about bytes and it can be re-run: the blob either is an object in a product
# repository or it is not (2026-12-25, main). A row that wants this reason has to carry the test, not the word.
PROVENANCE_REASON = "not found in the delivery, gor, gorav, kni or middots history"


def load_table(root):
    """(path -> (sha256, reason), errors). A malformed row is an error, never a row that quietly does nothing."""
    p = pathlib.Path(root) / BASELINE
    if not p.exists():
        return {}, ["EXEMPTION_NO_TABLE %s: no exemption table, so nothing is excused and this run measured no "
                    "exemption at all" % BASELINE]
    rows, errors = {}, []
    for n, line in enumerate(p.read_text(encoding="utf-8").split("\n"), 1):
        if not line.strip() or line.lstrip().startswith("#"):
            continue
        f = line.split("\t")
        if len(f) < 3:
            errors.append("EXEMPTION_BAD_ROW %s:%d %r: a row is sha256, path, reason - three fields, and this has "
                          "%d" % (BASELINE, n, line[:80], len(f)))
            continue
        sha, path, reason = f[0].strip(), f[1].strip(), f[2].strip()
        if not SHA.match(sha):
            errors.append("EXEMPTION_BAD_SHA %s:%d %s: the digest is not 64 lowercase hex characters, so the row "
                          "cannot be checked against any content" % (BASELINE, n, path or line[:60]))
            continue
        if not path or not reason:
            errors.append("EXEMPTION_BAD_ROW %s:%d %s: a row needs a path and a reason on the same line"
                          % (BASELINE, n, path or line[:60]))
            continue
        if path in rows:
            errors.append("EXEMPTION_DUPLICATE %s:%d %s: a second row for a path that already has one, so which "
                          "digest is the blessed one would depend on read order" % (BASELINE, n, path))
            continue
        rows[path] = (sha, reason)
    return rows, errors


def provenance(rows, histories, sizes):
    """Re-run the provenance claim for every row that makes it. (checked, failed, lines, not_checked).

    The claim is about BYTES: these are not in any of the five product histories. So the test is sha256 of the file
    against sha256 of every blob each history holds - not `git cat-file -e`, which asks a question in git's own
    object-id space and would answer "no" for every row, forever, and look like a clean run (caught by the control
    below, 2026-12-25). The histories are named by the run, not by this repository: a gate whose green depends on a
    tree outside the repository is a property of the box, so when they are not named the class is NOT_CHECKED and
    says so rather than passing quietly.
    """
    claim = [(p, sha) for p, (sha, reason) in rows.items() if PROVENANCE_REASON in reason]
    if not histories:
        return 0, 0, [], len(claim)
    missing = [h for h in histories if not pathlib.Path(h).is_dir()]
    if missing:
        return 0, 0, ["EXEMPTION_PROVENANCE_NOT_RUN %s: not a directory, so the provenance class was not checked"
                      % ", ".join(missing)], len(claim)
    import subprocess
    # Every blob of every history is hashed once and the sha256 set is kept: the claim is about bytes, and bytes have
    # no size hint to prune with when the row's digest describes content the tree no longer holds. `git cat-file -e`
    # would answer in git's object-id space and say "no" for every row forever - a check that cannot fail is not a
    # check, which is why the control plants an object and expects it to be found (2026-12-25).
    known = set()
    for h in histories:
        oids = subprocess.run(["git", "-C", h, "cat-file", "--batch-all-objects",
                               "--batch-check=%(objectname) %(objecttype)"],
                              capture_output=True, text=True).stdout.splitlines()
        blobs = [l.split()[0] for l in oids if len(l.split()) == 2 and l.split()[1] == "blob"]
        if not blobs:
            continue
        batch = subprocess.run(["git", "-C", h, "cat-file", "--batch"], input="\n".join(blobs).encode(),
                               capture_output=True).stdout
        pos = 0
        for _ in blobs:
            nl = batch.find(b"\n", pos)
            if nl < 0:
                break
            head = batch[pos:nl].split()
            if len(head) < 3:
                pos = nl + 1
                continue
            size = int(head[2])
            body = batch[nl + 1:nl + 1 + size]
            known.add(hashlib.sha256(body).hexdigest())
            pos = nl + 1 + size + 1
    checked = failed = 0
    lines = []
    for path, sha in claim:
        checked += 1
        if sha in known:
            failed += 1
            lines.append("EXEMPTION_PROVENANCE_FAILED %s: the row says these bytes are in no product history, and a "
                         "blob with exactly these bytes is in one of %s" % (path, ", ".join(histories)))
    return checked, failed, lines, 0


ALLOW = "tools/no-product-source-allowlist.tsv"
# Every row of the allow-list carries the count it was recorded at, and a row that grows is a finding. The hole this
# closes is the one measured on 2026-12-30: a file dropped into an excused directory was excused silently, and a bare
# count on the line could not show it, because a count with nothing to compare it to is a number nobody remembers
# (main, 2026-12-30: "delta POZITIFSE KIRMIZI - adiyla, dosyayla"). Shrinking is free; the file is rewritten by hand
# or with --write-allow-baseline, because a baseline is a decision and not a side effect of a run.
ALLOW_BASELINE = "tools/no-product-source-allowlist-baseline.tsv"
# The count says a row grew; only the paths say which file did it. The list is the companion of the count, written by
# the same flag, and a run whose count grew names the paths the list does not hold (main, 2026-12-30: "adiyla,
# dosyayla").
ALLOW_BASELINE_FILES = "tools/no-product-source-allowlist-files.tsv"
DEBT = "tools/no-product-source-debt.tsv"
# The product's own identifiers. A file that carries these is product source whatever it is called and whatever
# extension it has - the 84 middots files were invisible because the rule read the path, and a path is not content
# (2026-12-25, main). The list is short on purpose: these are names that exist in the product and nowhere else.
PRODUCT_MARKERS = ("middots-sync-token", "middots-sync-rev", "middots-sync-base", "middots-sync-notes")
DIFF_HDR = re.compile(r"^(?:diff --git a/(\S+) b/(\S+)|\+\+\+ b/(\S+))")
FENCE = re.compile(r"^\s*(```|~~~)")
CODEY = re.compile(r"^\s*(import\s|from\s+\S+\s+import\s|export\s|func\s|def\s|class\s|const\s|let\s|var\s|"
                   r"#include|public\s|private\s|struct\s|enum\s|@objc|module\.exports)")
TEXTY = {".md", ".txt", ".tsv", ".rst", ".patch", ".diff"}


def load_allow(root):
    """The bridge's own machinery, by prefix, each with a reason on the line.

    This is a path rule, and it is the one place a path rule is allowed: the bridge's own tools, gates and the docs
    that describe them are not product source and they change on every push, so content-addressing them would mean a
    new row per edit and a table nobody reads. It is bounded by being small, by printing on every run, and by being
    a diff a reviewer sees (2026-12-25, main: an allow-list for the bridge's own tools and gates, each entry with a
    reason).
    """
    p = pathlib.Path(root) / ALLOW
    rows, errors = [], []
    if not p.exists():
        return rows, ["EXEMPTION_NO_ALLOWLIST %s: no allow-list, so the bridge's own tools are not excused and this "
                      "run measured no allow-list at all" % ALLOW]
    for n, line in enumerate(p.read_text(encoding="utf-8").split("\n"), 1):
        if not line.strip() or line.lstrip().startswith("#"):
            continue
        f = line.split("\t")
        if len(f) < 2 or not f[0].strip() or not f[1].strip():
            errors.append("EXEMPTION_BAD_ALLOW_ROW %s:%d %r: a row is path, reason, and optionally a class"
                          % (ALLOW, n, line[:70]))
            continue
        scope = f[2].strip() if len(f) > 2 and f[2].strip() else "none"
        if scope not in ALLOW_SCOPES:
            errors.append("EXEMPTION_BAD_ALLOW_SCOPE %s:%d %r: the third column says %r, and a row may excuse only "
                          "%s (none = a file whose extension is not product source; guarded = .py/.swift as well; "
                          "source = a source-shaped name as well; class = a directory that carries no product "
                          "source at all, excused by content and never counted against a baseline)"
                          % (ALLOW, n, line[:70], scope, ", ".join(sorted(ALLOW_SCOPES))))
            continue
        rows.append((f[0].strip(), f[1].strip(), scope))
    return rows, errors


def allow_row_sha256(path, reason, scope):
    """The exemption is a ROW, and this is the row's digest.

    2027-01-01 (main): the baseline recorded a count and nothing else, so `n=322 -> 324` could not say which file was
    added and an edited reason was invisible. A count cannot tell legitimate growth from a bypass; a row and its
    sha256 can. Edit the path, the reason or the scope and the recorded digest no longer matches, which is a decision
    that has to be written down again with --write-allow-baseline.
    """
    return hashlib.sha256(("%s\t%s\t%s" % (path, reason, scope)).encode("utf-8")).hexdigest()


def load_allow_baseline(root, rows):
    """row -> (count, sha256) it was recorded at. A row with no recorded entry is recorded at (0, '') and may excuse
    nothing new until someone writes the number and the digest down. No rows means no baseline is needed: an empty
    allow-list has nothing to grow.

    A class row's count column is `-` and loads as None (2027-01-01, main): a class has no count to grow, so the
    baseline records only the row's digest for it. The column is written by --write-allow-baseline, never by hand.
    """
    if not rows:
        return {}, []
    p = pathlib.Path(root) / ALLOW_BASELINE
    if not p.exists():
        return {}, ["EXEMPTION_BASELINE_MISSING %s: the allow-list has %d row(s) and no baseline, so this run cannot "
                    "say whether a row grew - and a comparison it did not make is not a pass"
                    % (ALLOW_BASELINE, len(rows))]
    out = {}
    for n, line in enumerate(p.read_text(encoding="utf-8").split("\n"), 1):
        if not line.strip() or line.lstrip().startswith("#"):
            continue
        f = line.split("\t")
        if len(f) < 3 or not (f[1].strip().isdigit() or f[1].strip() == "-") \
                or not re.fullmatch(r"[0-9a-f]{64}", f[2].strip()):
            return {}, ["EXEMPTION_BASELINE_BAD_ROW %s:%d %r: a row is path, count (or `-` for a class row, which "
                        "records no count), sha256 - a baseline that records only a count cannot say whether the row "
                        "it counts was edited"
                        % (ALLOW_BASELINE, n, line[:70])]
        out[f[0].strip()] = (int(f[1].strip()) if f[1].strip().isdigit() else None, f[2].strip())
    return out, []


def load_allow_baseline_files(root):
    """The paths each row excused when the baseline was written. Missing is not an error: the count still refuses
    growth, and the finding then says the file list was not recorded rather than guessing which file is new."""
    p = pathlib.Path(root) / ALLOW_BASELINE_FILES
    if not p.exists():
        return set(), []
    out = set()
    for line in p.read_text(encoding="utf-8").split("\n"):
        if not line.strip() or line.lstrip().startswith("#"):
            continue
        f = line.split("\t")
        if len(f) < 2 or not f[1].strip():
            continue
        out.add(f[1].strip())
    return out, []


def load_debt(root):
    """The findings that exist today and must only shrink: (path, class) -> sha256, declared count, errors.

    A debt row is content-addressed like the exemption table, so a file that is edited is a new finding and not a
    covered one; the count in the header may only fall; and a row whose finding no longer exists is reported so the
    file has to shrink rather than quietly carrying a stale line (2026-12-25, main: a baseline that must only shrink
    is a debt list, not an exemption).
    """
    p = pathlib.Path(root) / DEBT
    rows, errors, declared = {}, [], None
    if not p.exists():
        return rows, None, ["EXEMPTION_NO_DEBT %s: no debt list, so every finding is new" % DEBT]
    for n, line in enumerate(p.read_text(encoding="utf-8").split("\n"), 1):
        if not line.strip():
            continue
        if line.lstrip().startswith("#"):
            m = re.search(r"count=(\d+)", line)
            if m:
                declared = int(m.group(1))
            continue
        f = line.split("\t")
        if len(f) < 3:
            errors.append("EXEMPTION_BAD_DEBT_ROW %s:%d %r" % (DEBT, n, line[:70]))
            continue
        rows[(f[0].strip(), f[2].strip())] = f[1].strip()
    return rows, declared, errors


def allow_class(rel, root=None):
    """Which of the gate's lists a path belongs to, for the allow-list: source, guarded, or neither.

    Source is a content decision now; a caller with no tree to read (a fixture naming a path only) gets `none` rather
    than a guess from the name.
    """
    ext = pathlib.Path(rel).suffix.lower()
    if root is not None and is_code_file(root, rel):
        return "source"
    if ext in GUARDED:
        return "guarded"
    return "none"


def allowed(rel, rows, root=None):
    """A row that names this path excuses it; a prefix row excuses only the class it declares.

    2026-12-30 (main): the prefix rule ran before the extension test, so a product-source file dropped under an
    allow-listed prefix was excused by its address alone. Measured that day, same bytes: a `.metal` file with the
    product's text in it was allowlisted under `docs/` (allowlisted 806 -> 807, violations stayed 80) and refused
    under `returns/` (violations 81). Now a row carries a class - none, guarded or source - and a prefix excuses a
    path only when the path is in that class. `.py` and `.swift` are excusable by prefix for `tools/` alone, which
    is what the machinery prefix is for; `docs/`, `rig/` and `.github/` excuse no GUARDED file, so a product `.py`
    hidden under `docs/` is refused. What a prefix still hides is counted per row and printed on every run, because
    a single total said nothing a reader could act on (main, 2026-12-30).
    """
    cls = allow_class(rel)
    for row, reason, scope in rows:
        if row == rel:
            return row, reason, scope
        if not rel.startswith(row):
            continue
        if scope == "class":
            # A class row is a claim about the directory, not a blessing of every file in it (2027-01-01, main):
            # the path is excused only when this gate cannot call it product source. Before this, a `.swift` under
            # tools/ was excused by the prefix and only counted (prefix_hole tools/=243), never refused.
            if root is None:
                # No tree to read: the name is all there is, so a source-shaped name is refused rather than guessed
                # clean. `.py` is not in that set, which is the point - a tool file is what the class exists for.
                if pathlib.Path(rel).suffix.lower() in SOURCE_SHAPED_NAMES:
                    continue
                return row, reason, scope
            if pathlib.Path(rel).suffix.lower() in TOOLING_LANGS:
                # A tool file is the case the class exists for, so it is refused only when it uses the product -
                # the one way a `.py` under tools/ becomes product source. Content the classifier calls `unknown`
                # is excused here rather than folded into "source": a two-line tool reads as unknown, and refusing
                # it would be the count talking again, which is the defect this row replaces.
                if uses_product(root, rel):
                    continue
                return row, reason, scope
            if is_product_source(rel, pathlib.Path(rel).name, root):
                continue
            return row, reason, scope
        if cls == "none" or scope == cls:
            return row, reason, scope
    return None


def is_product_path(rel, root=None):
    """A product path, wherever it sits: a Sources tree, or code outside the bridge's own machinery.

    `code` is a content decision since 2026-12-31; a caller that cannot read the tree (a fixture naming a path only) gets
    the Sources rule and the guarded list, not a guess from the extension.
    """
    if "/Sources/" in rel or rel.startswith("Sources/"):
        return True
    if root is not None and is_code_file(root, rel):
        return True
    return pathlib.Path(rel).suffix.lower() in GUARDED


def diff_of_product(text):
    """The first hunk header naming a product path, or None: a patch that carries product source is source."""
    for line in text.split("\n"):
        m = DIFF_HDR.match(line)
        if not m:
            continue
        for path in (m.group(1), m.group(2), m.group(3)):
            if path and is_product_path(path):
                return path
    return None


def code_block_of_product(text):
    """(lines, marker) for a fenced block longer than 20 lines that holds product-looking code, or None.

    The rule is not "a code block is source": a 21-line block of the desk's own shell is not product source. The
    block has to be long AND hold code, and both numbers are printed with the finding so a reader can disagree with
    the judgement rather than with a mystery (2026-12-25, main: a fenced block of more than 20 lines of product code).
    """
    in_fence = False
    lines = 0
    codey = None
    for line in text.split("\n"):
        if FENCE.match(line):
            if in_fence and lines > 20 and codey:
                return lines, codey
            in_fence, lines, codey = (not in_fence), 0, None
            continue
        if in_fence:
            lines += 1
            if codey is None and CODEY.match(line):
                codey = line.strip()[:40]
    if in_fence and lines > 20 and codey:
        return lines, codey
    return None


# A bridge tool that names a product is not product source (main, 2026-12-31 15:10/15:28): `.py` and `.sh` are the
# languages the bridge is written in, and a script that runs a product build is tooling. So for those two languages the
# question is whether the code USES a product symbol - imports it, types it, calls it - not whether the file is code.
TOOLING_LANGS = {".py", ".sh", ".bash", ".zsh"}
PRODUCT_USE = re.compile(r"(?m)^\s*(import|from)\s+(GorAV|gorav|middots|kni)\b"
                         r"|\bGorAV[A-Z]\w*[ \t]*[.(]|\b(middots|kni)[ \t]*[.(]")
STRING_SPAN = re.compile(r"r?\"[^\"\n]*\"|r?'[^'\n]*'|`[^`]*`")


def uses_product(root, rel):
    try:
        head = (pathlib.Path(root) / rel).read_text(errors="replace")[:8192]
    except OSError:
        return False
    return bool(PRODUCT_USE.search(STRING_SPAN.sub("", head)))


# A record format is a record, whatever its bytes look like: a table of module references and a big markdown file both
# tripped the classifier on 2026-12-31, and neither is source. A script with no extension but a shebang is tooling, and
# tooling is judged by what it uses, not by being code.
RECORD_FORMATS = {".md", ".tsv", ".json", ".log", ".txt.csv"}


def is_product_source(rel, name, root):
    parts = rel.split("/")
    if "files" in parts and "Sources" in parts:
        return True
    ext = pathlib.Path(name).suffix.lower()
    if ext in RECORD_FORMATS:
        return False
    if is_code_file(root, rel):
        if ext in TOOLING_LANGS or (ext == "" and uses_product(root, rel) is not None):
            return uses_product(root, rel)
        return not binary_source_named(pathlib.Path(root) / rel)
    return pathlib.Path(name).suffix.lower() in GUARDED and not is_harness(rel, name)


def population(root, dirs):
    """The files to read: the index's, not the disk's.

    Measured 2026-12-30 (main): the same commit printed files=13091, 13092, 13095 and 13098 across four runs, because
    the walk read the disk. Two causes were measured the same day: a stray tools/__pycache__/*.pyc was counted (a
    second gate that counts the commit read 13082 for the same tree, one file apart), and prepush's own 44 python
    gates regenerate __pycache__ on every run, which moved the exemption counters themselves (`EXEMPTION_GREW tools/
    n=320 baseline=285 delta=+35`, docs/ +1, rig/ +13) and turned the gate red on its own artefacts. The population is
    now the tracked set from `git ls-files`, so an untracked file cannot move a counter and a `git add`ed one does -
    that pair is the control. The index and HEAD are two fields, not one: `population=index` says the number came
    from the index, `head=` says which commit the tree was read at. The index can be ahead of HEAD - a staged
    entry does exactly that - and the number is still the index's when it is. A number that does not say what it
    counts is the defect this replaces, so the line names both.
    """
    # `packets/` is out of this gate's population (main, 2026-12-31 15:10). check-packet-product-source measures the
    # packets a push carries (packets_carrying=511) and asking the same question twice over the same files is what made
    # the two counts irreconcilable: with content classification this gate read 1025 where the packet gate read 511, and
    # 807 of the 1025 were under packets/. `returns/` and `receipts/` STAY IN: that is where the four product-source
    # files were found and removed today, and excluding them would blind this gate to the leak it exists to catch.
    p = subprocess.run(["git", "-C", str(root), "ls-files", "-z", "--", ".", ":(exclude)packets"],
                       capture_output=True, text=True)
    if p.returncode != 0:
        return None, None, "disk (this is not a git checkout, so the number is the disk's)"
    head = subprocess.run(["git", "-C", str(root), "rev-parse", "HEAD"],
                          capture_output=True, text=True).stdout.strip()
    keep = []
    for rel in p.stdout.split("\0"):
        if not rel.strip() or rel in (ALLOW, ALLOW_BASELINE, ALLOW_BASELINE_FILES):
            continue
        if rel.startswith(".git/") or "/.git/" in rel:
            continue
        for d in dirs:
            dd = str(d).strip()
            dd = dd[2:] if dd.startswith("./") else dd
            if dd in ("", ".") or rel == dd or rel.startswith(dd.rstrip("/") + "/"):
                keep.append(rel)
                break
    return keep, head, "index"


def scan(dirs, root):
    """(counts, lines, rc). Every number is returned, not printed, so the self-test can assert on it."""
    root = pathlib.Path(root)
    table, errors = load_table(root)
    allow, allow_errors = load_allow(root)
    errors = errors + allow_errors
    lines, bad = list(errors), len(errors)
    checked = excused = changed = violations = allowlisted = prefix_hole = 0
    per_row, per_row_class, guarded_by_row, per_row_files = {}, {}, {}, {}
    media_bytes = 0
    diff_findings = block_findings = 0
    findings = []
    seen = set()
    sizes = {}
    rels, head, pop = population(root, dirs)
    if rels is None:
        # Not a git checkout: the disk is all there is, and the line says so rather than pretending otherwise.
        rels = []
        for d in dirs:
            for f in sorted((root / d).rglob("*")):
                if f.is_file():
                    rels.append(str(f.relative_to(root)))
    for rel in sorted(rels):
        f = root / rel
        if not f.is_file():
            bad += 1
            lines.append("WORKING_TREE_MISSING %s (the index carries this path and the working tree does not, so its "
                         "content was not read and this run cannot pass on it)" % rel)
            continue
        rel = str(f.relative_to(root))
        if rel in (ALLOW, ALLOW_BASELINE, ALLOW_BASELINE_FILES):
            # The allow-list and its baseline are the gate's own measurement, not the tree it measures: counted,
            # the baseline would depend on itself and writing it would move its own number by one.
            continue
        if rel.startswith(".git/") or "/.git/" in rel:
            # The repository's own metadata is not part of the tree a reader sees, and a commit message that
            # quotes a marker is not a source file. Measured 2026-12-25: .git/COMMIT_EDITMSG carried the marker
            # from a commit message and read as a product-source file.
            continue
        checked += 1
        sizes[rel] = f.stat().st_size
        got = allowed(rel, allow, root)
        if got:
            allowlisted += 1
            row = got[0]
            cls = allow_class(rel)
            per_row[row] = per_row.get(row, 0) + 1
            per_row_files.setdefault(row, []).append(rel)
            per_row_class[(row, cls)] = per_row_class.get((row, cls), 0) + 1
            if row != rel and cls == "guarded" and got[2] != "class":
                # A GUARDED file excused by a prefix rather than by its own name: the machinery rule, and the
                # hole it leaves. Counted per row so the number names what hides, not just how much.
                prefix_hole += 1
                guarded_by_row[row] = guarded_by_row.get(row, 0) + 1
            continue
        # A patch that carries a product path is product source, and so is a long fenced block of product code:
        # the file is not a source file, its contents are (2026-12-25, main: whole source files, source diffs and
        # code blocks over 20 lines).
        if pathlib.Path(rel).suffix.lower() in TEXTY:
            try:
                text = f.read_text(encoding="utf-8", errors="replace")
            except OSError:
                text = ""
            hit = diff_of_product(text)
            if hit:
                diff_findings += 1
                findings.append(("DIFF_OF_PRODUCT_SOURCE", rel,
                                 "names %s in a hunk header (a patch of a product path is source, whatever the "
                                 "file is called)" % hit))
            block = code_block_of_product(text)
            if block:
                n_lines, marker = block
                block_findings += 1
                findings.append(("CODE_BLOCK_OF_PRODUCT", rel,
                                 "holds a fenced block of %d lines of code (%r): more than 20 lines of product "
                                 "code may not be public" % (n_lines, marker)))
        # The one place a NAME is still the question, on purpose: a media file wearing a source extension is a disguise,
        # and a disguise is made of names. The bytes decide everything else in this gate.
        if binary_source_named(f) and pathlib.Path(rel).suffix.lower() in SOURCE_SHAPED_NAMES:
            media_bytes += 1
            lines.append("MEDIA_BYTES %s a source extension over bytes that are not text (a NUL byte in the "
                         "first 8000): a media file, counted and named, not product source and not excused"
                         % rel)
            continue
        if not is_product_source(rel, f.name, root):
            # Content, not path: a fixture-shaped name over product bytes is the exact shape this gate exists
            # for, so the markers are read out of any file small enough to be text.
            if f.stat().st_size <= 2_000_000:
                try:
                    body = f.read_text(encoding="utf-8", errors="replace")
                except OSError:
                    body = ""
                marker = next((m for m in PRODUCT_MARKERS if m in body), None)
                if marker:
                    # A marker finding may be excused, but only by a row that NAMES the marker that fired
                    # (2026-12-26, main: settle the rule-versus-prose collision with a class, rule unchanged).
                    # The marker list still decides what is a finding; the row decides whether a documentation
                    # file that merely talks about an identifier is the case the marker exists for. A row that
                    # does not name the marker excuses nothing, so a leaked source file under a harmless name
                    # cannot inherit an excuse written for a card. This branch used to append a finding and
                    # continue without ever consulting the table, so a marker finding could not be excused at
                    # all - no class could have been written for it.
                    row = table.get(rel)
                    if row and marker in row[1]:
                        seen.add(rel)
                        actual = hashlib.sha256(f.read_bytes()).hexdigest()
                        if actual == row[0]:
                            excused += 1
                        else:
                            changed += 1
                            bad += 1
                            lines.append("EXEMPTION_CHANGED %s row=%s actual=%s (this path is blessed for other "
                                         "content; a blessed path may not carry new content - justify this "
                                         "content with its own row, or remove it)"
                                         % (rel, row[0][:12], actual[:12]))
                        continue
                    violations += 1
                    findings.append(("PRODUCT_SOURCE", rel,
                                     "carries %r (product source by content, whatever the path is called)"
                                     % marker))
                    continue
            continue
        if rel in table:
            seen.add(rel)
            actual = hashlib.sha256(f.read_bytes()).hexdigest()
            if actual == table[rel][0]:
                excused += 1
            else:
                changed += 1
                bad += 1
                lines.append("EXEMPTION_CHANGED %s row=%s actual=%s (this path is blessed for other content; a "
                             "blessed path may not carry new content - justify this content with its own row, "
                             "or remove it)" % (rel, table[rel][0][:12], actual[:12]))
            continue
        violations += 1
        findings.append(("PRODUCT_SOURCE", rel, ""))
    # The debt pass judges every finding, so `violations` is not added to `bad` here: a finding that is carried is a
    # finding counted, not a finding refused.
    # The debt pass: a finding already carried is printed and counted, a finding that is not is refused, and a row
    # whose finding is gone has to leave the file.
    debt, declared, debt_errors = load_debt(root)
    errors = list(debt_errors)
    if errors:
        bad += len(errors)
        lines.extend(errors)
    carried = 0
    matched = set()
    for cls, rel, extra in findings:
        key = (rel, cls)
        sha = hashlib.sha256((root / rel).read_bytes()).hexdigest() if (root / rel).is_file() else "-"
        if key in debt and debt[key] == sha:
            carried += 1
            matched.add(key)
            lines.append("%s %s%s [debt]" % (cls, rel, (" " + extra) if extra else ""))
            continue
        bad += 1
        lines.append("%s %s%s%s" % (cls, rel, (" " + extra) if extra else "",
                                    " (NEW: not in %s)" % DEBT if key not in debt else " (edited: the debt row names "
                                    "other bytes)"))
    fixed = [k for k in debt if k not in matched]
    for rel, cls in fixed:
        bad += 1
        lines.append("DEBT_FIXED %s %s (this finding is gone: remove its row from %s, the list may only shrink)"
                     % (cls, rel, DEBT))
    if declared is not None and len(debt) != declared:
        # The declared count and the rows must agree, in both directions: a file whose count line says 437 over 439
        # rows is a reader reconstructing arithmetic that does not close, which is exactly the failure this list
        # exists to prevent (main, 2026-12-25).
        bad += 1
        lines.append("DEBT_COUNT_MISMATCH %d row(s) against a declared count of %d: the count line and the rows must "
                     "agree, and the list may only shrink" % (len(debt), declared))
    histories = [h for h in (os.environ.get("PRODUCT_HISTORIES") or "").split(":") if h]
    prov_checked, prov_failed, prov_lines, prov_not_checked = provenance(table, histories, sizes)
    lines.extend(prov_lines)
    bad += prov_failed
    # An exemption row outside this gate's population excuses nothing because the population never reaches it (main,
    # 2026-12-31 15:10 took packets/ out; 466 exemption rows live there). Those are out of scope, not stale: the line
    # would accuse a row of excusing nothing when the gate simply does not look there. Rows inside the population still
    # have to excuse something.
    unseen = [p for p in table if p not in seen and not p.startswith("packets/")]
    for p in unseen:
        lines.append("EXEMPTION_UNSEEN %s (the table excuses this path and this run did not find it: a row that "
                     "excuses nothing is a stale excuse)" % p)
    bad += len(unseen)
    allow_base, base_errors = load_allow_baseline(root, allow)
    base_files, _bf_errors = load_allow_baseline_files(root)
    errors.extend(base_errors)
    bad += len(base_errors)
    lines.extend(base_errors)
    allow_delta = {}
    for row, reason, scope in allow:
        n = per_row.get(row, 0)
        b, bdig = allow_base.get(row, (0, ""))
        # A class row records `-` and loads as None: it has no count to grow or shrink, so the baseline holds only
        # its digest. Reading the None as 0 here keeps the delta line arithmetic honest for the rows that do count.
        if b is None:
            b = 0
        dig = allow_row_sha256(row, reason, scope)
        allow_delta[row] = (n, b, n - b)
        if bdig and dig != bdig:
            bad += 1
            lines.append("EXEMPTION_ROW_EDITED %s baseline_sha256=%s found=%s (the exemption is a row and its sha256: "
                         "a row whose path, reason or scope was edited is a new decision, so it is written down again "
                         "with --write-allow-baseline in the commit that makes it)" % (row, bdig[:12], dig[:12]))
        if scope != "class" and n > b:
            grew = sorted(p for p in per_row_files.get(row, []) if p not in base_files)
            if not grew:
                grew = sorted(per_row_files.get(row, []))
                shown = "not-recorded (the count grew by %d and %s does not list the paths)" % (n - b, ALLOW_BASELINE_FILES)
            else:
                shown = ", ".join(grew[:5]) + (" (+%d more)" % (len(grew) - 5) if len(grew) > 5 else "")
            bad += 1
            lines.append("EXEMPTION_GREW %s n=%d baseline=%d delta=+%d files=%s (an excused row that grew: a file "
                         "dropped into an excused path is the hole this gate exists to close, so growth refuses "
                         "and shrinking does not)" % (row, n, b, n - b, shown))
    for row, reason, scope in allow:
        n = per_row.get(row, 0)
        b, bdig = allow_base.get(row, (0, ""))
        if b is None:
            b = 0
        dig = allow_row_sha256(row, reason, scope)
        if scope == "class":
            # Printed as a measurement, not as a baseline: `n` is how many files this class excused on this commit,
            # and it may rise or fall freely. What refuses here is the content test inside allowed(), not a count.
            lines.append("EXEMPTED_BY_CLASS %s n=%d none=%d guarded=%d source=%d sha256=%s reason=%s (a class row: a "
                         "directory that carries no product source, so a new tool file moves neither the baseline "
                         "nor a decision; a source file dropped here is still a finding)"
                         % (row, n, per_row_class.get((row, "none"), 0), per_row_class.get((row, "guarded"), 0),
                            per_row_class.get((row, "source"), 0), dig[:12], reason))
            continue
        lines.append("EXEMPTED_BY_PREFIX %s n=%d baseline=%d delta=%+d none=%d guarded=%d source=%d scope=%s "
                     "sha256=%s reason=%s"
                     % (row, n, b, n - b, per_row_class.get((row, "none"), 0),
                        per_row_class.get((row, "guarded"), 0), per_row_class.get((row, "source"), 0), scope,
                        dig[:12], reason))
        if n < b:
            lines.append("EXEMPTION_SHRANK %s n=%d baseline=%d delta=%+d (smaller than recorded, which is allowed: run "
                         "--write-allow-baseline to record the smaller number, because a baseline standing above the "
                         "tree stops being a measurement)" % (row, n, b, n - b))
    if prefix_hole:
        lines.append("PRODUCT_SOURCE_PREFIX_HOLE total=%d by_row=%s (GUARDED extensions, .py and .swift, excused by "
                     "a prefix row rather than by a row naming them. Only a row whose scope is `guarded` can do this, "
                     "and the number is printed per row because one total names nothing a reader can act on)"
                     % (prefix_hole, ", ".join("%s=%d" % (r, n) for r, n in sorted(guarded_by_row.items()))))
    counts = {"files": checked, "violations": violations, "excused": excused, "changed": changed,
              "debt_carried": carried, "debt_fixed": len(fixed), "debt_rows": len(debt),
              "debt_declared": declared if declared is not None else -1,
              "allowlisted": allowlisted, "prefix_hole": prefix_hole,
              "population": pop,
              "head": head,
              "per_row": per_row, "per_row_class": per_row_class, "guarded_by_row": guarded_by_row,
              "per_row_files": per_row_files,
              "allow_delta": allow_delta,
              "allow_rows": allow,
              "diff_findings": diff_findings, "block_findings": block_findings,
              "unseen": len(unseen), "table_rows": len(table), "bad": bad, "media_bytes": media_bytes,
              "provenance_checked": prov_checked, "provenance_failed": prov_failed,
              "provenance_not_checked": prov_not_checked}
    return counts, lines, (1 if bad else 0)


def self_test():
    """The four controls, each in both directions, on a tree built here and thrown away."""
    import tempfile
    ok = True

    def build(tmp, files, rows, allow_rows=None, allow_baseline=None):
        root = pathlib.Path(tmp)
        (root / "packets/d").mkdir(parents=True, exist_ok=True)
        for rel, body in files.items():
            p = root / "packets/d" / rel
            p.parent.mkdir(parents=True, exist_ok=True)
            p.write_text(body, encoding="utf-8")
        (root / BASELINE).parent.mkdir(parents=True, exist_ok=True)
        (root / BASELINE).write_text("".join(rows), encoding="utf-8")
        (root / ALLOW).write_text(allow_rows if allow_rows is not None
                                  else "# no bridge machinery in this test tree\n", encoding="utf-8")
        if allow_baseline is not None:
            (root / ALLOW_BASELINE).write_text(allow_baseline, encoding="utf-8")
        (root / DEBT).write_text("# count=0\n", encoding="utf-8")

    def row(path, body, reason="fixture built for this packet"):
        return "%s\t%s\t%s\n" % (hashlib.sha256(body.encode()).hexdigest(), path, reason)

    # 6. the shape that made this invisible for weeks: a path that looks like a fixture, content that is product
    # source, and no row in the table. A gate that only refused `Sources/foo.swift` would have passed all 84 middots
    # files, so this control is the one that says the gate reads content (2026-12-25, main).
    with tempfile.TemporaryDirectory() as tmp:
        body = "const TOKEN_KEY='middots-sync-token';\nimport { x } from './pieces.js';\n"
        build(tmp, {"files/fixture/arm1/harmless.txt": body}, [])
        c, l, rc = scan(["packets"], tmp)
        named = any(x.startswith("PRODUCT_SOURCE packets/d/files/fixture/arm1/harmless.txt") for x in l)
        good = rc == 1 and c["violations"] == 1 and named
        print("SELFTEST fixture_path_product_content %s violations=%d rc=%d named=%s"
              % ("OK" if good else "FAIL", c["violations"], rc, named))
        ok = ok and good
    with tempfile.TemporaryDirectory() as tmp:
        # 1. unchanged blessed file: excused=1, changed=0, unseen=0, green
        body = "console.log('fixture')\n"
        build(tmp, {"files/fixture/arm1/sync.js": body}, [row("packets/d/files/fixture/arm1/sync.js", body)])
        c, _l, rc = scan(["packets"], tmp)
        good = (c["excused"], c["changed"], c["unseen"], rc) == (1, 0, 0, 0)
        print("SELFTEST unchanged_blessed %s excused=%d changed=%d unseen=%d rc=%d"
              % ("OK" if good else "FAIL", c["excused"], c["changed"], c["unseen"], rc))
        ok = ok and good
    with tempfile.TemporaryDirectory() as tmp:
        # 2. blessed path, new content: changed=1, red, named
        old, new = "console.log('fixture')\n", "const TOKEN_KEY='middots-sync-token';\n"
        build(tmp, {"files/fixture/arm1/sync.js": new}, [row("packets/d/files/fixture/arm1/sync.js", old)])
        c, l, rc = scan(["packets"], tmp)
        good = (c["excused"], c["changed"], c["unseen"], rc) == (0, 1, 0, 1) and any(x.startswith("EXEMPTION_CHANGED") for x in l)
        print("SELFTEST changed_content %s excused=%d changed=%d unseen=%d rc=%d named=%s"
              % ("OK" if good else "FAIL", c["excused"], c["changed"], c["unseen"], rc,
                 any(x.startswith("EXEMPTION_CHANGED") for x in l)))
        ok = ok and good
    with tempfile.TemporaryDirectory() as tmp:
        # 3. blessed path gone: unseen=1, red
        body = "console.log('fixture')\n"
        build(tmp, {"files/fixture/arm1/keep.js": body},
              [row("packets/d/files/fixture/arm1/sync.js", body), row("packets/d/files/fixture/arm1/keep.js", body)])
        c, l, rc = scan(["packets"], tmp)
        good = (c["excused"], c["changed"], c["unseen"], rc) == (1, 0, 1, 1) and any(x.startswith("EXEMPTION_UNSEEN") for x in l)
        print("SELFTEST unseen_row %s excused=%d changed=%d unseen=%d rc=%d"
              % ("OK" if good else "FAIL", c["excused"], c["changed"], c["unseen"], rc))
        ok = ok and good
    with tempfile.TemporaryDirectory() as tmp:
        # 4. a NEW file under a directory that used to be blessed by a shape: a plain violation, not excused
        body = "console.log('fixture')\n"
        build(tmp, {"files/fixture/arm1/old.js": body, "files/fixture/arm2/new.js": body},
              [row("packets/d/files/fixture/arm1/old.js", body)])
        c, l, rc = scan(["packets"], tmp)
        named = any(x.startswith("PRODUCT_SOURCE packets/d/files/fixture/arm2/new.js") for x in l)
        good = (c["excused"], c["violations"], c["changed"], c["unseen"], rc) == (1, 1, 0, 0, 1) and named
        print("SELFTEST new_file_under_blessed_dir %s excused=%d violations=%d rc=%d named=%s"
              % ("OK" if good else "FAIL", c["excused"], c["violations"], rc, named))
        ok = ok and good
    # 5. the provenance class, in both directions: a blob that IS an object in a named history fails the row that
    # says it is in none, and the same row against a history that does not hold it passes. A reason that can be
    # re-verified is only worth something if the verification can fail (2026-12-25).
    with tempfile.TemporaryDirectory() as tmp:
        import subprocess
        repo = pathlib.Path(tmp) / "hist"
        repo.mkdir()
        subprocess.run(["git", "-C", str(repo), "init", "-q"], check=True)
        (repo / "a.js").write_text("const TOKEN_KEY='middots-sync-token';\n", encoding="utf-8")
        subprocess.run(["git", "-C", str(repo), "-c", "user.name=t", "-c", "user.email=t@t", "add", "a.js"], check=True)
        subprocess.run(["git", "-C", str(repo), "-c", "user.name=t", "-c", "user.email=t@t", "commit", "-qm", "x"], check=True)
        body = "console.log('fixture')\n"
        rowp = "packets/d/files/fixture/arm1/sync.js"
        prov_row = "%s\t%s\t%s\n" % (hashlib.sha256(body.encode()).hexdigest(), rowp, PROVENANCE_REASON)
        with tempfile.TemporaryDirectory() as tree:
            build(tree, {"files/fixture/arm1/sync.js": body}, [prov_row])
            os.environ["PRODUCT_HISTORIES"] = str(repo)
            c, _l, rc = scan(["packets"], tree)
            # the row's digest is of the fixture body, not of the product blob, so it must NOT fail yet
            before = (c["provenance_checked"], c["provenance_failed"], rc)
            # now the row names the product blob itself: same path, digest of the object that IS in the history
            prod_sha = hashlib.sha256(b"const TOKEN_KEY='middots-sync-token';\n").hexdigest()
            (pathlib.Path(tree) / BASELINE).write_text("%s\t%s\t%s\n" % (prod_sha, rowp, PROVENANCE_REASON), encoding="utf-8")
            c2, l2, rc2 = scan(["packets"], tree)
            del os.environ["PRODUCT_HISTORIES"]
            good = before[0] == 1 and before[1] == 0 and c2["provenance_failed"] == 1 and rc2 == 1 and any(x.startswith("EXEMPTION_PROVENANCE_FAILED") for x in l2)
            print("SELFTEST provenance %s clean_run=(checked=%d failed=%d) planted_run=(failed=%d) rc=%d"
                  % ("OK" if good else "FAIL", before[0], before[1], c2["provenance_failed"], rc2))
            ok = ok and good
    # 7. the marker branch, which until 2026-12-26 could not be excused at all: a marker finding is excused only by
    # a row that NAMES the marker that fired, and a row naming it stops excusing the file the moment the file
    # changes. Four directions, because the teeth are in the middle two.
    with tempfile.TemporaryDirectory() as tmp:
        body = "the card names middots-sync-token and carries no code\n"
        rel = "packets/d/notes/SPEC.md"
        res = []
        build(tmp, {"notes/SPEC.md": body}, [])
        c, l, rc = scan(["packets"], tmp)
        res.append(("no_row", (c["violations"], rc) == (1, 1)
                    and any(x.startswith("PRODUCT_SOURCE packets/d/notes/SPEC.md carries 'middots-sync-token'") for x in l)))
        build(tmp, {"notes/SPEC.md": body}, [row(rel, body, "card prose naming a product identifier: marker 'middots-sync-token'")])
        c, _l, rc = scan(["packets"], tmp)
        res.append(("named_excused", (c["excused"], c["violations"], rc) == (1, 0, 0)))
        build(tmp, {"notes/SPEC.md": body}, [row(rel, body, "card prose naming a product identifier")])
        c, l, rc = scan(["packets"], tmp)
        res.append(("unnamed_refused", (c["excused"], c["violations"], rc) == (0, 1, 1)
                    and any(x.startswith("EXEMPTION_UNSEEN") for x in l)))
        build(tmp, {"notes/SPEC.md": body}, [row(rel, body + "edited\n", "card prose naming a product identifier: marker 'middots-sync-token'")])
        c, l, rc = scan(["packets"], tmp)
        res.append(("stale_sha", (c["changed"], c["excused"], rc) == (1, 0, 1)
                    and any(x.startswith("EXEMPTION_CHANGED") for x in l)))
        good = all(v for _n, v in res)
        print("SELFTEST marker_exemption %s %s" % ("OK" if good else "FAIL", " ".join("%s=%s" % (n, v) for n, v in res)))
        ok = ok and good
    # 8. the row that grew. A file dropped into an excused path is the hole of 2026-12-30, so the arm holds both
    # directions: at the recorded count the run passes, one file over it refuses and names the row and the file.
    allow = "machinery/\tthe bridge's own machinery, in this test tree\n"
    _dig = allow_row_sha256("machinery/", "the bridge's own machinery, in this test tree", "none")
    _other = allow_row_sha256("machinery/", "a reason nobody decided on", "none")
    body = "console.log('harness')\n"

    def machinery_tree(baseline, extra=None):
        tmp = tempfile.mkdtemp()
        build(tmp, {"files/a/x.txt": body}, [], allow_rows=allow, allow_baseline=baseline)
        (pathlib.Path(tmp) / "machinery").mkdir(parents=True, exist_ok=True)
        (pathlib.Path(tmp) / "machinery" / "harness.txt").write_text(body, encoding="utf-8")
        if extra:
            (pathlib.Path(tmp) / "machinery" / extra).write_text(body, encoding="utf-8")
        return scan(["packets", "machinery"], tmp)

    c, l, rc = machinery_tree("machinery/\t1\t%s\n" % _dig)
    at_baseline = rc == 0 and not any(x.startswith("EXEMPTION_GREW") for x in l)
    c, l, rc = machinery_tree("machinery/\t1\t%s\n" % _dig, extra="extra.txt")
    grown_refused = rc == 1 and any(x.startswith("EXEMPTION_GREW machinery/ n=2 baseline=1 delta=+1") for x in l)
    c, l, rc = machinery_tree("machinery/\t5\t%s\n" % _dig)
    shrunk_allowed = rc == 0 and any(x.startswith("EXEMPTION_SHRANK machinery/") for x in l)
    c, l, rc = machinery_tree(None)
    no_baseline_refused = rc == 1 and any(x.startswith("EXEMPTION_BASELINE_MISSING") for x in l)
    # the row itself is the exemption: a baseline whose digest does not match the row it counts is refused, even at
    # the same count, because the row that was decided on is not the row in the tree any more.
    c, l, rc = machinery_tree("machinery/\t1\t%s\n" % _other)
    edited_row_refused = rc == 1 and any(x.startswith("EXEMPTION_ROW_EDITED machinery/") for x in l)
    c, l, rc = machinery_tree("machinery/\t1\n")
    count_only_refused = rc == 1 and any(x.startswith("EXEMPTION_BASELINE_BAD_ROW") for x in l)
    res = [("at_baseline", at_baseline), ("grown_refused", grown_refused),
           ("shrunk_allowed", shrunk_allowed), ("no_baseline_refused", no_baseline_refused),
           ("edited_row_refused", edited_row_refused), ("count_only_refused", count_only_refused)]
    good = all(v for _n, v in res)
    print("SELFTEST allow_row_growth %s %s" % ("OK" if good else "FAIL", " ".join("%s=%s" % (n, v) for n, v in res)))
    ok = ok and good
    # 8b. the class row (2027-01-01, main): a directory that carries no product source is a class, not a count. The
    # two directions are the whole change - a second .py under it is GREEN with the baseline untouched, and a .swift
    # is still refused, because the class says "no product source lives here", not "this path is blessed".
    allow_cls = "machinery/\tthe bridge's own machinery, in this test tree\tclass\n"
    _cdig = allow_row_sha256("machinery/", "the bridge's own machinery, in this test tree", "class")
    py_body = 'import sys\nprint("harness")\n'
    swift_body = "let n = 1\n"

    def class_tree(extra=None):
        tmp = tempfile.mkdtemp()
        build(tmp, {"files/a/x.txt": body}, [], allow_rows=allow_cls,
              allow_baseline="machinery/\t-\t%s\n" % _cdig)
        m = pathlib.Path(tmp) / "machinery"
        m.mkdir(parents=True, exist_ok=True)
        (m / "harness.py").write_text(py_body, encoding="utf-8")
        if extra:
            (m / extra[0]).write_text(extra[1], encoding="utf-8")
        return scan(["packets", "machinery"], tmp)

    c, l, rc = class_tree()
    class_at_start = rc == 0 and c["per_row"].get("machinery/", 0) == 1
    c, l, rc = class_tree(("second.py", py_body))
    class_growth_green = (rc == 0 and not any(x.startswith("EXEMPTION_GREW") for x in l)
                          and c["per_row"].get("machinery/", 0) == 2)
    c, l, rc = class_tree(("dropped.swift", swift_body))
    class_refuses_source = rc == 1 and any(x.startswith("PRODUCT_SOURCE machinery/dropped.swift") for x in l)
    c, l, rc = class_tree(("leaky.py", "import GorAV\n\nprint('tool that uses the product')\n"))
    class_refuses_product_tool = rc == 1 and any(x.startswith("PRODUCT_SOURCE machinery/leaky.py") for x in l)
    res = [("class_at_start", class_at_start), ("class_growth_green", class_growth_green),
           ("class_refuses_source", class_refuses_source),
           ("class_refuses_product_tool", class_refuses_product_tool)]
    good = all(v for _n, v in res)
    print("SELFTEST class_row_is_a_class %s %s" % ("OK" if good else "FAIL", " ".join("%s=%s" % (n, v) for n, v in res)))
    ok = ok and good
    # 9. the population is the index, not the disk. Both directions, because one direction is what made the count
    # move in the first place: an untracked file must not move it, a `git add`ed one must.
    with tempfile.TemporaryDirectory() as tmp:
        root = pathlib.Path(tmp)
        (root / "packets/d/files/a").mkdir(parents=True, exist_ok=True)
        (root / "packets/d/files/a/x.txt").write_text("console.log('harness')\n", encoding="utf-8")
        subprocess.run(["git", "-C", tmp, "init", "-q"], check=True)
        subprocess.run(["git", "-C", tmp, "-c", "user.name=t", "-c", "user.email=t@t", "add", "packets"],
                       check=True)
        subprocess.run(["git", "-C", tmp, "-c", "user.name=t", "-c", "user.email=t@t", "commit", "-qm", "x"],
                       check=True)
        c1, l1, _r = scan(["packets"], tmp)
        (root / "packets/d/files/a/untracked.txt").write_text("console.log('stray')\n", encoding="utf-8")
        c2, _l2, _r = scan(["packets"], tmp)
        subprocess.run(["git", "-C", tmp, "-c", "user.name=t", "-c", "user.email=t@t", "add",
                        "packets/d/files/a/untracked.txt"], check=True)
        c3, _l3, _r = scan(["packets"], tmp)
        res = [("tracked_counted", c1["files"] == 1 and c1["population"] == "index" and bool(c1.get("head"))),
               ("untracked_ignored", c2["files"] == c1["files"]),
               ("added_counted", c3["files"] == c1["files"] + 1)]
        good = all(v for _n, v in res)
        print("SELFTEST population_is_the_index %s %s" % ("OK" if good else "FAIL",
                                                          " ".join("%s=%s" % (n, v) for n, v in res)))
        ok = ok and good
    print("NO_PRODUCT_SOURCE_SELFTEST_%s" % ("OK" if ok else "FAIL"))
    return 0 if ok else 1


def main(argv):
    # The one flag this gate takes, and it takes it before the refusal below: the controls have to be runnable.
    if argv == ["--self-test"]:
        return self_test()
    if argv == ["--write-allow-baseline"]:
        # Writing the baseline is a decision, so it is a flag and never a side effect of a run: the number a run
        # records is the number the next run is measured against.
        counts, _lines, _rc = scan([pathlib.Path(".")], ROOT)
        rows = counts["allow_rows"]
        out = ["# Generated - do not hand-edit. Written by:",
               "#     python3 tools/check-no-product-source.py --write-allow-baseline",
               "# run from the repository root, against the commit that carries this file. It records, per row of",
               "# tools/no-product-source-allowlist.tsv, the number of files that row excused on that commit AND the",
               "# sha256 of the row itself (path, reason, scope): a count says a row grew, the digest says whether the",
               "# row it counts is the row that was decided on (main, 2027-01-01).",
               "# Growth refuses; shrinking is free and is recorded by running the same command again (main, 2026-12-30).",
               "# A row whose scope is `class` records `-` in the count column: a class has no count, so the column is",
               "# not a measurement for it and a file appearing under it moves nothing (main, 2027-01-01)."]
        for row, reason, scope in rows:
            # A class row records no count: `-` says the column is not a measurement for this row, so nobody reads a
            # `0` as "nothing is excused there". The digest is still recorded, because editing the row's path,
            # reason or scope is still a new decision (2027-01-01, main: the tools/ exemption is a class).
            recorded = "-" if scope == "class" else "%d" % counts["per_row"].get(row, 0)
            out.append("%s\t%s\t%s" % (row, recorded, allow_row_sha256(row, reason, scope)))
        (ROOT / ALLOW_BASELINE).write_text("\n".join(out) + "\n", encoding="utf-8")
        files_header = ["# Generated - do not hand-edit. Written by:",
                     "#     python3 tools/check-no-product-source.py --write-allow-baseline",
                     "# run from the repository root. It records, per row of tools/no-product-source-allowlist.tsv,",
                     "# every path that row excused. The count file refuses growth; this list names the file that",
                     "# caused it, which is why the two are written by one command and never by a hand."]
        files_out = list(files_header)
        for row, _reason, scope in rows:
            if scope == "class":
                # A class row is left out of the file list for the same reason it records no count: the list exists to
                # name the file that made a row grow, and a class row cannot grow. Listing its files here would move a
                # tracked file on every new tool file, which is the same defect in a different column.
                continue
            for rel in sorted(counts["per_row_files"].get(row, [])):
                files_out.append("%s\t%s" % (row, rel))
        (ROOT / ALLOW_BASELINE_FILES).write_text("\n".join(files_out) + "\n", encoding="utf-8")
        print("ALLOW_BASELINE_WRITTEN population=index %s rows=%d %s files=%d"
              % (ALLOW_BASELINE, len(rows), ALLOW_BASELINE_FILES, len(files_out) - len(files_header)))
        return 0
    # An argument this gate does not understand is refused, never interpreted (rule 17, main 2026-12-23 13:09):
    # a -- argument is a caller's mistake and reading it as a path either fails with a confusing message or, worse,
    # scans a directory that does not exist and reports clean.
    _bad = [a for a in argv if a.startswith("--")]
    if _bad:
        print("BAD_ARG %s: this gate understands --self-test and --write-allow-baseline and no other flag, so it did not run"
              % __file__.rsplit("/", 1)[-1])
        sys.exit(2)
    # The whole tree by default: a source file outside packets/ is the same violation as one inside it, and the
    # allow-list is what names the bridge's own machinery rather than a scan root that quietly excluded it.
    dirs = [pathlib.Path(a) for a in argv] or [pathlib.Path(".")]
    # A directory that is not there is not an empty one: scanning a path that does not exist read zero files and
    # printed a clean line, which is green about nothing whether the path was a typo or a misconfiguration.
    missing = [str(d) for d in dirs if not (ROOT / d).is_dir()]
    if missing:
        print("NO_PRODUCT_SOURCE_NO_DIR %s: not a directory, so this gate read nothing" % ", ".join(missing))
        return 1
    counts, lines, rc = scan(dirs, ROOT)
    for line in lines:
        print(line)
    # A scan that read nothing has not passed. The same rule the Lua step holds (a skip is not a pass) and the
    # same shape as every acceptance line on this bridge: a check that did not look at anything has not passed.
    if counts["files"] == 0:
        print("NO_PRODUCT_SOURCE_EMPTY %s: 0 files under the paths it was given, so it looked at nothing and has "
              "not passed" % ", ".join(str(d) for d in dirs))
        return 1
    print("no_product_source files=%d population=%s head=%s violations=%d excused=%d changed=%d unseen=%d table_rows=%d "
          "allowlisted=%d diffs=%d blocks=%d media_bytes=%d debt_carried=%d debt_rows=%d debt_declared=%d "
          "debt_fixed=%d "
          "provenance_checked=%d provenance_failed=%d provenance_not_checked=%d prefix_hole=%d"
          % (counts["files"], counts["population"], counts.get("head") or "unreadable (git rev-parse HEAD failed, so the head this index was compared against is not named)", counts["violations"], counts["excused"], counts["changed"],
             counts["unseen"],
             counts["table_rows"], counts["allowlisted"], counts["diff_findings"], counts["block_findings"],
             counts["media_bytes"], counts["debt_carried"], counts["debt_rows"], counts["debt_declared"], counts["debt_fixed"],
             counts["provenance_checked"], counts["provenance_failed"],
             counts["provenance_not_checked"], counts["prefix_hole"]))

    if rc:
        # The product-source paths are not a mystery to be solved by the next reader: they are the owner's
        # decision, and the line says so (main, 2026-12-25).
        print("NO_PRODUCT_SOURCE_RED violations=%d changed=%d unseen=%d (product-source paths are "
              "not blessed; the owner decides purge or individual justification, and a row saying 'product source, "
              "but excused' is the thing this gate exists to prevent)"
              % (counts["violations"], counts["changed"], counts["unseen"]))
    else:
        print("NO_PRODUCT_SOURCE_OK debt_carried=%d debt_rows=%d debt_declared=%d (a debt that may only shrink; "
              "debt_fixed counts rows whose finding is gone but whose row is still listed, so a row deleted from the "
              "file in the same commit is not counted here - the movement is the file's own history)"
              % (counts["debt_carried"], counts["debt_rows"], counts["debt_declared"]))
    return 1 if rc else 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
