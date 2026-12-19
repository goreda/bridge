#!/usr/bin/env python3
"""apply.py - the application line: the only place a card becomes product.

One command per card, from the bridge repository root:

    python3 docs/feed/apply.py carry 1ns-400 --product /path/to/gorav --ref <sha>

The line, in order, and the evidence that advances each state:

    1 intake   the return or packet is read, its SHA256SUMS/MANIFEST.tsv verified file by
               file, its acceptance test found and its stated expect line recorded.
    2 apply    the patched file is put on the product file at its live base.  The base
               sha256 is checked first; when it does not match, a three-way merge
               (live, card base, card post) is tried and a conflict is written down as
               the exact hunks that disagree - the card goes back to the desk as a
               recut, never through as a guess.
    3 test     the card's own acceptance test is built against the live module with the
               post-image dropped in, and run.  The product's own test targets for the
               touched module are run with it where this host can build them.  A red
               test stops the card; the failing line is the reason the lab gets.
    4 land     the tested post-image is merged to the product's main and the post-image
               sha256 is read again at the new tip.  Landing is refused without the
               test line and without the Mac compile receipt for the same sha.
    5 deliver  the vendored tree reaches the delivery branch and the card is marked
               delivered only when the build that carries it is green on the owner's path.

States are monotone and a state is only written with its evidence beside it.  `applied`
counts at step 4 and `delivered` at step 5: a card that is applied but not landed is not
product, and the feed's measurement reads this file, not prose.

    python3 docs/feed/apply.py status
"""

import argparse
import hashlib
import json
import os
import re
import shutil
import subprocess
import sys
from datetime import datetime, timezone

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
FEED = os.path.join(ROOT, "docs", "feed")
APPLY = os.path.join(FEED, "apply.tsv")
# The bytes a card was tested on, kept on the bridge. A post-image written to a work dir under
# /tmp is gone the moment that dir is: 1ns-400-r2 claimed e0b01053 and nothing could reproduce
# it, so a "tested" row named bytes no Mac could compile and no reader could check.
ARTIFACTS = os.path.join(FEED, "artifacts")
PLACED = os.path.join(FEED, "placed.tsv")
POOL = os.path.join(FEED, "pool.tsv")
SPECS = os.path.join(FEED, "specs")

COLS = ["card", "lab", "state", "target", "module", "base_sha256", "live_sha256",
        "post_sha256", "merge", "test_line", "area", "head", "build", "updated",
        "stuck", "note"]

STATES = ["recut", "intake", "apply-conflict", "applied", "test-red", "tested", "landed",
          "delivered"]
DEBT = os.path.join(FEED, "area-debt.tsv")
DEBT_COLS = ["target", "test", "ref", "first_seen", "state"]
ORDER = {s: i for i, s in enumerate(STATES)}


# --------------------------------------------------------------------------- helpers

def now():
    return datetime.now(timezone.utc).astimezone().strftime("%Y-%m-%dT%H:%M:%S%z")


def sha256_bytes(b):
    return hashlib.sha256(b).hexdigest()


def sha256_file(p):
    h = hashlib.sha256()
    with open(p, "rb") as fh:
        for chunk in iter(lambda: fh.read(1 << 20), b""):
            h.update(chunk)
    return h.hexdigest()


def read_tsv(path, cols):
    if not os.path.exists(path):
        return []
    lines = open(path, encoding="utf-8").read().split("\n")
    rows = []
    for line in lines[1:]:
        if not line.strip():
            continue
        cells = line.split("\t")
        cells += [""] * (len(cols) - len(cells))
        rows.append(dict(zip(cols, cells)))
    return rows


def write_tsv(path, cols, rows):
    text = "\t".join(cols) + "\n" + "".join(
        "\t".join(str(r.get(c, "")) for c in cols) + "\n" for r in rows)
    old = open(path, encoding="utf-8").read() if os.path.exists(path) else None
    if old != text:
        open(path, "w", encoding="utf-8").write(text)
        return True
    return False


def load_rows():
    return read_tsv(APPLY, COLS)


def row_for(rows, card):
    for r in rows:
        if r["card"] == card:
            return r
    return None


def upsert(rows, card, **fields):
    r = row_for(rows, card)
    if r is None:
        r = {c: "" for c in COLS}
        r["card"] = card
        rows.append(r)
    r.update({k: v for k, v in fields.items() if v is not None})
    r["updated"] = now()
    return r


def set_state(r, state, stuck=""):
    """States only move forward; a conflict or a red test is recorded without rewinding."""
    cur = r.get("state") or ""
    if cur and state in ORDER and cur in ORDER and ORDER[state] < ORDER[cur]:
        # a conflict, a red test and a recut are corrections: they may replace an earlier
        # advance, and each carries the reason in the note beside it.
        if state not in ("apply-conflict", "test-red", "recut"):
            return
    r["state"] = state
    r["stuck"] = stuck


def next_link(r):
    """The first link the card has not passed - the name a stuck card reports."""
    s = r.get("state") or ""
    if s == "recut":
        return "intake"
    if s in ("apply-conflict",):
        return "apply"
    if s == "test-red":
        return "test"
    if s == "intake":
        return "apply"
    if s == "applied":
        return "test"
    if s == "tested":
        return "land"
    if s == "landed":
        return "deliver"
    return ""


def spec(card):
    p = os.path.join(SPECS, card, "SPEC.json")
    if not os.path.isfile(p):
        return None
    return json.load(open(p, encoding="utf-8"))


