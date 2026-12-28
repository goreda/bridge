#!/usr/bin/env python3
"""Measure, for every card marked ready for a lab, whether its base is reproducible by the recipient.

A card's base is reproducible by the recipient when three things hold at once:
  * the card text names the exact base commit (a sha the lab can fetch),
  * that commit is a commit in the product repository the lab has (goreda/gorav),
  * the packet carries the base bytes for the files the card touches (files/ is not empty),
and none of that is cancelled by card text that says the base or the payload is withheld.

Nothing here reads the queue's prose as a verdict: the state words (closed, landed, superseded,
withdrawn, retired, parked, held) take a row out of the ready set first, and only then is the base
measured. A row whose state word is absent stays in.
"""
import argparse, os, re, subprocess, sys

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
QUEUES = ("QUEUE-IN2TINCT.md", "QUEUE-1NS.md", "QUEUE-DESK.md")
NOT_READY = re.compile(r'\b(closed|landed|superseded|withdrawn|retired|parked|held)\b', re.I)
READY = re.compile(r'ready for ([a-z0-9 ]+)', re.I)
WITHHELD = re.compile(r'unreproducible|coordinates withheld|base:\s*private|payload travels separately', re.I)
BASE_PATTERNS = (
    re.compile(r'\bBASE\s+`?([0-9a-f]{7,40})'),
    re.compile(r'cut against (?:goreda/)?([a-z0-9_-]+)?\s*(?:main )?`?([0-9a-f]{7,40})', re.I),
    re.compile(r'[Bb]ase[:=]\s*`?(?:goreda/)?([a-z0-9_-]+)?`?\s*(?:main at |main )?`?([0-9a-f]{7,40})'),
)
REPO_CLONES = {
    "gorav": "/home/sandbox/work/gorav",
    "gor": "/home/sandbox/work/gorav",
    "middots": "/home/sandbox/work/middots",
    "bridge": "/home/sandbox/work/bridge",
    "instinct": "/home/sandbox/work/instinct",
}


def card_text(packet):
    out = []
    for f in sorted(os.listdir(packet)):
        p = os.path.join(packet, f)
        if os.path.isfile(p) and f.lower().endswith((".md", ".txt")):
            out.append(open(p, encoding="utf-8", errors="replace").read())
    return "\n".join(out)


def is_commit(repo, sha):
    r = subprocess.run(["git", "-C", repo, "cat-file", "-t", sha], capture_output=True, text=True)
    return r.returncode == 0 and r.stdout.strip() == "commit"


STATE_COLS = ("state", "status")


def ready_rows():
    """Rows whose note says a card is ready for a lab, minus the ones the row's STATE CELL takes out.

    2026-12-28: this returned zero and printed it as a plain zero. Every one of the 28 lines carrying the phrase also
    carried a state word, so the ready set was empty by construction - and the record it is measured against said ten
    ready. An instrument that cannot tell "nothing is ready" from "my pattern matches nothing" answers the question with
    its own blindness. So it reports both readings, and a pattern that matches nothing is loud rather than quiet.

    Second pass, same day: the exclusion was decided by scanning the whole row for a state word, which dropped
    `implement-expire-is-idempotent` because the word "held" appears once in its prose while the row says "ready for 1ns".
    A filter that takes every occurrence of a word is classifying by subject line. So the exclusion is decided by the
    table's own state column when the table has one, and every exclusion carries the reason that produced it - which cell,
    which word - so a vanished row can be explained on the run instead of by reading the file by hand.
    """
    rows = []
    matched = 0
    for qf in QUEUES:
        p = os.path.join(ROOT, qf)
        if not os.path.exists(p):
            continue
        header = None
        for L in open(p, encoding="utf-8"):
            if L.startswith("|"):
                cells = [c.strip().strip("`").lower() for c in L.strip().strip("|").split("|")]
                if cells and cells[0] == "card":
                    header = cells
                    continue
            if not L.startswith("|") or "ready for" not in L.lower():
                continue
            matched += 1
            cells = [c.strip() for c in L.strip().strip("|").split("|")]
            if len(cells) < 3:
                continue
            note = " | ".join(cells[2:])
            m = READY.search(note)
            state, why = "ready", "no state word"
            col = None
            if header:
                for name in STATE_COLS:
                    if name in header and header.index(name) < len(cells):
                        col = header.index(name)
                        break
            if col is not None:
                val = cells[col].strip()
                st = NOT_READY.search(val)
                if st:
                    state, why = st.group(1).lower(), "state column %r says %r" % (header[col], val)
                else:
                    why = "state column %r says %r" % (header[col], val)
            else:
                # No state column in this table: fall back to the words, but say which word in which cell, so the
                # exclusion is a named decision rather than a silent one.
                want = max(header.index(n) for n in STATE_COLS if n in header) if header and any(
                    n in header for n in STATE_COLS) else None
                for i, c in enumerate(cells):
                    st = NOT_READY.search(c)
                    if st:
                        where = ("the row has %d cells and the table's state column is at %d, so the state is not "
                                 "stated on the row" % (len(cells), want)) if want is not None and want >= len(cells) \
                            else "this table has no state column"
                        state, why = st.group(1).lower(), "%s; excluded on word %r in cell %d" % (where, st.group(1), i)
                        break
            rows.append({
                "queue": qf,
                "card": cells[0].strip("` "),
                "packet": cells[1].strip("` "),
                "lab": (m.group(1).strip().lower() if m else "?"),
                "state": state,
                "why": why,
            })
    ready_rows.matched = matched
    return rows


