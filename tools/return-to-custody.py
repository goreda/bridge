#!/usr/bin/env python3
"""Push a return to goreda/returns-custody, in the round it arrives.

Why this exists (main, 2026-12-31 10:34). The weekly custody check measured 6 returns arriving in the last seven days
and 2 of them in custody. The four that were missing - 1ns-harness-target-list (26 Dec 04:45), in2-7-r2 (26 Dec
04:45), 1ns-280 (30 Dec 09:09), review-port-back-engine-vs-delivery (30 Dec 17:35) - were all one class: the step
EXISTED and WORKED (custody carries 8 commits, every one of them on 24 December 10:23-13:36 +03) and was never
written down, so it stopped when that day's hands moved on. The card that would have written it,
implement-a-return-reaches-custody-on-arrival, was cut on 27 December and never landed.

This is that step. It is a command, and its acceptance criterion is a command:
    bash tools/test-return-to-custody.sh          -> SELFTEST_OK

What it does, in this order:
  1. reads returns/<card>/ in this tree. No directory is a refusal, not a silent success.
  2. takes the lab from the card's DISPATCH row (the most recent row that names one), or --lab.
  3. copies each file in, named <NN>-<YYMMDD>-<HHMMSS>-<num>-<slug>-<sha8>.<ext>, into
     originals/<received_at>-<lab>/ of the custody repository, and appends one CUSTODY.tsv row per file with the
     columns that repository already uses (file, card, lab, bytes, sha256, received_at, status, transition, source).
  4. commits and pushes custody's main, then reads the ref back and prints one line:
     CUSTODY_PUSHED card=<c> files=<n> batch=<dir> commit=<sha> origin=<sha>
     A run whose every file is already recorded prints CUSTODY_ALREADY_HELD and pushes nothing;
     a card that comes back with new files gets new rows and the files it already has are skipped.

Idempotence is by the CUSTODY.tsv row, not by the file name: a return that is already recorded is not recorded twice,
and a file whose bytes changed is a new row rather than an overwrite (the digest is in the name and in the row).

The token is read from the vault entry the other push paths use; it is never printed. Nothing in this tool writes to
the public tree.
"""
import argparse
import hashlib
import os
import pathlib
import re
import shutil
import subprocess
import sys
import tempfile
import time

import clearance_state as cs  # tools/ is the script directory

ROOT = pathlib.Path(__file__).resolve().parent.parent
TOKEN = pathlib.Path(os.path.expanduser("~/.vault/github-goreda-pat-instinct-workers-classic-repo-no-expiratio-bc119e/password"))
DEFAULT_URL = "https://github.com/goreda/returns-custody"
HEADER = "file\tcard\tlab\tbytes\tsha256\treceived_at\tstatus\ttransition\tsource\n"


def token():
    if os.environ.get("CUSTODY_TOKEN"):
        return os.environ["CUSTODY_TOKEN"].strip()
    if TOKEN.exists():
        return TOKEN.read_text().strip()
    return ""


def git(args, cwd, check=False):
    r = subprocess.run(["git"] + args, cwd=str(cwd), capture_output=True, text=True)
    if check and r.returncode != 0:
        raise SystemExit("CUSTODY_GIT_FAILED %s: %s" % (" ".join(args), (r.stderr or r.stdout).strip()[:200]))
    return r


def dispatch_row(card):
    """The card's most recent DISPATCH row that names a lab, as a dict."""
    path = ROOT / "docs" / "DISPATCH.tsv"
    rows = path.read_text(encoding="utf-8").split("\n")
    header = rows[0].split("\t")
    best = None
    for line in rows[1:]:
        f = line.split("\t")
        if len(f) < len(header) or f[0] != card:
            continue
        d = dict(zip(header, f))
        if d.get("lab"):
            best = d
    return best or {}


def card_number(card):
    m = re.match(r"^(?:1ns|in2)-(\d+)(?:-|$)", card)
    return m.group(1) if m else card


def arrival(card):
    """The commit time the card's returns/ directory was first added - the arrival this tree can show."""
    r = git(["log", "--diff-filter=A", "--format=%cI", "--", "returns/%s" % card], ROOT)
    lines = [l for l in (r.stdout or "").split("\n") if l.strip()]
    # the OLDEST addition is the arrival; git prints newest first
    return (lines[-1].strip()[:19] if lines else "") or time.strftime("%Y-%m-%dT%H:%M:%S")