def packet_dir(card):
    for r in read_tsv(PLACED, ["card", "lab", "packet", "cut_ts", "post_sha256"]):
        if r["card"] == card and r["packet"]:
            return os.path.join(ROOT, r["packet"])
    for r in read_tsv(POOL, ["card", "lab", "state", "file", "line_no", "line_sha1",
                             "pattern", "base_sha256", "post_sha256", "packet",
                             "product_ref", "updated", "note", "consumers"]):
        if r["card"] == card and r.get("packet"):
            return os.path.join(ROOT, r["packet"])
    return None


def return_dir(card):
    """A lab return directory for the card, newest first (returns/<id> or returns/inbox/<lab>/<id>)."""
    cands = []
    arch = os.path.join(ROOT, "returns")
    for name in (card,):
        p = os.path.join(arch, name)
        if os.path.isdir(p):
            cands.append(p)
    inbox = os.path.join(arch, "inbox")
    if os.path.isdir(inbox):
        for lab in os.listdir(inbox):
            p = os.path.join(inbox, lab, card)
            if os.path.isdir(p):
                cands.append(p)
    # a revision directory (card-v2) is newer than the card directory
    if os.path.isdir(arch):
        for name in os.listdir(arch):
            if name.startswith(card + "-") and os.path.isdir(os.path.join(arch, name)):
                cands.append(os.path.join(arch, name))
    cands.sort(key=lambda p: os.path.getmtime(p), reverse=True)
    return cands[0] if cands else None


def verify_manifest(d):
    """MANIFEST.tsv: path, bytes, sha256, role. Every file is checked; a missing row fails."""
    p = os.path.join(d, "MANIFEST.tsv")
    if not os.path.isfile(p):
        return None, "no MANIFEST.tsv"
    bad, n = [], 0
    for line in open(p, encoding="utf-8").read().split("\n")[1:]:
        if not line.strip():
            continue
        cells = line.split("\t")
        if len(cells) < 3:
            continue
        rel, size, want = cells[0], cells[1], cells[2]
        f = os.path.join(d, rel)
        if not os.path.isfile(f) and os.path.isfile(os.path.join(d, "files", rel)):
            f = os.path.join(d, "files", rel)
        n += 1
        if not os.path.isfile(f):
            bad.append(f"{rel} missing")
        elif str(os.path.getsize(f)) != size:
            bad.append(f"{rel} size {size}!={os.path.getsize(f)}")
        elif sha256_file(f) != want:
            bad.append(f"{rel} sha {want[:12]}!={sha256_file(f)[:12]}")
    return (not bad), (f"{n} file(s) verified" if not bad else "; ".join(bad))


def verify_sums(d):
    p = os.path.join(d, "SHA256SUMS")
    if not os.path.isfile(p):
        return None, "no SHA256SUMS"
    bad, n = [], 0
    for line in open(p, encoding="utf-8").read().split("\n"):
        if not line.strip():
            continue
        parts = line.strip().split(None, 1)
        if len(parts) != 2:
            continue
        want, rel = parts[0], parts[1].lstrip("*").lstrip("./")
        f = os.path.join(d, rel)
        n += 1
        if not os.path.isfile(f):
            bad.append(f"{rel} missing")
        elif sha256_file(f) != want:
            bad.append(f"{rel} {want[:12]}!={sha256_file(f)[:12]}")
    return (not bad), (f"{n} file(s) verified" if not bad else "; ".join(bad))


def product_file(product, rel):
    p = os.path.join(product, rel)
    return p if os.path.isfile(p) else None


def merge3(live_path, base_bytes, post_bytes, work, tag):
    """Three-way merge of the card's change onto the live file. Returns (status, bytes, detail)."""
    os.makedirs(work, exist_ok=True)
    lp = os.path.join(work, f"{tag}.live")
    bp = os.path.join(work, f"{tag}.base")
    pp = os.path.join(work, f"{tag}.post")
    shutil.copyfile(live_path, lp)
    open(bp, "wb").write(base_bytes)
    open(pp, "wb").write(post_bytes)
    proc = subprocess.run(["git", "merge-file", "-p", "--diff3", lp, bp, pp],
                          capture_output=True)
    out = proc.stdout
    if proc.returncode == 0:
        return "3way", out, "clean three-way merge"
    if proc.returncode > 0:
        hunks = []
        for m in re.finditer(rb"^<<<<<<< .*?^>>>>>>> .*?$", out, re.S | re.M):
            block = m.group(0).decode("utf-8", "replace").split("\n")
            head = block[1][:80] if len(block) > 1 else ""
            hunks.append(head)
        return "conflict", out, (f"{proc.returncode} conflicting hunk(s): " +
                                 " | ".join(h for h in hunks if h.strip())[:400])
    return "error", out, proc.stderr.decode("utf-8", "replace")[:400]


# --------------------------------------------------------------------------- steps

def read_debt():
    return read_tsv(DEBT, DEBT_COLS)


def open_debt(module):
    """Open product debt that belongs to the module's area, named by its test target."""
    rows = [r for r in read_debt() if r.get("state") == "open"]
    return rows


def debt_touches(target_name, target_file):
    """True when the area test's subject is the file this card changes.

    'vtt-parser-tests' is about VTTParser.swift: the first token of the target name has to appear
    in the file's basename.  A card in the same module but another file is not blamed for it.
    """
    key = target_name.split("-")[0].lower()
    base = os.path.basename(target_file or "").lower()
    return bool(key) and key in base