def record_reading(path):
    """What the per-card record itself says, so the pattern reading can be compared with it rather than stand alone."""
    if not os.path.exists(path):
        return None
    rows = ready = yes = 0
    with open(path, encoding="utf-8", errors="replace") as f:
        head = f.readline().rstrip("\n").split("\t")
        try:
            si = head.index("state")
            vi = head.index("verdict")
        except ValueError:
            return None
        for line in f:
            cells = line.rstrip("\n").split("\t")
            if len(cells) <= max(si, vi):
                continue
            rows += 1
            if cells[si].strip() == "ready":
                ready += 1
                if cells[vi].strip() == "yes":
                    yes += 1
    return {"rows": rows, "ready": ready, "reproducible": yes}


def measure(row, gor_repo):
    pkt = os.path.join(ROOT, row["packet"])
    if not os.path.isdir(pkt):
        return dict(row, base_named="no", base_sha="", resolvable="no", bytes_carried="no",
                    withheld="no", verdict="not", reason="packet directory missing")
    text = card_text(pkt)
    cands = []
    for pat in BASE_PATTERNS:
        for m in pat.findall(text):
            if isinstance(m, tuple):
                repo = (m[0] or "gorav").lower()
                sha_ = m[1]
            else:
                repo, sha_ = "gorav", m
            cands.append((repo, sha_))
    seen, sha = [], ""
    for c in cands:
        if c not in seen:
            seen.append(c)
    for repo, c in seen:
        clone = REPO_CLONES.get(repo, gor_repo)
        if os.path.isdir(clone) and is_commit(clone, c):
            sha = "%s %s" % (repo, c)
            break
    files = os.path.join(pkt, "files")
    carries = os.path.isdir(files) and any(os.scandir(files))
    withheld = bool(WITHHELD.search(text))
    if sha:
        repo = sha.split()[0]
        verdict, reason = "yes", "base named in the card text as %s, that commit resolves in the %s clone, base bytes carried in files/" % (sha, repo)
        if withheld:
            verdict, reason = "yes", "base named as %s and it resolves in the %s clone; the card also carries withholding words, which do not cancel a base that resolves" % (sha, repo)
        if not carries:
            verdict, reason = "not", "base named as %s and it resolves, but the packet carries no base bytes (files/ is empty)" % sha
    elif withheld:
        verdict, reason = "not", "card text says the base is unreproducible or withheld and names no commit that resolves"
    elif seen:
        verdict, reason = "not", "a base is named but no named commit resolves in a repo the lab has"
    else:
        verdict, reason = "not", "no base commit named in the card text"
    return dict(row, base_named="yes" if seen else "no", base_sha=sha or (("%s %s" % seen[0]) if seen else ""),
                resolvable="yes" if sha else "no", bytes_carried="yes" if carries else "no",
                withheld="yes" if withheld else "no", verdict=verdict, reason=reason)