def held(rows_text, card):
    """The file names already recorded for this card, from a CUSTODY.tsv body."""
    out = []
    for line in rows_text.split("\n")[1:]:
        f = line.split("\t")
        if len(f) > 1 and f[1] == card:
            out.append(f[0])
    return out


def held_digests(rows_text, card):
    """The sha256 values already recorded for this card, from a CUSTODY.tsv body.

    Idempotence is by the ROW, not by the card: a card that came back once can come back again with more
    files (a tar first, fixtures later), and each new file is a new row. Measured 2027-01-02: the tool
    refused a card's second batch with CUSTODY_ALREADY_HELD while its own docstring said a file whose bytes
    are new is a new row - the card was the population and the row was the fact.
    """
    out = set()
    for line in rows_text.split("\n")[1:]:
        f = line.split("\t")
        if len(f) > 4 and f[1] == card:
            out.add(f[4])
    return out


def set_returned_at(card, stamp, dispatch_path, note):
    """Write returned_at on the card's most recent DISPATCH row. The one place the weekly count reads."""
    # A RUN AGAINST A FIXTURE MUST NOT EDIT THE REAL LEDGER (found the hard way on 2026-12-31: a self-test arm that
    # pushed into a fixture custody repository also wrote returned_at into docs/DISPATCH.tsv, because the ledger
    # defaulted to the real one). The workdir names a fixture, so the ledger must be named too.
    if not dispatch_path and os.environ.get("CUSTODY_FIXTURE"):
        print("DISPATCH_NOT_WRITTEN a fixture run must name its ledger with --dispatch, so the real one is untouched")
        return 2
    path = pathlib.Path(dispatch_path) if dispatch_path else (ROOT / "docs" / "DISPATCH.tsv")
    lines = path.read_text(encoding="utf-8").split("\n")
    original = list(lines)
    header = lines[0].split("\t")
    if "returned_at" not in header:
        print("DISPATCH_NO_COLUMN %s carries no returned_at column, so the arrival cannot be written" % path)
        return 2
    col = header.index("returned_at")
    target = None
    for n, line in enumerate(lines):
        f = line.split("\t")
        if len(f) > col and f[0] == card:
            target = n
    if target is None:
        print("DISPATCH_NO_ROW card=%s - no row to carry the arrival, and a return with no row is a finding rather "
              "than a silent success" % card)
        return 2
    f = lines[target].split("\t")
    if f[col].strip():
        print("DISPATCH_RETURNED_AT_ALREADY card=%s returned_at=%s - the arrival is already recorded and this run does "
              "not overwrite it" % (card, f[col]))
        return 0
    f[col] = stamp
    lines[target] = "\t".join(f)
    # The row about to move may carry a legacy cell: normalize it here, or move its binding, so the column gate
    # does not redden a returned_at write for a reason that has nothing to do with the arrival.
    lines, legacy = cs.carry_legacy(original, lines)
    path.write_text("\n".join(lines), encoding="utf-8")
    print(cs.legacy_report("RETURN_WRITE", legacy))
    print("DISPATCH_RETURNED_AT card=%s returned_at=%s row=%d note=%s" % (card, stamp, target + 1, note))
    return 0


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--card", required=True)
    ap.add_argument("--dir", help="the return as it actually arrived: a directory of files, with or without RECEIPT.txt "
                                  "(default: returns/<card> in this tree)")
    ap.add_argument("--record-only", action="store_true",
                    help="write returned_at on the DISPATCH row and push nothing: the documented manual path for a "
                         "return that was stored by hand")
    ap.add_argument("--held-at", help="with --record-only, where the return is held (printed in the row's note)")
    ap.add_argument("--dispatch", help="the DISPATCH file to write returned_at into (the self-test points this at a "
                                       "fixture, so a test can never edit the real ledger)")
    ap.add_argument("--lab")
    ap.add_argument("--received-at", help="YYYY-MM-DD; defaults to the day this runs")
    ap.add_argument("--returned-at", help="the arrival timestamp written to DISPATCH.returned_at; defaults to now")
    ap.add_argument("--custody-url", default=os.environ.get("CUSTODY_URL") or DEFAULT_URL)
    ap.add_argument("--workdir", help="push into this local custody clone instead of cloning the URL (the self-test)")
    ap.add_argument("--dry-run", action="store_true")
    a = ap.parse_args()

    # THE SHAPE THAT ACTUALLY ARRIVES (main, 2026-12-31 10:53): a return can land as a directory of files with a
    # RECEIPT.txt, handed over rather than written into returns/<card>. On 2026-12-31 the lab desk stored one that way
    # by hand and said so, and a column only the script could write would have counted that return as never arrived.
    # So there are two written paths and both set returned_at: this tool (--card with or without --dir) and
    # --record-only for a return already held somewhere this tool cannot push from.
    # THE SHAPE THAT ACTUALLY ARRIVES (main, 2026-12-31 10:53): a return can land as a directory of files with a
    # RECEIPT.txt, handed over rather than written into returns/<card>. On 2026-12-31 the lab desk stored one that way by
    # hand and said so, and a column only this script could write would have counted that return as never arrived. So
    # there are two written paths and both set returned_at: this tool (--card with or without --dir) and --record-only
    # for a return already held somewhere this tool cannot push from. --record-only needs no source directory, which is
    # the whole point of it.
    if a.record_only:
        stamp = a.returned_at or time.strftime("%Y-%m-%dT%H:%M:%S%z")
        where = a.held_at or a.dir or "not named"
        rc = set_returned_at(a.card, stamp, a.dispatch, "held at %s, recorded by tools/return-to-custody.py --record-only"
                             % where)
        if rc == 0:
            print("RETURN_RECORDED card=%s returned_at=%s held_at=%s - the manual path: nothing was pushed and the "
                  "arrival is on the ledger row" % (a.card, stamp, where))
        return rc


    card = a.card
    src = pathlib.Path(a.dir).resolve() if a.dir else (ROOT / "returns" / card)
    if not src.is_dir():
        print("CUSTODY_NO_RETURN card=%s path=%s - there is no return directory to push, and a step that reports "
              "success over nothing is the defect this tool exists to close" % (card, src))
        return 2
    files = sorted(p for p in src.rglob("*") if p.is_file())
    if not files:
        print("CUSTODY_NO_RETURN card=%s path=returns/%s files=0 - the directory is empty" % (card, card))
        return 2

    row = dispatch_row(card)
    lab = a.lab or row.get("lab")
    if not lab:
        print("CUSTODY_NO_LAB card=%s - no DISPATCH row names a lab and --lab was not given, so the batch cannot be "
              "named" % card)
        return 2
    received = a.received_at or time.strftime("%Y-%m-%d")
    batch = "originals/%s-%s" % (received, lab)
    num = card_number(card)
    slug = re.sub(r"[^a-z0-9]+", "-", card.lower()).strip("-")[:48]

    if a.workdir:
        os.environ["CUSTODY_FIXTURE"] = "1"
    work = pathlib.Path(a.workdir) if a.workdir else pathlib.Path(tempfile.mkdtemp(prefix="custody-"))
    cleanup = None if a.workdir else work
    url = a.custody_url
    tok = "" if a.workdir else token()
    if not a.workdir:
        if not tok:
            print("CUSTODY_NO_TOKEN - the vault entry this tool reads is absent, so nothing was pushed")
            return 2
        url = url.replace("https://", "https://%s@" % tok, 1)
    if not (work / ".git").exists():
        r = git(["clone", "-q", url, str(work)], work.parent)
        if r.returncode != 0:
            print("CUSTODY_CLONE_FAILED %s: %s" % (a.custody_url, (r.stderr or r.stdout).strip()[:200]))
            return 2
    git(["fetch", "-q", "origin", "main"], work)
    git(["checkout", "-q", "main"], work)
    git(["reset", "-q", "--hard", "origin/main"], work)

    tsv = work / batch / "CUSTODY.tsv"
    body = tsv.read_text(encoding="utf-8") if tsv.exists() else HEADER
    already = held(body, card)
    held_sha = held_digests(body, card)
    incoming = [(p, p.read_bytes()) for p in files]
    incoming_sha = {hashlib.sha256(d).hexdigest() for _p, d in incoming}
    if already and incoming_sha <= held_sha:
        print("CUSTODY_ALREADY_HELD card=%s files=%d batch=%s first=%s - every file this run carries is already "
              "recorded for this card (rows=%d), so nothing was copied and nothing was pushed"
              % (card, len(incoming), batch, already[0], len(already)))
        return 0
    if already:
        print("CUSTODY_NEW_FILES card=%s rows=%d new=%d - the card is already recorded and %d of this run's %d files "
              "are new, so only the new ones are written"
              % (card, len(already), len(incoming_sha - held_sha), len(incoming_sha - held_sha), len(incoming)))

    stamp = arrival(card).replace("-", "").replace(":", "").replace("T", "")[2:12]
    (work / batch).mkdir(parents=True, exist_ok=True)
    rows = []
    seq = len([l for l in body.split("\n")[1:] if l.strip()])
    for p, data in incoming:
        digest = hashlib.sha256(data).hexdigest()
        if digest in held_sha:
            print("CUSTODY_SKIP_HELD card=%s file=%s sha256=%s - this row is already recorded, so it is not written "
                  "twice" % (card, p.name, digest))
            continue
        ext = "".join(p.suffixes) or ""
        # a card with no lab number would otherwise carry its own name twice in the file name
        head = slug if num == slug else "%s-%s" % (num, slug)
        name = "%02d-%s-%s-%s%s" % (seq, stamp, head, digest[:8], ext)
        (work / batch / name).write_bytes(data)
        rows.append("%s\t%s\t%s\t%d\t%s\t%s\tpresent\t-\treturn-to-custody.py, pushed on arrival from returns/%s"
                    % (name, card, lab, len(data), digest, received, card))
        seq += 1
    tsv.write_text(body.rstrip("\n") + "\n" + "\n".join(rows) + "\n", encoding="utf-8")
    # The receipt format is defined here so a hand-stored return and a tool-stored one read the same: a header line
    # naming the card, the lab and the arrival, then one `file<TAB>bytes<TAB>sha256` line per file.
    receipt = ["card\t%s" % card, "lab\t%s" % lab, "received_at\t%s" % received, "batch\t%s" % batch,
               "file\tbytes\tsha256"]
    for r in rows:
        f = r.split("\t")
        receipt.append("%s\t%s\t%s" % (f[0], f[3], f[4]))
    # A second batch for the same card must not overwrite the receipt of the first: the receipt is the record of
    # everything in this batch directory, and the tool may be run more than once for one card.
    rc_path = work / batch / "RECEIPT.txt"
    if rc_path.exists() and rows:
        prior = [l for l in rc_path.read_text(encoding="utf-8").split("\n") if l.strip()]
        receipt = prior[:5] + prior[5:] + receipt[5:]
    rc_path.write_text("\n".join(receipt) + "\n", encoding="utf-8")
    if a.dry_run:
        print("CUSTODY_DRY_RUN card=%s files=%d batch=%s names=%s" % (card, len(rows), batch,
                                                                     ",".join(r.split("\t")[0] for r in rows)))
        return 0
    git(["add", "-A"], work)
    c = git(["-c", "user.name=Instinct Agent", "-c", "user.email=agent@instinct.local", "commit", "-q", "-m",
             "custody: %s\n\nPushed on arrival by tools/return-to-custody.py from returns/%s, %d file(s).\n"
             % (card, card, len(rows))], work)
    if c.returncode != 0:
        print("CUSTODY_COMMIT_FAILED %s" % (c.stderr or c.stdout).strip()[:200])
        return 2
    p = git(["push", "-q", "origin", "HEAD:main"], work)
    if p.returncode != 0:
        print("CUSTODY_PUSH_FAILED %s" % (p.stderr or p.stdout).strip()[:200])
        return 2
    commit = git(["rev-parse", "HEAD"], work).stdout.strip()
    back = git(["ls-remote", "origin", "refs/heads/main"], work).stdout.split("\t")[0].strip()
    print("CUSTODY_PUSHED card=%s files=%d batch=%s commit=%s origin=%s" % (card, len(rows), batch, commit[:12], back[:12]))
    # The arrival is written where the weekly count reads it, and only after the push landed: a row that says a return
    # arrived while the bytes are still in one box is the failure this whole path exists to stop.
    stamp = a.returned_at or time.strftime("%Y-%m-%dT%H:%M:%S%z")
    ledger_rc = set_returned_at(card, stamp, a.dispatch,
                                "pushed to %s as %s, commit %s" % (batch, rows[0].split("\t")[0], commit[:12]))
    if cleanup:
        shutil.rmtree(cleanup, ignore_errors=True)
    # The push landed; a ledger that could not be written is still a failure of the step, and it exits non-zero so a
    # caller cannot read "pushed" as "recorded".
    return ledger_rc


if __name__ == "__main__":
    sys.exit(main())