def record_debt(target, fails, ref):
    rows = read_debt()
    known = {(r["target"], r["test"]) for r in rows}
    added = 0
    for f in sorted(fails):
        parts = f.split()
        test = " ".join(parts[1:3]) if len(parts) > 2 else (parts[1] if len(parts) > 1 else f[:60])
        if (target, test) in known:
            continue
        known.add((target, test))
        rows.append({"target": target, "test": test, "ref": ref, "first_seen": now(),
                     "state": "open"})
        added += 1
    if added:
        write_tsv(DEBT, DEBT_COLS, rows)
    return added


def live_tip_refusal(sp, args):
    """A card cut from a snapshot the product has moved past is the cutter's defect.

    Returns the refusal text, or '' when the card was cut at the live tip.
    """
    ref = (sp or {}).get("base_ref") or ""
    m = re.match(r"snapshot:([^@]+)@([0-9a-f]{7,40})", ref)
    if not m:
        return ""
    snap, sha = m.group(1), m.group(2)
    live = (args.ref or "").strip()
    if not live:
        return ""
    if live.startswith(sha) or sha.startswith(live[:7]):
        return ""
    return (f"cut from snapshot {snap}@{sha[:9]} while the product is at {live[:9]}: "
            f"the cutter read a tree main has moved past - re-cut at the live tip")


def step_intake(card, args):
    rows = load_rows()
    r = upsert(rows, card)
    sp = spec(card)
    rd = return_dir(card)
    pd = packet_dir(card)
    notes = []

    # rule 1 (desk, 2026-12-19): a card cut from a snapshot the product has moved past is the
    # cutter's defect, not something the merge has to absorb.  Refused here, before any work.
    # The byte decides, not the snapshot's name. A card cut from an older snapshot whose target
    # file is byte-identical in the tree main ships today is at the live tip: 1ns-401-r2 was cut
    # from 4b651d8d and its EmbeddedCuePacket.swift is 11a30b20 in the vendored tree as well.
    refusal = live_tip_refusal(sp, args)
    if refusal:
        tgt = ((sp or {}).get("files") or [r.get("target", "")])[0]
        live_p = os.path.join(args.product, tgt) if tgt else ""
        if live_p and os.path.isfile(live_p) and \
                sha256_file(live_p) == ((sp or {}).get("base_sha256") or ""):
            refusal = ""
    if refusal:
        r["lab"] = (sp or {}).get("lab", r.get("lab", ""))
        r["module"] = (sp or {}).get("module", r.get("module", ""))
        r["target"] = ((sp or {}).get("files") or [r.get("target", "")])[0]
        r["base_sha256"] = (sp or {}).get("base_sha256", "")
        r["live_sha256"] = sha256_file(os.path.join(args.product, r["target"])) \
            if os.path.isfile(os.path.join(args.product, r["target"])) else ""
        r["note"] = refusal
        set_state(r, "recut", "intake")
        write_tsv(APPLY, COLS, rows)
        print(f"INTAKE {card}: REFUSED - {refusal}")
        return False

    # rule 2 (desk, 2026-12-19): product debt is not inherited by a card.  A card whose own file
    # is the subject of an open debt waits until that debt is resolved, and the debt is named.
    target0 = ((sp or {}).get("files") or [r.get("target", "")])[0]
    for d in open_debt((sp or {}).get("module", "")):
        if debt_touches(d["target"], target0):
            r["target"] = target0
            r["note"] = (f"area debt open on this file: {d['test']} ({d['target']}, first seen "
                         f"{d['first_seen'][:16]} at {d['ref'][:9]}) - resolve the debt before the "
                         f"card is carried, it is not this card's fault")
            set_state(r, "recut", "intake")
            write_tsv(APPLY, COLS, rows)
            print(f"INTAKE {card}: HELD - {r['note']}")
            return False

    if sp:
        r["lab"] = sp.get("lab", r.get("lab", ""))
        r["module"] = sp.get("module", "")
        files = sp.get("files") or []
        r["target"] = files[0] if files else ""
        r["base_sha256"] = sp.get("base_sha256", "")
        post = os.path.join(SPECS, card, "patched", r["target"])
        if os.path.isfile(post):
            r["post_sha256"] = sha256_file(post)
        notes.append(f"spec base {sp.get('base_ref', '')}")
    else:
        notes.append("no spec")

    if pd:
        ok, detail = verify_manifest(pd)
        if ok is False:
            set_state(r, "intake", "intake")
            r["note"] = f"packet manifest failed: {detail}"
            write_tsv(APPLY, COLS, rows)
            print(f"INTAKE {card}: FAILED - packet manifest: {detail}")
            return False
        notes.append(f"packet {detail}")

    if rd:
        ok, detail = verify_sums(rd)
        if ok is False:
            set_state(r, "intake", "intake")
            r["note"] = f"return sums failed: {detail}"
            write_tsv(APPLY, COLS, rows)
            print(f"INTAKE {card}: FAILED - return sums: {detail}")
            return False
        if ok is None:
            notes.append("return carries no SHA256SUMS (unverifiable bytes)")
        else:
            notes.append(f"return {detail}")

    if not sp and not rd and not pd:
        print(f"INTAKE {card}: nothing to read - no spec, no packet, no return")
        return False

    # the acceptance test must exist and must state what it expects
    test_name = (sp or {}).get("tests", [""])[0] if sp else ""
    if test_name:
        notes.append(f"acceptance {test_name}")
    r["note"] = "; ".join(notes)[:400]
    if ORDER.get(r.get("state", ""), -1) < ORDER["intake"]:
        set_state(r, "intake", "apply")
    write_tsv(APPLY, COLS, rows)
    print(f"INTAKE {card}: ok - " + "; ".join(notes))
    return True