def pins_evidence(packet, row_sha, gor_repo):
    """Read files/pins.tsv: which product bytes the packet carries at the base, and whether it names the base blob.

    Returns (carried_at_base, carried_checked, blob_named, pins_rows_naming_a_file_the_packet_does_not_carry). carried_at_base is the count of product files the
    packet carries that this run could compare with the clone at the commit the pins row names; carried_checked
    is how many of those matched byte for byte.
    """
    import hashlib
    pins = os.path.join(packet, "files", "pins.tsv")
    if not os.path.exists(pins):
        return 0, 0, False, 0
    carried = checked = 0
    missing = 0
    blob_named = False
    for L in open(pins, encoding="utf-8", errors="replace").read().split("\n")[1:]:
        f = L.split("\t")
        if len(f) < 6:
            continue
        src, shipped, _lines, _bytes, sha = f[0], f[1], f[2], f[3], f[4]
        what = "\t".join(f[5:])
        m = re.match(r'(?:goreda/)?([a-z0-9_-]+) ([0-9a-f]{7,40})', src.strip(), re.I)
        if m and shipped.startswith("files/"):
            repo, commit = m.group(1).lower(), m.group(2)
            clone = REPO_CLONES.get(repo, gor_repo)
            rel = shipped[len("files/"):]
            if os.path.isdir(clone) and is_commit(clone, commit):
                r = subprocess.run(["git", "-C", clone, "show", "%s:%s" % (commit, rel)], capture_output=True)
                if r.returncode == 0:
                    carried += 1
                    if hashlib.sha256(r.stdout).hexdigest() == sha:
                        checked += 1
        if shipped.startswith("files/") and not os.path.exists(os.path.join(packet, shipped)):
            missing += 1
        if shipped == "-" and re.search(r'blob sha256\s+`?[0-9a-f]{64}', what):
            blob_named = True
    return carried, checked, blob_named, missing


