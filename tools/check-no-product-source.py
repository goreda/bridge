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

and the row excuses that path only while the bytes are the bytes the row names. Three outcomes, all counted on
every run including the green one:

    excused   the path is in the table and its digest is the row's digest
    changed   the path is in the table and its digest is not the row's - RED, named, and the fix is to justify the
              new content with a new row, because a blessed path may not carry new content
    unseen    the table names a path this run did not find - RED, because a row that excuses nothing is a stale
              excuse, and a table nobody re-reads is how an excuse outlives its reason

A product-source path is not in the table at all: blessing it is the failure this replaces, not a special case of
it. Those paths stay red until the owner decides, so the red line says `owner_pending=1` rather than presenting
them as an unexplained failure.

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
import pathlib
import re
import sys

ROOT = pathlib.Path(os.environ.get("CUT_ROOT") or pathlib.Path(__file__).resolve().parent.parent)
# 2026-12-30 (main): .metal joins the list. It is read as text and passed through the same byte rule as the
# others, so a .metal that is not text falls to MEDIA_BYTES rather than counting as source.
SOURCE_EXT = {".mjs", ".js", ".ts", ".tsx", ".lua", ".c", ".h", ".rs", ".metal"}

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
            errors.append("EXEMPTION_BAD_ALLOW_ROW %s:%d %r: a row is prefix, reason" % (ALLOW, n, line[:70]))
            continue
        rows.append((f[0].strip(), f[1].strip()))
    return rows, errors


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


def allowed(rel, rows):
    for prefix, _reason in rows:
        if rel == prefix or rel.startswith(prefix):
            return prefix
    return None


def is_product_path(rel):
    """A product path, wherever it sits: a Sources tree, or a product extension outside the bridge's own machinery."""
    if "/Sources/" in rel or rel.startswith("Sources/"):
        return True
    ext = pathlib.Path(rel).suffix.lower()
    if ext in SOURCE_EXT:
        return True
    return ext in GUARDED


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


def is_product_source(rel, name, root):
    parts = rel.split("/")
    if "files" in parts and "Sources" in parts:
        return True
    ext = pathlib.Path(name).suffix.lower()
    if ext in SOURCE_EXT:
        return not binary_source_named(pathlib.Path(root) / rel)
    return ext in GUARDED and not is_harness(rel, name)


def scan(dirs, root):
    """(counts, lines, rc). Every number is returned, not printed, so the self-test can assert on it."""
    root = pathlib.Path(root)
    table, errors = load_table(root)
    allow, allow_errors = load_allow(root)
    errors = errors + allow_errors
    lines, bad = list(errors), len(errors)
    checked = excused = changed = violations = allowlisted = 0
    media_bytes = 0
    diff_findings = block_findings = 0
    findings = []
    seen = set()
    sizes = {}
    for d in dirs:
        for f in sorted((root / d).rglob("*")):
            if not f.is_file():
                continue
            rel = str(f.relative_to(root))
            if rel.startswith(".git/") or "/.git/" in rel:
                # The repository's own metadata is not part of the tree a reader sees, and a commit message that
                # quotes a marker is not a source file. Measured 2026-12-25: .git/COMMIT_EDITMSG carried the marker
                # from a commit message and read as a product-source file.
                continue
            checked += 1
            sizes[rel] = f.stat().st_size
            if allowed(rel, allow):
                allowlisted += 1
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
            if binary_source_named(f) and pathlib.Path(rel).suffix.lower() in SOURCE_EXT:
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
    unseen = [p for p in table if p not in seen]
    for p in unseen:
        lines.append("EXEMPTION_UNSEEN %s (the table excuses this path and this run did not find it: a row that "
                     "excuses nothing is a stale excuse)" % p)
    bad += len(unseen)
    counts = {"files": checked, "violations": violations, "excused": excused, "changed": changed,
              "debt_carried": carried, "debt_fixed": len(fixed), "debt_rows": len(debt),
              "debt_declared": declared if declared is not None else -1,
              "allowlisted": allowlisted, "diff_findings": diff_findings, "block_findings": block_findings,
              "unseen": len(unseen), "table_rows": len(table), "bad": bad, "media_bytes": media_bytes,
              "provenance_checked": prov_checked, "provenance_failed": prov_failed,
              "provenance_not_checked": prov_not_checked}
    return counts, lines, (1 if bad else 0)


def self_test():
    """The four controls, each in both directions, on a tree built here and thrown away."""
    import tempfile
    ok = True

    def build(tmp, files, rows):
        root = pathlib.Path(tmp)
        (root / "packets/d").mkdir(parents=True, exist_ok=True)
        for rel, body in files.items():
            p = root / "packets/d" / rel
            p.parent.mkdir(parents=True, exist_ok=True)
            p.write_text(body, encoding="utf-8")
        (root / BASELINE).parent.mkdir(parents=True, exist_ok=True)
        (root / BASELINE).write_text("".join(rows), encoding="utf-8")
        (root / ALLOW).write_text("# no bridge machinery in this test tree\n", encoding="utf-8")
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
    print("NO_PRODUCT_SOURCE_SELFTEST_%s" % ("OK" if ok else "FAIL"))
    return 0 if ok else 1


def main(argv):
    # The one flag this gate takes, and it takes it before the refusal below: the controls have to be runnable.
    if argv == ["--self-test"]:
        return self_test()
    # An argument this gate does not understand is refused, never interpreted (rule 17, main 2026-12-23 13:09):
    # a -- argument is a caller's mistake and reading it as a path either fails with a confusing message or, worse,
    # scans a directory that does not exist and reports clean.
    _bad = [a for a in argv if a.startswith("--")]
    if _bad:
        print("BAD_ARG %s: this gate understands --self-test and no other flag, so it did not run"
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
    print("no_product_source files=%d violations=%d excused=%d changed=%d unseen=%d table_rows=%d "
          "allowlisted=%d diffs=%d blocks=%d media_bytes=%d debt_carried=%d debt_rows=%d debt_declared=%d "
          "debt_fixed=%d "
          "provenance_checked=%d provenance_failed=%d provenance_not_checked=%d"
          % (counts["files"], counts["violations"], counts["excused"], counts["changed"], counts["unseen"],
             counts["table_rows"], counts["allowlisted"], counts["diff_findings"], counts["block_findings"],
             counts["media_bytes"], counts["debt_carried"], counts["debt_rows"], counts["debt_declared"], counts["debt_fixed"],
             counts["provenance_checked"], counts["provenance_failed"],
             counts["provenance_not_checked"]))
    if rc:
        # The product-source paths are not a mystery to be solved by the next reader: they are the owner's
        # decision, and the line says so (main, 2026-12-25).
        print("NO_PRODUCT_SOURCE_RED violations=%d changed=%d unseen=%d owner_pending=1 (product-source paths are "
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