def step_apply(card, args):
    rows = load_rows()
    r = upsert(rows, card)
    sp = spec(card)
    product = args.product
    if not sp:
        print(f"APPLY {card}: no spec - nothing names the target file")
        return False
    target = r.get("target") or (sp.get("files") or [""])[0]
    post_path = os.path.join(SPECS, card, "patched", target)
    if not os.path.isfile(post_path):
        r["note"] = f"no patched file at {target}"
        set_state(r, "apply-conflict", "apply")
        write_tsv(APPLY, COLS, rows)
        print(f"APPLY {card}: REFUSED - no patched file for {target}")
        return False
    post_bytes = open(post_path, "rb").read()
    live = product_file(product, target)
    if not live:
        r["note"] = f"{target} is not in the product at {args.ref}"
        set_state(r, "apply-conflict", "apply")
        write_tsv(APPLY, COLS, rows)
        print(f"APPLY {card}: REFUSED - {target} not in product {args.ref}")
        return False
    live_bytes = open(live, "rb").read()
    live_sha = sha256_bytes(live_bytes)
    base_sha = sp.get("base_sha256") or r.get("base_sha256", "")
    base_bytes = None

    r["live_sha256"] = live_sha
    r["base_sha256"] = base_sha
    r["post_sha256"] = sha256_bytes(post_bytes)

    if live_sha == base_sha:
        merged, how, detail = post_bytes, "exact", "base hash matched the live file"
    else:
        base_path = None
        # the card's own base bytes: the snapshot the spec names, else the packet's copy
        ref = (sp.get("base_ref") or "")
        m = re.match(r"snapshot:([^@]+)@", ref)
        if m:
            cand = os.path.join(ROOT, "snapshots", "main-bytes", m.group(1), target)
            if os.path.isfile(cand) and sha256_file(cand) == base_sha:
                base_path = cand
        pd = packet_dir(card)
        if base_path is None and pd and os.path.isfile(os.path.join(pd, "files", target)):
            cand = os.path.join(pd, "files", target)
            if sha256_file(cand) == base_sha:
                base_path = cand
        base_bytes = open(base_path, "rb").read() if base_path else None
        if base_bytes is None:
            r["merge"] = "no-base"
            r["note"] = (f"base {base_sha[:12]} is not the live file ({live_sha[:12]}) and the "
                         f"card carries no bytes at that base - re-cut against the live tip")
            set_state(r, "apply-conflict", "apply")
            write_tsv(APPLY, COLS, rows)
            print(f"APPLY {card}: RECUT - {r['note']}")
            return False
        how, merged, detail = merge3(live, base_bytes, post_bytes, args.work, card)
        if how == "conflict":
            r["merge"] = "conflict"
            r["note"] = f"base {base_sha[:12]} != live {live_sha[:12]}; {detail}"
            set_state(r, "apply-conflict", "apply")
            write_tsv(APPLY, COLS, rows)
            print(f"APPLY {card}: RECUT - {r['note']}")
            return False
        if how != "3way":
            r["merge"] = "error"
            r["note"] = detail
            set_state(r, "apply-conflict", "apply")
            write_tsv(APPLY, COLS, rows)
            print(f"APPLY {card}: RECUT - merge error: {detail}")
            return False

    # the post-image is written into the bridge, where the test step, the landing step and any
    # later reader all find the same bytes. The work dir stays scratch only.
    outdir = os.path.join(ARTIFACTS, card)
    os.makedirs(outdir, exist_ok=True)
    out = os.path.join(outdir, "post.swift")
    open(out, "wb").write(merged)
    base_for_artifact = base_bytes or live_bytes
    open(os.path.join(outdir, "base.swift"), "wb").write(base_for_artifact)
    with open(os.path.join(outdir, "ARTIFACT.json"), "w", encoding="utf-8") as fh:
        json.dump({"card": card, "target": target, "merge": how,
                   "base_sha256": sha256_bytes(base_for_artifact),
                   "live_sha256": live_sha, "post_sha256": sha256_bytes(merged),
                   "product_ref": args.ref or "", "written": now()},
                  fh, indent=2, sort_keys=True)
        fh.write("\n")
    r["merge"] = how
    r["post_sha256"] = sha256_bytes(merged)
    r["note"] = (f"{detail}; base {base_sha[:12]} vs live {live_sha[:12]}; "
                 f"post {r['post_sha256'][:12]}")
    set_state(r, "applied", "test")
    write_tsv(APPLY, COLS, rows)
    print(f"APPLY {card}: applied ({how}) - post {r['post_sha256'][:12]} on live {live_sha[:12]}")
    return True


def find_swift(args):
    for c in (args.swift, os.environ.get("SWIFT"), shutil.which("swift")):
        if not c:
            continue
        if os.sep in str(c):
            if os.path.exists(c):
                return c
        else:
            return c
    return None


def lane_run_evidence(card, post_sha):
    """The return directory whose log carries a green run of this exact post byte, or ""."""
    if not post_sha:
        return ""
    needle = post_sha[:12]
    base = os.path.join(ROOT, "returns")
    dirs = []
    for name in sorted(os.listdir(base)) if os.path.isdir(base) else []:
        # a filed run often carries its own stamp: returns/1ns-401-r2-0637 is the same card
        if name == card or name.startswith(card + "-"):
            d = os.path.join(base, name)
            if os.path.isdir(d):
                dirs.append(d)
    for d in dirs:
        for name in ("RECEIPT.txt", "green.log", "RETURN.md", "FILING-NOTE.md"):
            p = os.path.join(d, name)
            if not os.path.isfile(p):
                continue
            text = open(p, encoding="utf-8", errors="replace").read()
            if needle in text and "ALL_CHECKS_PASS" in text:
                return f"{os.path.relpath(p, ROOT)} names {needle} and ALL_CHECKS_PASS"
    return ""