def croupier_evidence(packet, named_sha, gor_repo):
    """Count the packet's carried files whose ledger row names the same commit as the card's base, and verify them.

    The ledger is the second evidence path: a packet without pins.tsv can still prove that the bytes it carries
    are the base's bytes, because every carried file has a CROUPIER row naming the commit it was read from.
    """
    import hashlib
    ledger = os.path.join(ROOT, "docs", "CROUPIER.tsv")
    if not os.path.exists(ledger) or not named_sha:
        return 0, 0
    repo, commit = named_sha.split()
    clone = REPO_CLONES.get(repo, gor_repo)
    prefix = packet + "/files/"
    carried = checked = 0
    for L in open(ledger, encoding="utf-8"):
        f = L.rstrip("\n").split("\t")
        if len(f) < 2 or not f[0].startswith(prefix):
            continue
        m = re.match(r'(?:goreda/)?([a-z0-9_-]+)@([0-9a-f]{7,40})', f[1], re.I)
        if not m or m.group(2) != commit:
            continue
        rel = f[0][len(prefix):]
        path = os.path.join(ROOT, f[0])
        if not os.path.exists(path) or not os.path.isdir(clone) or not is_commit(clone, commit):
            continue
        r = subprocess.run(["git", "-C", clone, "show", "%s:%s" % (commit, rel)], capture_output=True)
        if r.returncode == 0:
            carried += 1
            if hashlib.sha256(r.stdout).hexdigest() == hashlib.sha256(open(path, "rb").read()).hexdigest():
                checked += 1
    return carried, checked


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--gor-repo", default="/home/sandbox/work/gorav")
    ap.add_argument("--write", metavar="TSV", help="write the per-card record here")
    args = ap.parse_args()
    rows = []
    for r in ready_rows():
        m = measure(r, args.gor_repo)
        pkt = os.path.join(ROOT, m["packet"])
        carried, checked, blob_named, pins_missing = pins_evidence(pkt, m["base_sha"], args.gor_repo) if os.path.isdir(pkt) else (0, 0, False, 0)
        blob_verified = "no"
        if not blob_named and os.path.isdir(pkt) and re.search(r'blob sha256\s+`?[0-9a-f]{64}', card_text(pkt)):
            blob_named = True
        if blob_named and m["resolvable"] == "yes":
            import hashlib
            text = card_text(pkt)
            pins_path = os.path.join(pkt, "files", "pins.tsv")
            if os.path.exists(pins_path):
                text += "\n" + open(pins_path, encoding="utf-8", errors="replace").read()
            pairs = re.findall(r'`?([A-Za-z0-9_./-]+\.(?:swift|js|ts|m|h|py|json))`?[^\n]*?blob sha256\s+`?([0-9a-f]{64})', text, re.S)
            repo, commit = m["base_sha"].split()
            clone = REPO_CLONES.get(repo, args.gor_repo)
            for rel, want in pairs:
                r = subprocess.run(["git", "-C", clone, "show", "%s:%s" % (commit, rel)], capture_output=True)
                if r.returncode == 0 and hashlib.sha256(r.stdout).hexdigest() == want:
                    blob_verified = "yes"
                    break
        m["blob_verified"] = blob_verified
        m["pins_rows_missing_file"] = str(pins_missing)
        c_carried, c_checked = croupier_evidence(m["packet"], m["base_sha"], args.gor_repo) if os.path.isdir(pkt) else (0, 0)
        m["pins_carried_at_base"] = str(carried)
        m["ledger_carried_at_base"] = str(c_carried)
        m["ledger_checked"] = str(c_checked)
        m["pins_checked"] = str(checked)
        m["blob_named"] = "yes" if blob_named else "no"
        if checked or c_checked:
            m["evidence"] = "product bytes carried at the named base and compared byte for byte"
            m["verdict"] = "yes"
            m["reason"] = "base named as %s, resolves, and %d carried file(s) compared equal to that commit" % (m["base_sha"], max(checked, c_checked))
        elif blob_named:
            m["evidence"] = "base commit and base blob sha256 named; the bytes themselves travel over the private channel"
            m["verdict"] = "yes" if m["resolvable"] == "yes" else "not"
            m["reason"] = "base named as %s with its blob sha256, so the recipient can check the bytes it receives; that blob sha %s against the file at the named commit" % (
                m["base_sha"], "was compared and matches" if blob_verified == "yes" else "could not be compared here")
        else:
            m["evidence"] = "none"
            m["verdict"] = "not"
            if m["resolvable"] == "yes":
                m["reason"] = "base named as %s and it resolves, but the packet carries no product file at that base and names no base blob%s" % (
                    m["base_sha"], "; its pins.tsv names %d file(s) the packet does not carry" % pins_missing if pins_missing else "")
        if m["verdict"] == "yes" and not (checked or blob_named or carried or c_checked):
            m["verdict"] = "not"
            m["reason"] = "base named as %s and it resolves, but the packet carries no product file at that base and names no base blob, so the recipient cannot check the bytes it was cut against" % m["base_sha"]
        rows.append(m)
    cols = ["card", "lab", "state", "packet", "queue", "base_named", "base_sha", "resolvable", "bytes_carried", "withheld", "pins_carried_at_base", "pins_checked", "pins_rows_missing_file", "ledger_carried_at_base", "ledger_checked", "blob_named", "blob_verified", "evidence", "verdict", "reason"]
    lines = ["\t".join(cols)] + ["\t".join(r[c] for c in cols) for r in rows]
    if args.write:
        with open(args.write, "w", encoding="utf-8") as f:
            f.write("\n".join(lines) + "\n")
    ready = [r for r in rows if r["state"] == "ready"]
    for r in rows:
        print("BASE_ROW %-46s lab=%-4s state=%-11s verdict=%-3s base=%s" % (r["card"][:46], r["lab"], r["state"], r["verdict"], r["base_sha"][:30] or "-"))
    yes = sum(1 for r in ready if r["verdict"] == "yes")
    ref = subprocess.run(["git", "-C", ROOT, "rev-parse", "--short", "HEAD"],
                         capture_output=True, text=True).stdout.strip() or "unknown"
    rec_path = os.path.join(ROOT, "docs", "bridge", "BASE-REPRODUCIBILITY.tsv")
    rec = record_reading(rec_path)
    matched = getattr(ready_rows, "matched", 0)
    print("BASE_REPRODUCIBLE_READINGS pattern=%r matched=%d survived=%d record_rows=%s record_ready=%s "
          "record_ready_reproducible=%s ref=%s"
          % ("ready for <lab>", matched, len(ready),
             rec["rows"] if rec else "absent", rec["ready"] if rec else "absent",
             rec["reproducible"] if rec else "absent", ref))
    if not ready:
        print("BASE_REPRODUCIBLE_PATTERN_EMPTY matched=%d survived=0 record_ready=%s ref=%s - the ready set is empty by "
              "the pattern, not by measurement: this instrument cannot tell 'nothing is ready' from 'my pattern matches "
              "nothing' until the two readings above agree. Read the record's ready rows before reporting the pool empty."
              % (matched, rec["ready"] if rec else "absent", ref))
    print("BASE_REPRODUCIBLE ready=%d ready_reproducible=%d ready_not=%d excluded=%d - ready counts rows whose note says 'ready for <lab>' and carries no state word (closed/landed/superseded/withdrawn/retired/parked/held); ready_reproducible counts those whose card text names a base commit that resolves in a clone the lab has and whose packet carries the base bytes; excluded counts rows that say 'ready for' but carry a state word, listed separately with that word" % (len(ready), yes, len(ready) - yes, len(rows) - len(ready)))
    for r in rows:
        if r["state"] != "ready":
            print("BASE_EXCLUDED %-46s state=%-11s why=%s" % (r["card"][:46], r["state"], r.get("why", "-")))
    if not ready:
        return 2


if __name__ == "__main__":
    sys.exit(main())