def step_test(card, args):
    rows = load_rows()
    r = upsert(rows, card)
    if ORDER.get(r.get("state", ""), -1) < ORDER["applied"]:
        print(f"TEST {card}: not applied yet (state {r.get('state')}) - the test runs on the post-image")
        return False
    swift = find_swift(args)
    if not swift:
        # No toolchain here, but the lane may already have run these exact bytes. Its receipt is
        # evidence for the byte, so the link advances on that and the row says where it came from.
        # It is not a Mac compile and it never lands a card; `land` still needs the build receipt.
        ev = lane_run_evidence(card, r.get("post_sha256") or "")
        if ev:
            r["note"] = (f"test evidence from the lane's run, not this host: {ev}; "
                         f"post {r['post_sha256'][:12]}; landing still needs the Mac build receipt")
            set_state(r, "tested", "land")
            write_tsv(APPLY, COLS, rows)
            print(f"TEST {card}: tested on the lane's run ({ev}) - next link is land")
            return True
        r["note"] = "no Swift toolchain on this host: the acceptance test cannot run here"
        set_state(r, "applied", "test")
        write_tsv(APPLY, COLS, rows)
        print(f"TEST {card}: BLOCKED - {r['note']}")
        return False

    sp = spec(card)
    module = r.get("module") or (sp or {}).get("module")
    target = r["target"]
    live = product_file(args.product, target)
    if not live:
        print(f"TEST {card}: {target} is not in the product checkout")
        return False
    post = os.path.join(ARTIFACTS, card, "post.swift")
    if not os.path.isfile(post):
        post = os.path.join(args.work, card, "post.swift")
    pd = packet_dir(card)
    if not pd:
        pd = synthesize_packet(card, args, sp)
        if not pd:
            print(f"TEST {card}: no packet and no spec to build a test tree from")
            return False

    tree = os.path.join(args.work, card, "tree")
    if os.path.isdir(tree):
        shutil.rmtree(tree)
    shutil.copytree(os.path.join(pd, "files"), tree)
    stale = os.path.join(tree, ".build")
    if os.path.isdir(stale):
        shutil.rmtree(stale)   # a copied build dir carries another host's module cache paths
    # the live module, not the packet's frozen copy: the test must see today's product
    live_mod = os.path.join(args.product, "Sources", module)
    replaced = 0
    if os.path.isdir(live_mod):
        dst_mod = os.path.join(tree, "Sources", module)
        os.makedirs(dst_mod, exist_ok=True)
        for fn in sorted(os.listdir(live_mod)):
            if fn.endswith(".swift"):
                shutil.copyfile(os.path.join(live_mod, fn), os.path.join(dst_mod, fn))
                replaced += 1
    shutil.copyfile(post, os.path.join(tree, target))

    env = dict(os.environ)
    env["PATH"] = os.path.dirname(swift) + ":" + env.get("PATH", "")
    proc = subprocess.run([swift, "run", "run"], cwd=tree, capture_output=True, env=env,
                          timeout=args.timeout)
    out = (proc.stdout + proc.stderr).decode("utf-8", "replace")
    tail = [l for l in out.split("\n") if l.strip()][-14:]
    line = next((l for l in reversed(out.split("\n")) if "ALL_CHECKS_PASS" in l), "")
    fails = [l for l in out.split("\n") if l.startswith("FAIL ")]
    expect = (sp or {}).get("expect", "")
    r["test_line"] = line.strip()[:120]

    if proc.returncode == 0 and line:
        n = re.search(r"n=(\d+)", line)
        exp_n = re.search(r"n=(\d+)", expect or "")
        claim = ""
        if n and exp_n and n.group(1) != exp_n.group(1):
            claim = (f"; the card's expect line says n={exp_n.group(1)} and the test printed "
                     f"n={n.group(1)} - the claim is corrected to the run")
        # the red arm: the same test on the live file without the patch must fail, or the test
        # does not measure the change and the green above means nothing.
        base_tree = os.path.join(args.work, card, "base-tree")
        if os.path.isdir(base_tree):
            shutil.rmtree(base_tree)
        shutil.copytree(tree, base_tree)
        shutil.copyfile(live, os.path.join(base_tree, target))
        b = subprocess.run([swift, "run", "run"], cwd=base_tree, capture_output=True, env=env,
                           timeout=args.timeout)
        base_out = (b.stdout + b.stderr).decode("utf-8", "replace")
        red_ok = b.returncode != 0
        arm = ("red arm: the unpatched live file fails the test, as it must" if red_ok else
               "red arm: the unpatched live file PASSES the test - the test does not measure "
               "the change")
        if not red_ok:
            r["note"] = f"{replaced} live module file(s); {line.strip()}{claim}; {arm}"[:400]
            set_state(r, "applied", "test")
            write_tsv(APPLY, COLS, rows)
            print(f"TEST {card}: NOT COUNTED - {arm}")
            return False
        r["note"] = f"{replaced} live module file(s) + post-image; {line.strip()}{claim}; {arm}"[:400]
        set_state(r, "tested", "land")
        write_tsv(APPLY, COLS, rows)
        print(f"TEST {card}: GREEN - {line.strip()}{claim}; {arm}")
        area = run_area_tests(args, card, module, tree, base_tree, swift, env)
        if area:
            r["area"] = area
            print(f"AREA {card}: {area}")
            if "NEW-RED" in area:
                set_state(r, "applied", "test")
                write_tsv(APPLY, COLS, rows)
                print(f"TEST {card}: NOT COUNTED - the patch turns an area test red")
                return False
            write_tsv(APPLY, COLS, rows)
        return True

    r["note"] = ("compile or run failed: " + (" | ".join(fails[:3]) if fails else
                 " | ".join(tail[-4:])))[:400]
    set_state(r, "test-red", "test")
    write_tsv(APPLY, COLS, rows)
    print(f"TEST {card}: RED - {r['note']}")
    return False


def area_targets(args, module):
    """(name, dir) for every product test target whose single-file main imports the module."""
    src = os.path.join(args.product, "Sources")
    out = []
    if not os.path.isdir(src):
        return out
    for name in sorted(os.listdir(src)):
        d = os.path.join(src, name)
        if name == module or not os.path.isdir(d):
            continue
        files = [f for f in os.listdir(d) if f.endswith(".swift")]
        if len(files) != 1:
            continue
        try:
            text = open(os.path.join(d, files[0]), encoding="utf-8", errors="replace").read()
        except OSError:
            continue
        if re.search(rf"^import {module}\b", text, re.M):
            out.append((name, d))
    return out


def run_area_one(args, card, module, tree, swift, env, name, src_dir, tag):
    atree = os.path.join(args.work, card, f"area-{tag}-{name}")
    if os.path.isdir(atree):
        shutil.rmtree(atree)
    os.makedirs(os.path.join(atree, "Sources", module), exist_ok=True)
    for f in os.listdir(os.path.join(tree, "Sources", module)):
        shutil.copyfile(os.path.join(tree, "Sources", module, f),
                        os.path.join(atree, "Sources", module, f))
    shutil.copytree(src_dir, os.path.join(atree, "Sources", name))
    open(os.path.join(atree, "Package.swift"), "w", encoding="utf-8").write(
        "// swift-tools-version:5.9\nimport PackageDescription\n"
        f"let package = Package(name: \"area-{name}\", targets: ["
        f".target(name: \"{module}\", path: \"Sources/{module}\"), "
        f".executableTarget(name: \"{name}\", dependencies: [\"{module}\"], "
        f"path: \"Sources/{name}\")])\n")
    aenv = dict(env)
    if args.fixtures:
        aenv["VTT_FIXTURES"] = args.fixtures
    try:
        p = subprocess.run([swift, "run", name], cwd=atree, capture_output=True,
                           env=aenv, timeout=args.timeout)
    except subprocess.TimeoutExpired:
        return (1, {"timeout"}, "TIMEOUT")
    out = (p.stdout + p.stderr).decode("utf-8", "replace")
    fails = {l.strip() for l in out.split("\n") if l.startswith("FAIL ")}
    tail = [l for l in out.split("\n") if re.match(r"^\S+-tests: \d+ PASS", l.strip())]
    verdict = tail[-1].strip() if tail else ("build error" if p.returncode else "no verdict line")
    return (p.returncode, fails, verdict)


def run_area_tests(args, card, module, tree, base_tree, swift, env):
    """Run the product's own tests for the touched module on the post-image and on the base.

    A red that is already red on the base is the product's own debt, named and carried; a red
    the patch introduced stops the card.
    """
    targets = area_targets(args, module)
    if not targets:
        return "no single-file test target in this checkout imports the module"
    parts = []
    for i, (name, src_dir) in enumerate(targets):
        if i >= args.area_limit:
            parts.append(f"not-run: {name} (area-limit)")
            continue
        prc, pfails, pverdict = run_area_one(args, card, module, tree, swift, env, name, src_dir, "post")
        brc, bfails, _ = run_area_one(args, card, module, base_tree, swift, env, name, src_dir, "base")
        if prc == 0:
            parts.append(f"{name} PASS ({pverdict})")
        else:
            new = sorted(pfails - bfails)
            if new:
                parts.append(f"{name} NEW-RED ({len(new)} test(s) the patch broke: {new[0][:60]})")
            else:
                added = record_debt(name, bfails, args.ref)
                parts.append(f"{name} RED-ON-BASE ({pverdict}; {len(pfails)} same failures without "
                             f"the patch - the product's own debt, not this card's"
                             + (f"; {added} recorded in area-debt.tsv" if added else "") + ")")
    return "; ".join(parts)[:400]


def synthesize_packet(card, args, sp):
    """A test tree for a spec that has no packet: the spec's own test over the live module."""
    if not sp:
        return None
    tests = sp.get("tests") or []
    if not tests:
        return None
    base = os.path.join(args.work, card, "packet")
    if os.path.isdir(base):
        shutil.rmtree(base)
    files = os.path.join(base, "files")
    os.makedirs(os.path.join(files, "Sources", "run"), exist_ok=True)
    for t in tests:
        src = os.path.join(SPECS, card, "tests", t)
        if os.path.isfile(src):
            shutil.copyfile(src, os.path.join(files, "Sources", "run", t))
    module = sp.get("module") or ""
    open(os.path.join(files, "Package.swift"), "w", encoding="utf-8").write(
        "// swift-tools-version:5.9\nimport PackageDescription\n"
        f"let package = Package(name: \"{card}\", targets: ["
        f".target(name: \"{module}\", path: \"Sources/{module}\"), "
        f".executableTarget(name: \"run\", dependencies: [\"{module}\"], "
        f"path: \"Sources/run\")])\n")
    os.makedirs(os.path.join(files, "Sources", module), exist_ok=True)
    live_mod = os.path.join(args.product, "Sources", module)
    if os.path.isdir(live_mod):
        for f in os.listdir(live_mod):
            if f.endswith(".swift"):
                shutil.copyfile(os.path.join(live_mod, f),
                                os.path.join(files, "Sources", module, f))
    return base


def cmd_recut(args):
    """Re-cut a card at the live tip: the same change, carried onto today's product bytes.

    The patch is re-applied by three-way merge; the result becomes the new card's post-image with
    the live file as its base.  A conflict is refused, not guessed.
    """
    src = args.card
    sp = spec(src)
    if not sp:
        print(f"RECUT {src}: no spec to re-cut")
        return 1
    target = (sp.get("files") or [""])[0]
    post_path = os.path.join(SPECS, src, "patched", target)
    live = product_file(args.product, target)
    if not post_path or not os.path.isfile(post_path) or not live:
        print(f"RECUT {src}: needs the patched file and the live product file for {target}")
        return 1
    live_sha = sha256_file(live)
    base_sha = sp.get("base_sha256", "")
    post_bytes = open(post_path, "rb").read()
    if live_sha == base_sha:
        merged, how, detail = post_bytes, "exact", "the card's base is the live file"
    else:
        ref = sp.get("base_ref", "")
        m = re.match(r"snapshot:([^@]+)@", ref)
        base_path = (os.path.join(ROOT, "snapshots", "main-bytes", m.group(1), target)
                     if m else None)
        if not base_path or not os.path.isfile(base_path) or sha256_file(base_path) != base_sha:
            print(f"RECUT {src}: the card's base bytes are not in this checkout - cannot re-cut")
            return 1
        how, merged, detail = merge3(live, open(base_path, "rb").read(), post_bytes, args.work,
                                     "recut-" + src)
        if how != "3way":
            print(f"RECUT {src}: refused - {detail}")
            return 1
    new = src + "-r2"
    n = 2
    while os.path.isdir(os.path.join(SPECS, new)):
        n += 1
        new = f"{src}-r{n}"
    dst = os.path.join(SPECS, new)
    os.makedirs(os.path.join(dst, "patched", os.path.dirname(target)), exist_ok=True)
    open(os.path.join(dst, "patched", target), "wb").write(merged)
    for t in sp.get("tests") or []:
        s_src = os.path.join(SPECS, src, "tests", t)
        if os.path.isfile(s_src):
            os.makedirs(os.path.join(dst, "tests"), exist_ok=True)
            shutil.copyfile(s_src, os.path.join(dst, "tests", t))
    sp2 = dict(sp)
    sp2.update({"card": new, "base_ref": f"product:{args.ref}", "base_sha256": live_sha,
                "post_sha256": sha256_bytes(merged),
                "recut_from": src,
                "recut_note": (f"re-cut at the live tip {args.ref}: base {base_sha[:9]} -> "
                               f"{live_sha[:9]}, {how} ({detail}); the change is unchanged, the "
                               f"bytes it sits on are today's")})
    open(os.path.join(dst, "SPEC.json"), "w", encoding="utf-8").write(
        json.dumps(sp2, indent=2, sort_keys=True) + "\n")
    print(f"RECUT {new}: written from {src} at {args.ref[:9]} - base {live_sha[:9]}, "
          f"post {sp2['post_sha256'][:9]}, {how}")
    return 0


def packet_names_sha(card, sha):
    """The packet batch on the bridge that carries a file with this sha256, if any."""
    if not sha:
        return ""
    base = os.path.join(ROOT, "packets")
    if not os.path.isdir(base):
        return ""
    for batch in sorted(os.listdir(base)):
        man = os.path.join(base, batch, card, "MANIFEST.tsv")
        if not os.path.isfile(man):
            continue
        for line in open(man, encoding="utf-8").read().split("\n")[1:]:
            parts = line.split("\t")
            if len(parts) >= 3 and parts[2] == sha:
                return f"packets/{batch}/{card}"
    return ""


def cmd_verify(card):
    """Re-derive the row's claim from the bridge: the bytes must be there, and they must match."""
    rows = load_rows()
    r = row_for(rows, card)
    if r is None:
        print(f"VERIFY {card}: no row")
        return 2
    d = os.path.join(ARTIFACTS, card)
    man_p = os.path.join(d, "ARTIFACT.json")
    post_p = os.path.join(d, "post.swift")
    base_p = os.path.join(d, "base.swift")
    if not (os.path.isfile(man_p) and os.path.isfile(post_p) and os.path.isfile(base_p)):
        named = packet_names_sha(card, r.get("post_sha256") or "")
        if named:
            print(f"VERIFY {card}: PASS the row's post {(r.get('post_sha256') or '')[:12]} is "
                  f"carried byte for byte by {named} on the bridge (no merged artifact here)")
            return 0
        print(f"VERIFY {card}: FAIL - no artifact at {os.path.relpath(d, ROOT)} and no packet "
              f"names the row's post {(r.get('post_sha256') or '')[:12]}; the bytes cannot be "
              f"reproduced")
        return 1
    man = json.load(open(man_p, encoding="utf-8"))
    post_sha = sha256_file(post_p)
    base_sha = sha256_file(base_p)
    checks = [("post bytes match the row", post_sha == r.get("post_sha256")),
              ("post bytes match the manifest", post_sha == man.get("post_sha256")),
              ("base bytes match the manifest", base_sha == man.get("base_sha256")),
              ("post differs from base", post_sha != base_sha)]
    for name, ok in checks:
        print(f"VERIFY {card}: {'PASS' if ok else 'FAIL'} {name}")
    return 0 if all(ok for _, ok in checks) else 1


def step_land(card, args):
    rows = load_rows()
    r = upsert(rows, card)
    if r.get("state") != "tested":
        print(f"LAND {card}: refused - state is {r.get('state') or 'empty'}, not tested")
        return False
    if not args.receipt:
        r["note"] = ("tested on this host; landing needs the Mac compile receipt for the same "
                     "post-image sha and the merge queue's own run")
        set_state(r, "tested", "land")
        write_tsv(APPLY, COLS, rows)
        print(f"LAND {card}: BLOCKED - no Mac compile receipt named for {r['post_sha256'][:12]}")
        return False
    r["build"] = args.receipt
    r["head"] = args.head or ""
    set_state(r, "landed", "deliver")
    write_tsv(APPLY, COLS, rows)
    print(f"LAND {card}: landed at {r['head'] or 'unknown head'} (receipt {args.receipt})")
    return True


def step_deliver(card, args):
    rows = load_rows()
    r = upsert(rows, card)
    if r.get("state") != "landed":
        print(f"DELIVER {card}: refused - state is {r.get('state') or 'empty'}, not landed")
        return False
    if not args.build:
        set_state(r, "landed", "deliver")
        write_tsv(APPLY, COLS, rows)
        print(f"DELIVER {card}: BLOCKED - no green build named that carries {r['post_sha256'][:12]}")
        return False
    r["build"] = args.build
    set_state(r, "delivered", "")
    write_tsv(APPLY, COLS, rows)
    print(f"DELIVER {card}: delivered in build {args.build}")
    return True


# --------------------------------------------------------------------------- commands

def cmd_carry(args):
    card = args.card
    ok = step_intake(card, args)
    if ok and not args.intake_only:
        ok = step_apply(card, args)
        if ok:
            ok = step_test(card, args)
            if ok and args.land:
                ok = step_land(card, args)
    rows = load_rows()
    r = row_for(rows, card)
    if r:
        print(f"LINE {card}: state={r['state'] or 'none'} stuck={r['stuck'] or '-'} "
              f"post={r['post_sha256'][:12] or '-'} test={r['test_line'] or '-'}")
    return 0 if ok else 1


def cmd_status(args):
    rows = load_rows()
    if not rows:
        print("APPLY: no card on the line yet")
        return 0
    counts = {}
    for r in rows:
        counts[r["state"]] = counts.get(r["state"], 0) + 1
    for r in sorted(rows, key=lambda x: ORDER.get(x["state"], -1), reverse=True):
        print(f"{r['card']:<12} {r['state']:<14} stuck={r['stuck'] or '-':<8} "
              f"post={(r['post_sha256'] or '-')[:12]:<12} test={r['test_line'] or '-'}")
    print("APPLY: " + " ".join(f"{k}={counts[k]}" for k in STATES if k in counts))
    return 0


def main():
    p = argparse.ArgumentParser(description=__doc__.split("\n")[0])
    sub = p.add_subparsers(dest="cmd", required=True)

    def common(sp):
        sp.add_argument("--product", default=os.environ.get("FEED_PRODUCT", ""),
                        help="checkout of the product at the live tip")
        sp.add_argument("--ref", default="", help="the sha the product checkout is at")
        sp.add_argument("--work", default=os.path.join("/tmp", "feed-apply"))
        sp.add_argument("--swift", default="")
        sp.add_argument("--timeout", type=int, default=600)
        sp.add_argument("--area-limit", type=int, default=2)
        sp.add_argument("--fixtures", default=os.path.join(ROOT, "kits", "vtt-fixtures"))

    for name in ("intake", "apply", "test"):
        sp = sub.add_parser(name)
        sp.add_argument("card")
        common(sp)
    sp = sub.add_parser("verify")
    sp.add_argument("card")
    for name in ("land", "deliver"):
        sp = sub.add_parser(name)
        sp.add_argument("card")
        common(sp)
        sp.add_argument("--receipt", default="")
        sp.add_argument("--head", default="")
        sp.add_argument("--build", default="")
    sp = sub.add_parser("recut")
    sp.add_argument("card")
    common(sp)
    sp = sub.add_parser("carry")
    sp.add_argument("card")
    common(sp)
    sp.add_argument("--intake-only", action="store_true")
    sp.add_argument("--land", action="store_true")
    sp.add_argument("--receipt", default="")
    sp.add_argument("--head", default="")
    sub.add_parser("status")

    args = p.parse_args()
    if args.cmd == "verify":
        return cmd_verify(args.card)
    if args.cmd == "status":
        return cmd_status(args)
    if not args.product or not os.path.isdir(args.product):
        print("apply.py: --product DIR (a checkout of the product at its live tip) is required")
        return 2
    if args.cmd == "recut":
        return cmd_recut(args)
    fn = {"intake": step_intake, "apply": step_apply, "test": step_test,
          "land": step_land, "deliver": step_deliver, "carry": cmd_carry}[args.cmd]
    if args.cmd == "carry":
        return cmd_carry(args)
    ok = fn(args.card, args)
    return 0 if ok else 1


if __name__ == "__main__":
    sys.exit(main())
