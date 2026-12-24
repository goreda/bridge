#!/usr/bin/env python3
"""feed.py - the automatic lab feed: mine, cut, intake, measure, stalls.

One command per cycle, from the bridge repository root:

    python3 docs/feed/feed.py round

Parts, and the file each one owns (all under docs/feed/):

    mine      product source      -> pool.tsv (standing candidates), mined.tsv (every line ever judged)
    cut       spec or a re-cut    -> packets/dia-<ts>/<card>/ (a self-building packet), pool state
    intake    returns/            -> returns.tsv, answers/<card>.md (applied, or a written reason)
    measure   CROUPIER/DISPATCH   -> rounds.tsv (placed, claimed, returned, applied per lab)
    stalls    every link above    -> STALLS.md, exit 1 when any link is stalled

Rules this program keeps, because the desk's record keeps them:

  * A candidate is a line in the product, recorded with its file and its line hash, so a line
    that was judged once is never judged again.  A line whose fix is in the product is
    `applied`, not a candidate.
  * A card is cut only with a real product gap and a named acceptance test.  The cutter refuses
    a spec without a test; it never invents one.
  * A packet is self-building or it is not a packet: every module the card's files import is
    either inside the packet or named as an external dependency and refused.
  * Nothing here says a run passed.  Without a Swift toolchain a packet is NOT_RUN and says so.
  * Counts come from files that were read whole, and every count says what it counted.

Product source: --product DIR, else $FEED_PRODUCT, else /home/sandbox/work/gorav, else the
newest snapshots/main-bytes/gorav-*-modules tree in this repository.  The label of the tree
used is written into every row it produces.
"""

import argparse
import hashlib
import json
import os
import re
import shutil
import subprocess
import sys
from datetime import datetime, timedelta, timezone

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
FEED = os.path.join(ROOT, "docs", "feed")
sys.path.insert(0, os.path.join(ROOT, "tools"))
import return_evidence  # noqa: E402  one reader for the gate and for `claimed`

POOL = os.path.join(FEED, "pool.tsv")
MINED = os.path.join(FEED, "mined.tsv")
RETURNS = os.path.join(FEED, "returns.tsv")
ROUNDS = os.path.join(FEED, "rounds.tsv")
STALLS = os.path.join(FEED, "STALLS.md")
SPECS = os.path.join(FEED, "specs")
ANSWERS = os.path.join(FEED, "answers")

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import poolstore  # noqa: E402  (the public/private split of the pool; see poolstore.py)

POOL_COLS = poolstore.ALL_COLS
CAPACITY = os.path.join(FEED, "capacity.tsv")
CAPACITY_COLS = ["lab", "target", "source", "stated_max", "stated_hours", "stated_at",
                 "words", "derived_max", "derived_note", "updated"]
INBOX = {"1ns": "INBOX-1NS.md", "in2": "INBOX-IN2TINCT.md"}
DEFAULT_TARGET = 20                     # until a lab states a number, supply well above what it runs
PLACED = os.path.join(FEED, "placed.tsv")
PLACED_COLS = ["card", "lab", "packet", "cut_ts", "post_sha256"]
MINED_COLS = poolstore.MINED_COLS
RETURN_COLS = ["card", "lab", "return_id", "dir", "state", "evidence", "note", "ts"]
ROUND_COLS = ["round", "ts", "lab", "pool", "placed", "claimed", "returned", "applied",
              "stalls", "product_ref"]
APPLY_COLS = ["card", "lab", "state", "target", "module", "base_sha256", "live_sha256",
              "post_sha256", "merge", "test_line", "area", "head", "build", "updated",
              "stuck", "note"]

LABS = ("1ns", "in2")

# Lane routing: which lab owns which product tree.  A path matches the first prefix that fits.
LANE_PREFIX = [
    ("1ns", "Sources/GorAVSubtitles"),
    ("in2", "Sources/GorAVPlaybackCore"),
    ("in2", "Sources/GorAVNativeProbeKit"),
    ("in2", "Sources/GorAVMetalPresenter"),
    ("in2", "Sources/GorAVCore"),
    ("in2", "Sources/GorAVEmbeddedShell"),
]

# The seam classes the desk already works in: a failure that arrives as a plausible value.
SEAMS = [
    ("nullable-default", re.compile(r"\?\?\s*[0-9\"\[]"),
     "a missing value becomes a plausible default"),
    ("success-on-noop", re.compile(r"else\s*\{\s*return\s+true\s*\}"),
     "a call that did not run answers success"),
    ("refusal-no-reason", re.compile(r"else\s*\{\s*return\s+false\s*\}"),
     "a refusal is answered without a reason"),
    # `try?` alone is not a discarded throw: measured 2026-12-24, the miner raised `SubtitleAutoLoad.swift:111` where the
    # very next line answers the failure as a typed refusal (`.refused(.directoryUnreadable(listDir))`), and three of the
    # candidates it produced that night had already been answered in the tree. The pattern now requires the failure to be
    # swallowed: the guarded form is skipped by the answer check below.
    ("discarded-throw", re.compile(r"\btry\?"),
     "a thrown failure is discarded"),
    ("silent-catch", re.compile(r"\bcatch\s*\{"),
     "a caught failure is dropped"),
    ("nil-for-failure", re.compile(r"guard\b.*\belse\s*\{\s*return\s+nil"),
     "absence is indistinguishable from failure"),
    ("empty-for-failure", re.compile(r"else\s*\{\s*return\s+(0|\[\]|\"\"|\.init\(\))\s*\}"),
     "an empty value stands in for a failure"),
]

PLATFORM_MODULES = {"CoreVideo", "AppKit", "Metal", "MetalKit", "CoreMedia", "AVFoundation",
                    "VideoToolbox", "AudioToolbox", "CoreAudio", "QuartzCore", "Accelerate",
                    "CoreGraphics", "CoreFoundation"}

SYSTEM_MODULES = {
    "Foundation", "Dispatch", "os", "Darwin", "Glibc", "CoreFoundation", "Swift",
    "CoreGraphics", "CoreMedia", "CoreVideo", "AVFoundation", "AppKit", "Metal",
    "MetalKit", "QuartzCore", "VideoToolbox", "AudioToolbox", "CoreAudio",
    "Accelerate", "simd", "Observation", "Combine", "os.log",
}

SWIFT_STDLIB_TYPES = {
    "String", "Int", "Int8", "Int16", "Int32", "Int64", "UInt", "UInt8", "UInt16",
    "UInt32", "UInt64", "Bool", "Double", "Float", "Character", "Substring", "Array",
    "Set", "Dictionary", "Optional", "Result", "Error", "Range", "ClosedRange",
    "Hashable", "Equatable", "Comparable", "Sendable", "Codable", "Decodable",
    "Encodable", "CaseIterable", "CustomStringConvertible", "ExpressibleByStringLiteral",
    "ExpressibleByIntegerLiteral", "Sequence", "Collection", "IteratorProtocol",
    "AnyObject", "Any", "Void", "Never", "Self", "Type", "Mirror", "Task", "Actor",
    "MainActor", "Duration", "ContinuousClock", "SuspendingClock", "Clock", "Instant",
}

POOL_FLOOR = {"1ns": 8, "in2": 8}       # below this a lab's pool is a stall
MINE_CAP = 8                            # new candidates per lab per round
CUT_GRACE_MIN = 15                      # a candidate with no packet after one round is a stall
CLAIM_GRACE_MIN = 15                    # placed, unclaimed after one round: stall
RETURN_WINDOW_H = 6                     # placed, no return in six hours: stall
INTAKE_WINDOW_MIN = 30                  # a return unapplied/unanswered in 30 min: stall
STALL_WINDOW_H = 24                     # only cards placed inside this window are live stalls
STALL_PRINT_CAP = 40                    # printed lines; the total is always stated


# ----------------------------------------------------------------------------- helpers

def now():
    return datetime.now().astimezone()


def stamp(dt=None):
    return (dt or now()).strftime("%Y-%m-%dT%H:%M:%S%z")


def sha256_file(path):
    h = hashlib.sha256()
    with open(path, "rb") as f:
        for chunk in iter(lambda: f.read(1 << 16), b""):
            h.update(chunk)
    return h.hexdigest()


def sha1_text(text):
    return hashlib.sha1(text.encode("utf-8")).hexdigest()


def read_tsv(path, cols):
    if not os.path.exists(path):
        return []
    rows = []
    with open(path, encoding="utf-8") as f:
        lines = f.read().split("\n")
    if not lines or not lines[0].strip():
        return []
    header = lines[0].split("\t")
    for line in lines[1:]:
        if not line.strip():
            continue
        cells = line.split("\t")
        cells += [""] * (len(header) - len(cells))
        rows.append(dict(zip(header, cells)))
    return rows


def write_tsv(path, cols, rows):
    body = ["\t".join(cols)]
    for r in rows:
        body.append("\t".join(str(r.get(c, "")).replace("\t", " ").replace("\n", " ")
                              for c in cols))
    text = "\n".join(body) + "\n"
    return write_if_changed(path, text)


def write_if_changed(path, text):
    old = None
    if os.path.exists(path):
        with open(path, encoding="utf-8") as f:
            old = f.read()
    if old == text:
        return False
    os.makedirs(os.path.dirname(path), exist_ok=True)
    with open(path, "w", encoding="utf-8") as f:
        f.write(text)
    return True


def run(cmd, cwd=None, timeout=120):
    try:
        p = subprocess.run(cmd, cwd=cwd, capture_output=True, text=True, timeout=timeout)
        return p.returncode, p.stdout, p.stderr
    except Exception as e:  # noqa: BLE001 - a missing binary is a fact to record
        return 127, "", str(e)


# ----------------------------------------------------------------------------- product tree

def product_tree(explicit=None):
    """Return (root, label, sha) for the product source the round reads."""
    for cand in [explicit, os.environ.get("FEED_PRODUCT"), "/home/sandbox/work/gorav"]:
        if cand and os.path.isdir(os.path.join(cand, "Sources")):
            cand = os.path.abspath(cand)
            # A snapshot lives inside this repository; its sha is the one it names, never the
            # bridge commit that happens to contain it.
            if cand.startswith(os.path.join(ROOT, "snapshots")):
                sha = "unknown"
                ms = os.path.join(cand, "MAIN-SHA.txt")
                if os.path.isfile(ms):
                    m = re.search(r"\bshort:\s*([0-9a-f]{8,12})", open(ms, encoding="utf-8").read())
                    if m:
                        sha = m.group(1)
                return cand, f"snapshot:{os.path.basename(cand)}@{sha}", sha
            rc, out, _ = run(["git", "-C", cand, "rev-parse", "HEAD"])
            sha = out.strip()[:12] if rc == 0 else "unknown"
            rc2, out2, _ = run(["git", "-C", cand, "rev-parse", "--abbrev-ref", "HEAD"])
            branch = out2.strip() if rc2 == 0 else "?"
            return cand, f"gorav@{branch}:{sha}", sha
    # The product compiles gor's vendored tree, not goreda/gorav. A card cut from a gorav snapshot
    # lands on a line the product does not build - measured 2026-12-19: gor's
    # archive/gor/Packages/gorav/Sources/GorAVSubtitles/SubtitleCueDelivery.swift is 9265 B / 190 L
    # (sha256 14490ed7, carrying CueSampleRefusal / CueSampleOutcome / CueSampleCounters from
    # 1ns-300 and 1ns-301) while the gorav snapshot's is 4949 B / 96 L. The vendored tree therefore
    # wins over every gorav snapshot, and when none is on the bridge the round says so instead of
    # cutting against the wrong line.
    vend = []
    vroot = os.path.join(ROOT, "snapshots")
    if os.path.isdir(vroot):
        for snap in os.listdir(vroot):
            p = os.path.join(vroot, snap, "archive", "gor", "Packages", "gorav")
            if os.path.isdir(os.path.join(p, "Sources")):
                vend.append((os.path.getmtime(p), p, snap))
    if vend:
        # Several vendored captures can sit side by side, and a checkout gives every one of them
        # the same mtime, so mtime alone picks arbitrarily. The fuller capture wins: a partial
        # refresh carries one module and would shrink the pool to that lane.
        scored = []
        for _mt, path, snap in vend:
            count = sum(1 for _dp, _dn, fns in os.walk(os.path.join(path, "Sources"))
                        for fn in fns if fn.endswith(".swift"))
            scored.append((count, _mt, path, snap))
        scored.sort()
        count, _, path, snap = scored[-1]
        return path, f"vendored:gor@{snap}", snap[:12]

    base = os.path.join(ROOT, "snapshots", "main-bytes")
    snaps = []
    if os.path.isdir(base):
        for name in os.listdir(base):
            p = os.path.join(base, name)
            if (re.match(r"^gorav-[0-9a-f]{8,12}-modules$", name)
                    and os.path.isdir(os.path.join(p, "Sources"))):
                snaps.append((os.path.getmtime(p), p, name))
    if not snaps:
        return None, ("no product tree: no vendored gor tree on the bridge "
                      "(snapshots/*/archive/gor/Packages/gorav) and no gorav snapshot"), "unknown"
    # A snapshot can be a partial capture for one module (the desk refreshes those for single
    # cards). Mining one of those would silently shrink the pool to one lane, so prefer a full
    # capture: the newest snapshot that carries at least 100 Swift files, else the largest.
    scored = []
    for mtime, path, name in snaps:
        count = sum(1 for _dp, _dn, fns in os.walk(os.path.join(path, "Sources"))
                    for fn in fns if fn.endswith(".swift"))
        scored.append((count, mtime, path, name))
    full = [x for x in scored if x[0] >= 100]
    if full:
        scored = full
    scored.sort(key=lambda x: (x[0], x[1]))
    count, _, path, name = scored[-1]
    sha = name.split("-")[1] if "-" in name else "unknown"
    return path, f"snapshot:{name}", sha


def source_files(root):
    out = []
    src = os.path.join(root, "Sources")
    for dirpath, dirnames, filenames in os.walk(src):
        dirnames[:] = [d for d in dirnames if d != "Tests"]
        for fn in filenames:
            if fn.endswith(".swift"):
                out.append(os.path.relpath(os.path.join(dirpath, fn), root))
    return sorted(out)


def lab_for(relpath):
    for lab, prefix in LANE_PREFIX:
        if relpath.startswith(prefix):
            return lab
    return "in2"


# ----------------------------------------------------------------------------- mine

def parse_package(root):
    """Target name -> {path, deps} read from the product's Package.swift."""
    pkg = os.path.join(root, "Package.swift")
    if not os.path.exists(pkg):
        # A byte snapshot carries Sources/ but not the manifest.  The SwiftPM layout is the
        # evidence then: one module per directory under Sources/.
        out = {}
        src = os.path.join(root, "Sources")
        if os.path.isdir(src):
            for name in sorted(os.listdir(src)):
                if os.path.isdir(os.path.join(src, name)):
                    out[name] = {"path": f"Sources/{name}", "deps": []}
        return out
    text = open(pkg, encoding="utf-8").read()
    targets = {}
    for m in re.finditer(r"\.(?:executableTarget|target)\(\s*name:\s*\"([^\"]+)\"", text):
        name = m.group(1)
        start = m.start()
        depth = 0
        end = start
        for i in range(start, len(text)):
            if text[i] == "(":
                depth += 1
            elif text[i] == ")":
                depth -= 1
                if depth == 0:
                    end = i
                    break
        block = text[start:end]
        pm = re.search(r"path:\s*\"([^\"]+)\"", block)
        deps = re.findall(r"\"([A-Za-z0-9_.]+)\"", block.split("dependencies:", 1)[1]) \
            if "dependencies:" in block else []
        targets[name] = {"path": pm.group(1) if pm else f"Sources/{name}", "deps": deps}
    return targets


def module_of(targets, relpath):
    best = None
    for name, info in targets.items():
        p = info["path"].rstrip("/") + "/"
        if relpath.startswith(p):
            if best is None or len(p) > len(targets[best]["path"]):
                best = name
    return best



_TEXT_CACHE = {}


def file_text(root, rel):
    if rel not in _TEXT_CACHE:
        try:
            _TEXT_CACHE[rel] = open(os.path.join(root, rel), encoding="utf-8").read()
        except (OSError, UnicodeDecodeError):
            _TEXT_CACHE[rel] = ""
    return _TEXT_CACHE[rel]


def enclosing_symbol(lines, idx):
    """The nearest func/var/let name above a line: what the seam sits inside."""
    for j in range(idx, max(-1, idx - 200), -1):
        m = re.search(r"\b(?:func|var|let)\s+([A-Za-z_][A-Za-z0-9_]*)", lines[j])
        if m:
            return m.group(1)
    return ""


def consumer_count(root, files, rel, symbol):
    """Call sites of `symbol` outside its own file: a seam nobody calls is a file."""
    if not symbol:
        return 0
    rx = re.compile(r"\b" + re.escape(symbol) + r"\s*[(:]")
    n = 0
    for other in files:
        if other == rel:
            continue
        n += len(rx.findall(file_text(root, other)))
    return n


def repair_line_identity(root, pool, mined):
    """Re-derive the line identity of every row the documented-refusal pass wrote.

    That pass keyed a row by a hash of the declaration signature, so its rows matched no line of
    their own file and the cut's guard called them stale on a file that had never moved. Only
    those rows are rewritten: a row from another pass that no longer matches its line is real
    drift - the file moved under it - and rewriting that hash would erase the guard.
    """
    fixed = 0
    for rows in (pool, mined):
        for r in rows:
            if (r.get("miner") or "") != "documented":
                continue
            rel, n = r.get("file"), r.get("line_no")
            if not rel or not n:
                continue
            p = os.path.join(root, rel)
            if not os.path.isfile(p):
                continue
            try:
                lines = open(p, encoding="utf-8").read().split("\n")
            except (OSError, UnicodeDecodeError):
                continue
            i = int(n)
            if i < 1 or i > len(lines):
                continue
            h = sha1_text(lines[i - 1].strip())
            if r["line_sha1"] != h:
                r["line_sha1"] = h
                fixed += 1
    return fixed


def mine(args):
    root, label, sha = product_tree(args.product)
    if not root:
        print("MINE: no product tree; nothing mined")
        return 1
    targets = parse_package(root)
    pool = poolstore.read_pool()
    mined = poolstore.read_mined()
    if not os.path.isfile(poolstore.mined_path()):
        print(f"MINED: no private mined store at {poolstore.mined_path()} - every line is unjudged here, "
              f"so this run can judge a line twice. Set FEED_MINED_PATH or place the file.")
    repaired = repair_line_identity(root, pool, mined)
    if repaired:
        print(f"MINE identity: {repaired} documented-refusal row(s) re-keyed to the line they point at")
    seen = {(r["file"], r["line_sha1"]) for r in mined}
    by_lab = {lab: 0 for lab in LABS}
    for r in pool:
        if r["state"] in ("candidate", "cut"):
            by_lab[r["lab"]] = by_lab.get(r["lab"], 0) + 1
    files_all = source_files(root)
    for r in pool:
        if r["state"] == "candidate" and not r.get("consumers"):
            try:
                lines = open(os.path.join(root, r["file"]), encoding="utf-8").read().split("\n")
            except OSError:
                continue
            sym = enclosing_symbol(lines, int(r["line_no"]) - 2)
            r["consumers"] = str(consumer_count(root, files_all, r["file"], sym))
    added = {lab: 0 for lab in LABS}
    per_file = {}
    files = source_files(root)
    for rel in files:
        lab = lab_for(rel)
        if by_lab.get(lab, 0) + added[lab] >= target_for(lab):
            continue
        if per_file.get(rel, 0) >= 2:
            continue
        path = os.path.join(root, rel)
        try:
            lines = open(path, encoding="utf-8").read().split("\n")
        except UnicodeDecodeError:
            continue
        fsha = sha256_file(path)
        for i, line in enumerate(lines, 1):
            s = line.strip()
            if not s or s.startswith("//") or s.startswith("*") or s.startswith("/*"):
                continue
            lsha = sha1_text(s)
            if (rel, lsha) in seen:
                continue
            stop = False
            for name, rx, hidden in SEAMS:
                if not rx.search(s):
                    continue
                if name == "discarded-throw" and failure_is_answered(lines, i - 1):
                    continue
                if by_lab.get(lab, 0) + added[lab] >= target_for(lab):
                    stop = True
                    break
                sym = enclosing_symbol(lines, i - 2)
                consumers = consumer_count(root, files, rel, sym)
                card = next_candidate_id(pool, lab)
                pool.append({
                    "card": card, "lab": lab, "state": "candidate", "file": rel,
                    "line_no": str(i), "line_sha1": lsha, "pattern": name,
                    "base_sha256": fsha, "post_sha256": "", "packet": "",
                    "product_ref": label, "updated": stamp(),
                    "note": hidden + ": " + s[:120] + (f" [in {sym}]" if sym else ""),
                    "consumers": str(consumers), "miner": "value",
                })
                mined.append({"file": rel, "line_sha1": lsha, "line_no": str(i),
                              "card": card, "state": "candidate", "note": name})
                seen.add((rel, lsha))
                added[lab] += 1
                per_file[rel] = per_file.get(rel, 0) + 1
                stop = True
                break
            if stop:
                break
    doc_stats = mine_documented_refusals(root, label, pool, mined, seen, files, added, per_file)
    poolstore.write_pool(pool)
    poolstore.write_mined(mined)
    print(f"MINE class2 documented-refusal: {doc_stats['found']} candidate(s), "
          f"{doc_stats['killed']} killed with the caller that surfaces them")
    print(f"MINE {label}: new candidates 1ns={added['1ns']} in2={added['in2']}; "
          f"pool 1ns={by_lab['1ns'] + added['1ns']} in2={by_lab['in2'] + added['in2']}")
    return 0


REFUSAL_DOC = re.compile(r"\b(nil|refus\w*|reject\w*|throws?|refusal)\b", re.I)
SURFACES = re.compile(r"\b(if\s+let|guard\s+let|guard\s+case|switch|case\s+\.|catch|try|"
                      r"\?\?|\?\.|else\s*\{)")


def declarations(lines):
    out = []
    for i, line in enumerate(lines):
        m = re.search(r"\bfunc\s+([A-Za-z_][A-Za-z0-9_]*)", line)
        if not m:
            continue
        sig = line
        j = i
        while "{" not in sig and j + 1 < len(lines) and j - i < 8:
            j += 1
            sig += " " + lines[j]
        out.append((i, m.group(1), sig.split("{")[0]))
    return out


def doc_names_refusal(lines, idx):
    for j in range(idx - 1, max(-1, idx - 12), -1):
        text = lines[j].strip()
        if not (text.startswith("///") or text.startswith("//") or text.startswith("*")):
            break
        if REFUSAL_DOC.search(text):
            return True
    return False


def surfaces_refusal(text):
    return bool(SURFACES.search(text))


ANSWERS_FAILURE = re.compile(
    r"else\s*\{\s*(?:return\s+(?:\.|Refusal|Self\.|Discovery\.)|throw\s)|"
    r"\?\?\s*(?:\.refused|\.failure)|"
    r"\.failure\(|\.refused\(")


def failure_is_answered(lines, idx):
    """True when the failure a seam line could discard is answered as a typed refusal just below it.

    A `try?` whose nil is turned into `.refused(...)`, `.failure(...)` or a `throw` in the next three lines is not a
    discarded throw: the caller is told. Measured against the two candidates that made this necessary
    (`SubtitleAutoLoad.swift:111-113`) and against the ones that stayed real (a `try?` feeding a default or an `if let`).
    """
    window = " ".join(lines[idx:min(idx + 4, len(lines))])
    return bool(ANSWERS_FAILURE.search(window))


def mine_documented_refusals(root, label, pool, mined, seen, files, added, per_file):
    """Class 2: a refusal the doc names, where no call site consumes it."""
    stats = {"found": 0, "killed": 0}
    doc_added = {}
    for rel in files:
        lab = lab_for(rel)
        have = sum(1 for r in pool if r["lab"] == lab and r["state"] == "candidate"
                   and (r.get("miner") or "") == "documented")
        if have + doc_added.get(lab, 0) >= max(4, target_for(lab) // 2):
            continue
        try:
            lines = open(os.path.join(root, rel), encoding="utf-8").read().split("\n")
        except (OSError, UnicodeDecodeError):
            continue
        for idx, name, sig in declarations(lines):
            if "?" not in sig.split("->")[-1] and "throws" not in sig:
                continue
            if not doc_names_refusal(lines, idx):
                continue
            # The row's identity is the line it points at: (file, hash of that line). This pass
            # used to key a row by a hash of the declaration signature instead, so its rows carried
            # an identity that matched no line and the cut's guard called them stale on a file that
            # had never moved.
            key = (rel, sha1_text(lines[idx].strip()))
            if key in seen:
                continue
            callers = []
            for other in files:
                otext = file_text(root, other)
                for m in re.finditer(r"\b" + re.escape(name) + r"\s*\(", otext):
                    line_no = otext.count("\n", 0, m.start()) + 1
                    if other == rel and line_no - 1 == idx:
                        continue
                    olines = otext.split("\n")
                    window = "\n".join(olines[max(0, line_no - 3):line_no + 2])
                    same_line = olines[line_no - 1] if line_no - 1 < len(olines) else ""
                    propagated = bool(re.match(r"\s*return\b", same_line))
                    callers.append((other, line_no, surfaces_refusal(window) or propagated))
            seen.add(key)
            if not callers:
                mined.append({"file": rel, "line_sha1": key[1], "line_no": str(idx + 1),
                              "card": "", "state": "rejected",
                              "note": f"documented refusal {name}: no call site at all"})
                stats["killed"] += 1
                continue
            surfacing = [(f, n) for f, n, ok in callers if ok]
            if surfacing:
                f, n = surfacing[0]
                mined.append({"file": rel, "line_sha1": key[1], "line_no": str(idx + 1),
                              "card": "", "state": "rejected",
                              "note": f"documented refusal {name}: a caller surfaces it at {f}:{n}"})
                stats["killed"] += 1
                continue
            if per_file.get(rel, 0) >= 2:
                continue
            card = next_candidate_id(pool, lab)
            pool.append({
                "card": card, "lab": lab, "state": "candidate", "file": rel,
                "line_no": str(idx + 1), "line_sha1": key[1], "pattern": "documented-refusal",
                "base_sha256": sha256_file(os.path.join(root, rel)), "post_sha256": "",
                "packet": "", "product_ref": label, "updated": stamp(),
                "note": (f"{name}() names a refusal in its doc and none of its "
                         f"{len(callers)} call site(s) surfaces it"),
                "consumers": str(len(callers)), "miner": "documented",
            })
            mined.append({"file": rel, "line_sha1": key[1], "line_no": str(idx + 1),
                          "card": card, "state": "candidate", "note": "documented-refusal"})
            added[lab] += 1
            doc_added[lab] = doc_added.get(lab, 0) + 1
            per_file[rel] = per_file.get(rel, 0) + 1
            stats["found"] += 1
    return stats


def next_candidate_id(pool, lab):
    n = 0
    for r in pool:
        if r["lab"] != lab:
            continue
        m = re.search(r"(\d+)$", r["card"])
        if m:
            n = max(n, int(m.group(1)))
    return f"cand-{lab}-{n + 1:03d}"


# ----------------------------------------------------------------------------- cut

def id_owned_by_feed(card):
    """The feed owns 1ns-4xx and in2-3xx. The desk keeps 1ns-3xx and in2-2xx."""
    # A revision is the same card's id with a suffix: `1ns-403-r2` is in the feed's block
    # because `1ns-403` is. Without this the feed refused the revision ids it had itself issued.
    m = re.match(r"^(1ns|in2)-(\d+)(-r\d+)?$", card)
    if not m:
        return False
    if card == "in2-229":
        return True          # landed before the block rule; the desk holds the id
    lab, n = m.group(1), int(m.group(2))
    return (400 <= n <= 499) if lab == "1ns" else (300 <= n <= 399)


def next_free_id(lab):
    """The lowest free id in the feed's block: 1ns-400+ or in2-300+."""
    start = 400 if lab == "1ns" else 300
    used = set()
    for base in (os.path.join(ROOT, "packets"), os.path.join(ROOT, "returns"), SPECS):
        if not os.path.isdir(base):
            continue
        for dirpath, dirnames, _ in os.walk(base):
            for d in dirnames:
                used.add(d)
            break
    n = start
    while f"{lab}-{n}" in used:
        n += 1
    return f"{lab}-{n}"


def load_specs():
    """Every spec directory under docs/feed/specs: <card>/SPEC.json."""
    out = []
    if not os.path.isdir(SPECS):
        return out
    for name in sorted(os.listdir(SPECS)):
        d = os.path.join(SPECS, name)
        j = os.path.join(d, "SPEC.json")
        if os.path.isfile(j):
            spec = json.load(open(j, encoding="utf-8"))
            spec["_dir"] = d
            out.append((name, d, spec))
    return out


def result_failure_problems(files_dir):
    """Every type used as a Result's failure parameter must declare Error conformance.

    Textual on purpose: the packet is the artifact, and the declaration plus its inheritance
    clause are what the compiler will read. A failure type the packet does not declare is also a
    problem - it would have to come from a module the packet does not carry.
    """
    problems = []
    texts = {}
    for dirpath, _, filenames in os.walk(files_dir):
        for fn in filenames:
            if fn.endswith(".swift"):
                fp = os.path.join(dirpath, fn)
                try:
                    texts[fp] = open(fp, encoding="utf-8").read()
                except (OSError, UnicodeDecodeError):
                    continue
    skip = {"Error", "Never", "Swift.Error", "any", "some"}
    for fp, text in texts.items():
        for m in re.finditer(r"Result<\s*[^,<>]+,\s*([A-Za-z_][A-Za-z0-9_]*)\s*>", text):
            name = m.group(1)
            if name in skip:
                continue
            declared = None
            for gp, gtext in texts.items():
                d = re.search(r"\b(?:enum|struct|class|typealias)\s+" + re.escape(name) + r"\b([^{]*)\{", gtext)
                if d:
                    declared = (gp, d.group(1))
                    break
            where = os.path.relpath(fp, files_dir)
            if declared is None:
                problems.append(f"{where} uses Result with failure type {name}, which the packet does not declare")
            elif "Error" not in declared[1]:
                problems.append(f"{where} uses Result with failure type {name}, declared at "
                                f"{os.path.relpath(declared[0], files_dir)} without Error conformance")
    return sorted(set(problems))


def manifest_parity_problems(packet_dir):
    """MANIFEST.tsv and the payload on disk must name the same files, byte for byte.

    The harness-03 packet shipped 26 manifest rows over 24 files: two `__pycache__/*.pyc` entries
    were written by a local run, got listed, and could not land. A manifest that describes files
    the packet does not carry is a pin the lab cannot verify, and a cache artifact is never a
    payload. Both directions are refused, so a row with no file and a file with no row are both
    red, and so is any entry under `__pycache__` or ending in `.pyc`.
    """
    man = os.path.join(packet_dir, "MANIFEST.tsv")
    files_dir = os.path.join(packet_dir, "files")
    if not os.path.isfile(man):
        return [f"{packet_dir}: no MANIFEST.tsv"]
    problems = []
    rows = {}
    for ln in open(man, encoding="utf-8").read().split("\n"):
        if not ln.strip():
            continue
        cells = ln.split("\t")
        if cells[0] == "path" and len(cells) > 1 and cells[1] == "bytes":
            continue          # the header, wherever it sits
        rows[cells[0]] = (cells[1] if len(cells) > 1 else "",
                          cells[2] if len(cells) > 2 else "")
    on_disk = {}
    for dirpath, _, filenames in os.walk(files_dir):
        for fn in filenames:
            p = os.path.join(dirpath, fn)
            on_disk[os.path.relpath(p, files_dir)] = p
    for rel in sorted(rows):
        if rel not in on_disk:
            problems.append(f"{rel}: named in MANIFEST.tsv, not in the packet")
    for rel in sorted(on_disk):
        if rel not in rows:
            problems.append(f"{rel}: in the packet, not named in MANIFEST.tsv")
    for rel in sorted(set(rows) | set(on_disk)):
        parts = rel.replace("\\", "/").split("/")
        if "__pycache__" in parts or rel.endswith(".pyc"):
            problems.append(f"{rel}: a cache artifact is not a payload")
    for rel, (size, sha) in sorted(rows.items()):
        p = on_disk.get(rel)
        if not p:
            continue
        actual = os.path.getsize(p)
        if size and str(actual) != size:
            problems.append(f"{rel}: MANIFEST.tsv says {size} bytes, the packet has {actual}")
        elif sha and sha256_file(p) != sha:
            problems.append(f"{rel}: sha256 does not match MANIFEST.tsv")
    return problems


def live_line_problems(files_dir):
    """A check that expects a live line must query at or after its own sample's completion.

    in2-324-r2 shipped a check that noted a sample completed at 1.25 and then asked for the line
    at `now: 1.0`. The window rule is `now - 10 < timestamp <= now`, so that sample is excluded by
    construction and the check could not pass on any machine: it cost the lab a round, and the
    run could not say why. Textual, on the packet's own bytes, like the Result/Error check. The
    sampler variable is tracked by name; the notes written before a query are the ones that query
    can see; and a query counts as expecting a live line when it is read through `if case
    .success` or compared against a string literal - a check that expects a refusal is left alone.
    """
    problems = []
    note_re = re.compile(
        r"(\w+)\.noteSubmit\(\s*issued:\s*(-?[\d.]+)\s*,\s*completed:\s*(-?[\d.]+)\s*\)")
    query_re = re.compile(
        r"(\w+)\.(?:heartbeatLine|heartbeatOutcome)\(\s*now:\s*(-?[\d.]+)\s*\)")
    for dirpath, _, filenames in os.walk(files_dir):
        for fn in sorted(filenames):
            if not fn.endswith(".swift"):
                continue
            fp = os.path.join(dirpath, fn)
            try:
                text = open(fp, encoding="utf-8").read()
            except (OSError, UnicodeDecodeError):
                continue
            notes = [(m.start(), m.group(1), float(m.group(3)))
                     for m in note_re.finditer(text)]
            if not notes:
                continue
            lines = text.split("\n")
            for m in query_re.finditer(text):
                var, now_v = m.group(1), float(m.group(2))
                earlier = [c for pos, v, c in notes if v == var and pos < m.start()]
                if not earlier:
                    continue
                newest = max(earlier)
                if now_v >= newest:
                    continue
                line_no = text.count("\n", 0, m.start()) + 1
                window = "\n".join(lines[line_no - 1:line_no + 1])
                if "case .success" not in window and '== "' not in window:
                    continue
                problems.append(
                    f"{os.path.relpath(fp, files_dir)}:{line_no}: a check expects a live line at "
                    f"now: {now_v:g}, but the sample it noted on {var} completed at {newest:g} - "
                    f"the window rule (timestamp <= now) excludes it, so this check cannot pass")
    return sorted(set(problems))


def build_packet(card, lab, spec, root, packet_dir, test_paths, patched_paths):
    """Assemble a self-building packet; return (ok, message, manifest_rows, platform).

    The card's own module is built from the card's files only (the r3 precedent): a module the
    card does not need drags in platform code the lab cannot build.  A module the card does import
    is copied whole only when the spec names it in `include_modules`; otherwise the cut is refused
    with the module's name, which is the honest answer for a packet that would not stand alone.
    """
    targets = parse_package(root)
    own = set()
    for rel in patched_paths + test_paths:
        mod = module_of(targets, rel)
        if mod:
            own.add(mod)
    for tp in test_paths:
        for m in re.finditer(r"^\s*import\s+([A-Za-z0-9_.]+)",
                             open(tp, encoding="utf-8").read(), re.M):
            if m.group(1) in targets:
                own.add(m.group(1))
    if not own:
        return False, "no module resolves for the card's files", [], []
    files_dir = os.path.join(packet_dir, "files")
    rows = []
    declared = {}
    for mod in sorted(own):
        declared[mod] = targets[mod]["path"]
    for rel in patched_paths:
        dst = os.path.join(files_dir, rel)
        os.makedirs(os.path.dirname(dst), exist_ok=True)
        shutil.copy2(os.path.join(spec["_dir"], "patched", rel), dst)
        rows.append((rel, "patched"))
    for rel in spec.get("extra_files", []):
        src = os.path.join(root, rel)
        if not os.path.isfile(src):
            return False, f"extra file not in the product: {rel}", rows, []
        dst = os.path.join(files_dir, rel)
        os.makedirs(os.path.dirname(dst), exist_ok=True)
        shutil.copy2(src, dst)
        rows.append((rel, "base"))
    for mod in spec.get("include_modules", []):
        if mod not in targets:
            return False, f"include_modules names a module the product does not declare: {mod}", rows, []
        declared[mod] = targets[mod]["path"]
        for rel in source_files(root):
            if rel.startswith(targets[mod]["path"].rstrip("/") + "/"):
                if rel in patched_paths:
                    continue  # the patched bytes win over the module's base copy
                dst = os.path.join(files_dir, rel)
                os.makedirs(os.path.dirname(dst), exist_ok=True)
                shutil.copy2(os.path.join(root, rel), dst)
                rows.append((rel, "module:" + mod))
    # tests live in the executable target
    for tp in test_paths:
        name = os.path.basename(tp)
        dst = os.path.join(files_dir, "Sources", "run", name)
        os.makedirs(os.path.dirname(dst), exist_ok=True)
        shutil.copy2(tp, dst)
        rows.append((os.path.relpath(dst, files_dir), "test"))
    # A platform framework is a named requirement, not a refusal: the packet states which one it
    # needs and the lab states whether its seat can build it.
    platform = set()
    for dirpath, _, filenames in os.walk(files_dir):
        for fn in filenames:
            if fn.endswith(".swift"):
                for m in re.finditer(r"^\s*import\s+([A-Za-z0-9_]+)",
                                     open(os.path.join(dirpath, fn), encoding="utf-8").read(), re.M):
                    if m.group(1) in PLATFORM_MODULES:
                        platform.add(m.group(1))
    platform = sorted(platform)
    # every import in the packet must resolve to a declared target or a system module
    bad = []
    for dirpath, _, filenames in os.walk(files_dir):
        for fn in filenames:
            if not fn.endswith(".swift"):
                continue
            p = os.path.join(dirpath, fn)
            for m in re.finditer(r"^\s*import\s+([A-Za-z0-9_.]+)", open(p, encoding="utf-8").read(), re.M):
                name = m.group(1)
                if name in declared or name in SYSTEM_MODULES or name.split(".")[0] in SYSTEM_MODULES:
                    continue
                if name in PLATFORM_MODULES:
                    continue          # named in TASK.md as the lab's platform requirement
                bad.append(f"{os.path.relpath(p, files_dir)} imports {name}")
    if bad:
        return False, "external dependency: " + "; ".join(sorted(set(bad))), rows, platform
    # A Result's failure type must conform to Error or the packet does not compile. Two cards in
    # one night shipped a refusal enum without that conformance (1ns-401, in2-324) and each cost a
    # round; two is a pattern. The check reads the declaration and its inheritance clause in the
    # packet's own bytes, so a card cannot leave without it.
    rf = result_failure_problems(files_dir)
    if rf:
        return False, "Result failure type without Error conformance: " + "; ".join(rf), rows, platform
    # A check that queries before its own sample completed can never pass, and the run that
    # reports it cannot say why: in2-324-r2 lost a round to exactly that. Refuse the cut.
    lp = live_line_problems(files_dir)
    if lp:
        return False, "a live-line check queries before its own sample completed: " + \
            "; ".join(lp), rows, platform
    pkg = ['// swift-tools-version:5.9',
           f'// Self-contained build for {card}: every module target below carries its own sources.',
           'import PackageDescription',
           '',
           'let package = Package(',
           f'    name: "{card}",',
           '    targets: [']
    tdecl = []
    for mod in sorted(declared):
        tdecl.append(f'        .target(name: "{mod}", path: "Sources/{mod}")')
    run_deps = ", ".join(f'"{m}"' for m in sorted(declared))
    tdecl.append(f'        .executableTarget(name: "run", dependencies: [{run_deps}], path: "Sources/run")')
    pkg.append(",\n".join(tdecl))
    pkg.append('    ]')
    pkg.append(')')
    write_if_changed(os.path.join(files_dir, "Package.swift"),
                     "\n".join(pkg) + "\n")
    rows.append(("Package.swift", "build"))
    manifest = ["path\tbytes\tsha256\trole"]
    for rel, role in sorted(rows):
        p = os.path.join(files_dir, rel)
        if not os.path.isfile(p):
            continue
        manifest.append(f"{rel}\t{os.path.getsize(p)}\t{sha256_file(p)}\t{role}")
    write_if_changed(os.path.join(packet_dir, "MANIFEST.tsv"), "\n".join(manifest) + "\n")
    write_if_changed(os.path.join(packet_dir, "run.sh"),
                     '#!/bin/sh\n# One command: build the packet and run its acceptance test.\n'
                     'set -e\ncd "$(dirname "$0")/files"\nexec swift run run\n')
    os.chmod(os.path.join(packet_dir, "run.sh"), 0o755)
    parity = manifest_parity_problems(packet_dir)
    if parity:
        return False, "MANIFEST.tsv and the packet's files disagree: " + "; ".join(parity), rows, platform
    return True, "packet built: modules " + ", ".join(sorted(declared)), rows, platform


def target_for(lab):
    for r in read_tsv(CAPACITY, CAPACITY_COLS):
        if r["lab"] == lab and r["target"]:
            try:
                return int(r["target"])
            except ValueError:
                continue
    return DEFAULT_TARGET


def parse_stated(lab):
    """A lab's own number: `capacity: <n> cards` and `<h> hours per card`, anywhere it writes."""
    texts = []
    name = INBOX.get(lab)
    if name and os.path.isfile(os.path.join(ROOT, name)):
        texts.append(open(os.path.join(ROOT, name), encoding="utf-8").read())
    for _, rid, d, _ in return_dirs():
        if (lab == "1ns" and rid.startswith("1ns")) or (lab == "in2" and rid.startswith("in2")):
            texts.append(dir_text(d))
    for text in texts:
        m = re.search(r"capacity:\s*(\d+)\s*cards?", text, re.I)
        if not m:
            continue
        h = re.search(r"(\d+(?:\.\d+)?)\s*hours?\s*per\s*card", text, re.I)
        line = next((ln.strip() for ln in text.split("\n") if "capacity:" in ln.lower()), "")
        return int(m.group(1)), (float(h.group(1)) if h else None), line[:200]
    return None, None, ""


def derive(lab):
    """Behaviour when no number is stated: the most cards this lab has had pulled at once.

    The croupier's ledger is the only record of a card being taken: `pulled_at` opens the interval,
    `deleted_at` closes it, and an empty `deleted_at` is still open. The maximum overlap of those
    intervals is the most work the lab has carried in parallel, measured rather than guessed.
    """
    path = os.path.join(ROOT, "docs", "CROUPIER.tsv")
    if not os.path.exists(path):
        return 0, "no croupier ledger"
    returns = read_tsv(RETURNS, RETURN_COLS)
    spans = {}
    for line in open(path, encoding="utf-8").read().split("\n")[1:]:
        cells = line.split("\t")
        if len(cells) < 5:
            continue
        card, pulled, deleted = cells[2], cells[3], cells[4]
        if not pulled:
            continue
        if not (card.startswith("1ns") if lab == "1ns" else card.startswith("in2")):
            continue
        start = parse_ts(pulled)
        end = parse_ts(deleted) if deleted else None
        if start is None:
            continue
        if end is None:
            # No deletion is written for most rows. A slot stops being occupied when the card
            # returns, and in any case three days after the pull: a card that has not come back
            # in three days is not what the lab is carrying today.
            ret = next((parse_ts(r["ts"]) for r in returns if r["card"] == card), None)
            end = ret if ret is not None and ret > start else start + timedelta(hours=72)
        prev = spans.get(card)
        if prev is None or start < prev[0]:
            spans[card] = [start, end]
        elif end is None or (prev[1] is not None and end > prev[1]):
            spans[card][1] = end
    # Only the recent rounds count: a mass pull from weeks ago is history, not capacity today.
    horizon = now() - timedelta(days=7)
    events = []
    recent = 0
    for start, end in spans.values():
        if start < horizon:
            continue
        recent += 1
        events.append((start, 1))
        if end is not None:
            events.append((end, -1))
    events.sort()
    best = cur = 0
    for _, delta in events:
        cur += delta
        best = max(best, cur)
    return best, (f"max overlap of {recent} cards pulled in the last 7 days in docs/CROUPIER.tsv "
                  f"(an interval closes at the return, else 72 h after the pull)")


def parse_ts(text):
    for fmt in ("%Y-%m-%dT%H:%M:%S%z", "%Y-%m-%dT%H:%M:%S"):
        try:
            return datetime.strptime(text, fmt)
        except ValueError:
            continue
    return None


def capacity(args):
    rounds = read_tsv(ROUNDS, ROUND_COLS)
    rows = read_tsv(CAPACITY, CAPACITY_COLS)
    by_lab = {r["lab"]: r for r in rows}
    out = []
    for lab in LABS:
        stated_max, stated_hours, words = parse_stated(lab)
        derived, derived_note = derive(lab)
        prev = by_lab.get(lab, {})
        if stated_max:
            target, source = stated_max, "stated"
        elif derived > 0:
            target, source = derived, "derived"
        else:
            target, source = DEFAULT_TARGET, "probe"
        row = {
            "lab": lab, "target": str(target), "source": source,
            "stated_max": str(stated_max or ""), "stated_hours": str(stated_hours or ""),
            "stated_at": (stamp() if stated_max and prev.get("stated_max") != str(stated_max)
                          else prev.get("stated_at", "")),
            "words": words or prev.get("words", ""),
            "derived_max": str(derived), "derived_note": derived_note,
            "updated": stamp(),
        }
        out.append(row)
    write_tsv(CAPACITY, CAPACITY_COLS, out)
    print("CAPACITY: " + " | ".join(f"{r['lab']} target={r['target']} source={r['source']} "
                                    f"stated={r['stated_max'] or '-'} derived={r['derived_max']}"
                                    for r in out))
    return 0


ASK = """
## {when} - capacity probe: one number, and how long a card takes

The owner's order tonight: the feed runs at the capacity you actually have, and only you can state it. So this is a
direct question with two answers, and the answer goes in this file or in your next return's `RETURN.md`:

    capacity: <max cards you can run in parallel> cards, <hours per card of this shape>
    waiting on: <id> since <time>          (or: engel yok)

A card of this shape is one module change plus its acceptance test, the packet self-contained (the module and its
imports inside it, `sh run.sh` the whole build path), one row end to end. If you do not state a number, the feed
derives one from behaviour - the most cards you have had in flight at once - and marks it derived rather than
stated. Until either exists it supplies well above what you are running now, so that the answer is about your
ceiling and not about politeness.
"""


def ask(args):
    wrote = []
    for lab in LABS:
        name = INBOX.get(lab)
        if not name:
            continue
        path = os.path.join(ROOT, name)
        if not os.path.isfile(path):
            continue
        text = open(path, encoding="utf-8").read()
        if "capacity probe" in text:
            continue
        block = ASK.format(when=now().strftime("%Y-%m-%d %H:%M +03"))
        write_if_changed(path, text.rstrip("\n") + "\n" + block)
        wrote.append(name)
    print("ASK: " + (", ".join(wrote) if wrote else "already asked in both inboxes"))
    return 0


def propose(args):
    """Write a spec skeleton for a candidate: the gap, the base, the module, the consumer count.

    The two things a program must not invent are left empty and named: the patched file (copied
    from the base, to be edited) and the acceptance test.
    """
    root, label, sha = product_tree(args.product)
    if not root:
        print("PROPOSE: no product tree")
        return 1
    pool = poolstore.read_pool()
    targets = parse_package(root)
    made = []
    for row in pool:
        if row["state"] != "candidate":
            continue
        if args.card and row["card"] != args.card:
            continue
        card = row["card"]
        d = os.path.join(SPECS, card)
        if os.path.isdir(d):
            continue
        rel = row["file"]
        base = os.path.join(root, rel)
        if not os.path.isfile(base):
            continue
        mod = module_of(targets, rel) or ""
        os.makedirs(os.path.join(d, "patched", os.path.dirname(rel)), exist_ok=True)
        os.makedirs(os.path.join(d, "tests"), exist_ok=True)
        shutil.copy2(base, os.path.join(d, "patched", rel))
        spec = {
            "card": card,
            "lab": row["lab"],
            "title": "TODO: one line, what the product does wrong at " + rel + ":" + row["line_no"],
            "files": [rel],
            "tests": ["ACCEPTANCE-tests.swift"],
            "include_modules": [],
            "module": mod,
            "acceptance": [
                "TODO: the refusal or answer this card makes explicit",
                "TODO: the behaviour that must not change",
            ],
            "expect": "the test prints ALL_CHECKS_PASS n=<count> with count > 0",
            "gap": row["note"],
            "base_ref": label,
            "base_sha256": row["base_sha256"],
            "consumer_call_sites": row.get("consumers") or "unmeasured",
        }
        write_if_changed(os.path.join(d, "SPEC.json"), json.dumps(spec, indent=2) + "\n")
        write_if_changed(os.path.join(d, "TODO.md"),
                         f"# {card}\n\n"
                         f"Gap: {rel}:{row['line_no']}\n\n{row['note']}\n\n"
                         f"Module: {mod or 'unresolved'}. Base {label}, "
                         f"sha256 {row['base_sha256']}.\n\n"
                         "Two edits and this is a card:\n\n"
                         f"1. Edit `patched/{rel}` in place. The cut refuses a file identical to the base.\n"
                         "2. Write `tests/ACCEPTANCE-tests.swift`: top-level code in one file, one\n"
                         "   PASS/FAIL line per check, `ALL_CHECKS_PASS n=<count>` at the end, and\n"
                         "   exit 1 with `NO_CHECKS_MEASURED` when nothing ran. The test imports the\n"
                         f"   module by name ({mod or 'see the product manifest'}).\n\n"
                         "Then run `python3 docs/feed/feed.py cut`.\n")
        made.append(card)
    print(f"PROPOSE {label}: {len(made)} spec(s) written" + (": " + ", ".join(made) if made else ""))
    return 0


def reject(args):
    """Kill a candidate with a written reason. It is never proposed again."""
    reason = (args.reason or "").strip()
    if not reason:
        print("REJECT refused: a kill without a reason is not a kill")
        return 1
    pool = poolstore.read_pool()
    mined = poolstore.read_mined()
    hit = False
    for r in pool:
        if r["card"] == args.card:
            r["state"] = "rejected"
            r["note"] = "rejected: " + reason
            r["updated"] = stamp()
            hit = True
    # mined.tsv keys a line by its candidate name (`cand-1ns-008`), not by the card it became,
    # so matching on the card alone left the line reading `candidate` after its card was killed.
    # The line's own identity is (file, line_sha1), and that is what the pool row carries.
    dead = {(r["file"], r["line_sha1"]) for r in pool if r["card"] == args.card}
    for m in mined:
        if m["card"] == args.card or (m["file"], m["line_sha1"]) in dead:
            m["state"] = "rejected"
            m["note"] = reason
    if not hit:
        print(f"REJECT {args.card}: no pool row")
        return 1
    spec = os.path.join(SPECS, args.card)
    if os.path.isdir(spec):
        shutil.rmtree(spec)
    poolstore.write_pool(pool)
    poolstore.write_mined(mined)
    print(f"REJECT {args.card}: {reason}")
    return 0


def swift_available():
    rc, out, _ = run(["swift", "--version"], timeout=60)
    return rc == 0, out.strip().split("\n")[0] if rc == 0 else "no Swift toolchain"


def write_task_md(card, spec, row, label, packet_dir, platform, run_note):
    """The packet's TASK.md. A packet without it is not runnable, so it is written here beside
    build_packet, and cut() calls this rather than building the text itself."""
    body = [f"# {card} - {spec.get('title', '')}", "",
            f"Cut by docs/feed/feed.py at {stamp()}. Lab {row.get('lab', spec.get('lab', '1ns'))}. "
            f"Base {label}.",
            f"Gap: {row.get('file', '')}:{row.get('line_no', '')} - {row.get('note', spec.get('gap', ''))}",
            ("Platform: " + ", ".join(platform) + " - this packet's module needs it; a Linux "
             "seat cannot build it and must say so rather than measure a partial build"
             if platform else "Platform: none beyond Foundation"),
            f"Consumer: {row.get('consumers') or spec.get('consumer_call_sites') or 'unmeasured'} "
            f"call site(s) of the symbol in the product tree this round read ({label})", "",
            "## Acceptance", ""]
    for a in spec.get("acceptance", []):
        body.append(f"- {a}")
    body += ["", "## Build and run", "",
             "    sh run.sh        # or: cd files && swift run run", "",
             f"Expected: {spec.get('expect', 'the test prints ALL_CHECKS_PASS n=<count> with count > 0')}",
             "", f"Run: {run_note}", "",
             "## Files", ""]
    for dirpath, _, filenames in os.walk(os.path.join(packet_dir, "files")):
        for fn in sorted(filenames):
            body.append("- `files/" + os.path.relpath(os.path.join(dirpath, fn),
                                                     os.path.join(packet_dir, "files")) + "`")
    body += ["", f"Return path `returns/{card}/`.", ""]
    write_if_changed(os.path.join(packet_dir, "TASK.md"), "\n".join(body))


def cut(args):
    root, label, sha = product_tree(args.product)
    if not root:
        print("CUT: no product tree")
        return 1
    pool = poolstore.read_pool()
    mined = poolstore.read_mined()
    if not os.path.isfile(poolstore.mined_path()):
        print(f"MINED: no private mined store at {poolstore.mined_path()} - every line is unjudged here, "
              f"so this run can judge a line twice. Set FEED_MINED_PATH or place the file.")
    specs = load_specs()
    built = []
    waiting = []
    ts = now().strftime("%Y%m%d-%H%M")
    for card, specdir, spec in specs:
        if not id_owned_by_feed(card):
            if card.startswith("cand-"):
                print(f"CUT {card}: waiting - a candidate spec becomes a card when it is renamed "
                      f"to a free id in the feed's block ({next_free_id(card.split('-')[1])})")
            else:
                print(f"CUT {card}: refused - the feed issues only 1ns-4xx and in2-3xx; "
                      f"{card} is in the desk's block")
            continue
        cand_id = spec.get("candidate") or card
        row = next((r for r in pool if r["card"] == cand_id), None)
        if row is None:
            print(f"CUT {card}: no pool row ({cand_id}); a spec without a candidate is refused")
            continue
        if row["state"] in ("cut", "applied"):
            continue
        row["card"] = card
        rels = spec.get("files") or []
        patched = [r for r in rels if os.path.isfile(os.path.join(specdir, "patched", r))]
        tests = [os.path.join(specdir, "tests", t) for t in spec.get("tests", [])]
        if not tests or not all(os.path.isfile(t) for t in tests):
            waiting.append(card)
            continue
        if not patched:
            print(f"CUT {card}: refused - the spec carries no patched product file")
            continue
        # the candidate's line must still be at the same bytes in this tree
        cand = os.path.join(root, row["file"])
        if not os.path.isfile(cand):
            row["state"] = "stale"
            row["note"] = f"stale: {row['file']} is not in {label}"
            continue
        lines = open(cand, encoding="utf-8").read().split("\n")
        ln = int(row["line_no"])
        if ln > len(lines) or sha1_text(lines[ln - 1].strip()) != row["line_sha1"]:
            row["state"] = "stale"
            row["note"] = f"stale: line {ln} of {row['file']} changed since mining"
            continue
        unchanged = [r for r in patched
                     if sha256_file(os.path.join(specdir, "patched", r))
                     == sha256_file(os.path.join(root, r))]
        if unchanged:
            print(f"CUT {card}: refused - the patched file is identical to the base: "
                  f"{', '.join(unchanged)}")
            continue
        for tp in tests:
            if "ALL_CHECKS_PASS" not in open(tp, encoding="utf-8").read():
                print(f"CUT {card}: refused - the test does not print ALL_CHECKS_PASS: {tp}")
                break
        else:
            pass
        if any("ALL_CHECKS_PASS" not in open(tp, encoding="utf-8").read() for tp in tests):
            continue
        packet_dir = os.path.join(ROOT, "packets", f"dia-{ts}", card)
        made_here = not os.path.isdir(packet_dir)
        os.makedirs(packet_dir, exist_ok=True)
        try:
            ok, msg, _, platform = build_packet(card, row["lab"], spec, root, packet_dir,
                                                tests, patched)
        except Exception as exc:
            # A half-built packet must not poison the next attempt: build_packet writes
            # files/Package.swift before its last check, and a later run walked that leftover
            # manifest and refused the card as importing PackageDescription.
            if made_here:
                shutil.rmtree(packet_dir, ignore_errors=True)
            print(f"CUT {card}: refused - the packet build raised "
                  f"{type(exc).__name__}: {exc}")
            continue
        if not ok:
            if made_here:
                shutil.rmtree(packet_dir, ignore_errors=True)
            print(f"CUT {card}: refused - {msg}")
            continue
        have_swift, ver = swift_available()
        run_note = (f"`cd files && swift run run`" if have_swift else
                    "NOT_RUN here: no Swift toolchain on this host; the seat's run is the number")
        write_task_md(card, spec, row, label, packet_dir, platform, run_note)
        row["state"] = "cut"
        row["packet"] = os.path.relpath(packet_dir, ROOT)
        row["post_sha256"] = sha256_file(os.path.join(specdir, "patched", rels[0]))
        row["updated"] = stamp()
        placed_rows = read_tsv(PLACED, PLACED_COLS)
        if not any(p["card"] == card for p in placed_rows):
            placed_rows.append({"card": card, "lab": row["lab"],
                                "packet": row["packet"], "cut_ts": stamp(),
                                "post_sha256": row["post_sha256"]})
            write_tsv(PLACED, PLACED_COLS, placed_rows)
        for m in mined:
            if m["card"] == cand_id:
                m["state"] = "cut"
                m["card"] = card
        built.append(card)
    poolstore.write_pool(pool)
    poolstore.write_mined(mined)
    print(f"CUT {label}: {len(built)} packet(s) built" + (": " + ", ".join(built) if built else ""))
    if waiting:
        print(f"CUT: {len(waiting)} spec(s) waiting for their acceptance test "
              f"(a card without a named test is not cut): " + ", ".join(waiting[:8]) +
              (" ..." if len(waiting) > 8 else ""))
    return 0


def recut(args):
    """Re-cut a card whose solver reported a missing module or file.

    The missing name is added to the packet as its own target (module) or file, and a new
    revision directory is written beside the old one; the old packet is left untouched.
    """
    card = args.recut
    pool = poolstore.read_pool()
    row = next((r for r in pool if r["card"] == card), None)
    if row is None:
        print(f"RECUT {card}: no pool row")
        return 1
    old = row["packet"]
    if not old or not os.path.isdir(os.path.join(ROOT, old)):
        print(f"RECUT {card}: no packet to re-cut")
        return 1
    missing = args.missing
    rev = 1
    for name in os.listdir(os.path.join(ROOT, os.path.dirname(old))):
        m = re.match(re.escape(card) + r"-r(\d+)$", name)
        if m:
            rev = max(rev, int(m.group(1)))
    newdir = os.path.join(ROOT, os.path.dirname(old), f"{card}-r{rev + 1}")
    shutil.copytree(os.path.join(ROOT, old), newdir, dirs_exist_ok=True)
    root, label, _ = product_tree(args.product)
    targets = parse_package(root) if root else {}
    added = []
    if missing and root and missing in targets:
        for rel in source_files(root):
            if rel.startswith(targets[missing]["path"].rstrip("/") + "/"):
                dst = os.path.join(newdir, "files", rel)
                os.makedirs(os.path.dirname(dst), exist_ok=True)
                shutil.copy2(os.path.join(root, rel), dst)
                added.append(rel)
        pkg_path = os.path.join(newdir, "files", "Package.swift")
        text = open(pkg_path, encoding="utf-8").read()
        if f'name: "{missing}"' not in text:
            text = text.replace("    targets: [",
                                f'    targets: [\n        .target(name: "{missing}", '
                                f'path: "Sources/{missing}"),', 1)
            text = text.replace(f'dependencies: [{", ".join(chr(34) + m + chr(34) for m in [])}]', "dependencies: []")
            write_if_changed(pkg_path, text)
    manifest = ["path\tbytes\tsha256\trole"]
    files_dir = os.path.join(newdir, "files")
    for dirpath, _, filenames in os.walk(files_dir):
        for fn in sorted(filenames):
            p = os.path.join(dirpath, fn)
            manifest.append(f"{os.path.relpath(p, files_dir)}\t{os.path.getsize(p)}\t"
                            f"{sha256_file(p)}\trecut")
    write_if_changed(os.path.join(newdir, "MANIFEST.tsv"), "\n".join(manifest) + "\n")
    note = (f"re-cut {stamp()}: missing {missing or 'file'} added ({len(added)} file(s)); "
            f"new packet {os.path.relpath(newdir, ROOT)}")
    with open(os.path.join(newdir, "RECUT.md"), "w", encoding="utf-8") as f:
        f.write(f"# {card} re-cut\n\n{note}\n\nThe packet now carries `{missing}` as its own "
                f"target, so the build path does not need the private repository.\n")
    row["packet"] = os.path.relpath(newdir, ROOT)
    row["state"] = "cut"
    row["updated"] = stamp()
    row["note"] = note
    poolstore.write_pool(pool)
    print(f"RECUT {card}: {note}")
    return 0


# ----------------------------------------------------------------------------- intake

MISSING_MODULE = re.compile(r"(?:no such module|missing required module|unable to find module)"
                            r"\s*'([A-Za-z0-9_.]+)'")
MISSING_FILE = re.compile(r"(?:no such file or directory|cannot find)\s*[:']?\s*'?([^\s'\"]+\.swift)")


def return_dirs():
    """(lab, return_id, dir) for every return directory, inbox and archive."""
    out = []
    inbox = os.path.join(ROOT, "returns", "inbox")
    if os.path.isdir(inbox):
        for lab in sorted(os.listdir(inbox)):
            labdir = os.path.join(inbox, lab)
            if not os.path.isdir(labdir):
                continue
            for rid in sorted(os.listdir(labdir)):
                d = os.path.join(labdir, rid)
                if os.path.isdir(d):
                    out.append((lab, rid, d, True))
    arch = os.path.join(ROOT, "returns")
    if os.path.isdir(arch):
        for rid in sorted(os.listdir(arch)):
            d = os.path.join(arch, rid)
            if os.path.isdir(d) and rid not in ("inbox",):
                lab = "1ns" if rid.startswith("1ns") else "in2" if rid.startswith("in2") else "?"
                out.append((lab, rid, d, False))
    return out


def dir_text(d):
    parts = []
    for dirpath, _, filenames in os.walk(d):
        for fn in filenames:
            if fn.endswith((".md", ".txt", ".log")):
                try:
                    parts.append(open(os.path.join(dirpath, fn), encoding="utf-8",
                                      errors="replace").read())
                except OSError:
                    pass
    return "\n".join(parts)


def verify_sums(d):
    sums = os.path.join(d, "SHA256SUMS")
    if not os.path.isfile(sums):
        return None, "no SHA256SUMS"
    bad = []
    n = 0
    for line in open(sums, encoding="utf-8").read().split("\n"):
        if not line.strip():
            continue
        parts = line.strip().split(None, 1)
        if len(parts) != 2:
            continue
        want, rel = parts[0], parts[1].lstrip("*")
        p = os.path.join(d, rel)
        n += 1
        if not os.path.isfile(p):
            bad.append(f"{rel} missing")
        elif sha256_file(p) != want:
            bad.append(f"{rel} {want[:12]}!={sha256_file(p)[:12]}")
    return (not bad), (f"{n} file(s) verified" if not bad else "; ".join(bad))


def intake(args):
    pool = poolstore.read_pool()
    rows = read_tsv(RETURNS, RETURN_COLS)
    known = {r["return_id"]: r for r in rows}
    new = []
    for lab, rid, d, inbox in return_dirs():
        if rid in known:
            continue
        text = dir_text(d)
        ok, detail = verify_sums(d)
        rec = return_evidence.read(d)
        has_toolchain = rec["has_run"]
        state = "returned"
        note = detail
        if ok is False:
            state = "failed-verification"
        elif re.search(r"NOT_RUN|not run", text) and not has_toolchain:
            state = "not-run"
        if has_toolchain:
            state = "taken"
        m = MISSING_MODULE.search(text)
        f = MISSING_FILE.search(text)
        if m or f:
            state = "recut"
            note = f"missing {m.group(1) if m else f.group(1)}"
        if inbox and ok:
            dst = os.path.join(ROOT, "returns", rid)
            if not os.path.isdir(dst):
                shutil.copytree(d, dst)
                with open(os.path.join(dst, "DESK-NOTE.txt"), "w", encoding="utf-8") as fh:
                    fh.write(f"mirrored from returns/inbox/{lab}/{rid} at {stamp()}; "
                             f"sha256 sums {detail}\n")
        rows.append({"card": rid, "lab": lab, "return_id": rid, "dir": os.path.relpath(d, ROOT),
                     "state": state, "evidence": return_evidence.evidence_word(rec),
                     "note": note, "ts": stamp()})
        new.append((rid, state, note))
    rows = expand_combined(rows)
    # An answer is owed for every return that is not applied and is still live: a card that is in
    # the pool, or one placed inside the stall window.  The 588 archived returns are the baseline
    # record and do not each get a letter.
    os.makedirs(ANSWERS, exist_ok=True)
    live_cards = {r["card"] for r in poolstore.read_pool()}
    placed = placed_cards()
    answered = 0
    for r in rows:
        if r["state"] == "applied":
            continue
        age = minutes_since(placed.get(r["card"], ("", ""))[1]) if r["card"] in placed else None
        if r["card"] not in live_cards and (age is None or age > STALL_WINDOW_H * 60):
            continue
        ans = os.path.join(ANSWERS, r["card"] + ".md")
        if os.path.exists(ans):
            continue
        reason = {
            "recut": f"re-cut queued: {r['note']}",
            "not-run": "no run of its own: the return carries no toolchain/result/file line",
            "failed-verification": f"failed its own sums: {r['note']}",
            "taken": "run received; integration pending in this round",
            "returned": "return received; classified this round",
        }.get(r["state"], r["state"])
        if write_if_changed(ans, f"# {r['card']}: {reason}\n\nReturn: `{r['dir']}`. "
                               f"Recorded {r['ts']}.\n"):
            answered += 1
    write_tsv(RETURNS, RETURN_COLS, rows)
    print(f"INTAKE: {len(new)} new return(s), {answered} answer(s) written" +
          ("" if not new else "; " + "; ".join(f"{i}={s}" for i, s, _ in new[:10]) +
           (f"; ... {len(new) - 10} more" if len(new) > 10 else "")))
    return 0


# ----------------------------------------------------------------------------- measure

REV = re.compile(r"^(.*)-r(\d+)$")


def rev_number(card):
    m = REV.match(card)
    return int(m.group(2)) if m else 0


def family_of(card):
    m = REV.match(card)
    return m.group(1) if m else card


def bridge_packets():
    """card id -> the batch directories where a packet for it exists on the bridge."""
    out = {}
    base = os.path.join(ROOT, "packets")
    if not os.path.isdir(base):
        return out
    for batch in os.listdir(base):
        bdir = os.path.join(base, batch)
        if not os.path.isdir(bdir):
            continue
        for card in os.listdir(bdir):
            if os.path.isdir(os.path.join(bdir, card)):
                out.setdefault(card, set()).add(batch)
    return out


def live_revisions(cards, packets=None):
    """Only the newest revision of a card family that exists on the bridge is a live card.

    A superseded revision is not a live card and never produces a stall. When no member of a
    family has a packet on the bridge, the newest revision named by the ledger is watched, so a
    card dispatched before its packet landed is watched rather than silently dropped.
    """
    if packets is None:
        packets = bridge_packets()
    families = {}
    for c in list(cards) + list(packets):
        families.setdefault(family_of(c), []).append(c)
    live = set()
    for _, members in families.items():
        members = list(dict.fromkeys(members))
        present = [c for c in members if c in packets]
        # A revision that exists on the bridge supersedes every older one, whether or not the
        # ledger has a row for it yet: the bridge's packets are the record of what was cut.
        pool = present if present else members
        live.add(max(pool, key=rev_number))
    return live


def superseded_cards():
    """Cards whose packet a later dispatch row names as superseded: not live, not a stall."""
    path = os.path.join(ROOT, "docs", "DISPATCH.tsv")
    out = set()
    if not os.path.exists(path):
        return out
    rows = [ln.split("\t") for ln in open(path, encoding="utf-8").read().split("\n")[1:] if ln.strip()]
    by_commit = {}
    for cells in rows:
        if len(cells) >= 4 and cells[3]:
            by_commit.setdefault(cells[3], set()).add(cells[0])
    for cells in rows:
        if len(cells) >= 5 and cells[4] in by_commit:
            out |= by_commit[cells[4]]
    return out


def placed_cards():
    """card -> (lab, placed_at): the feed's own placements plus the dispatch ledger."""
    out = {}
    for r in read_tsv(PLACED, PLACED_COLS):
        out[r["card"]] = (r["lab"], r["cut_ts"])
    for r in poolstore.read_pool():
        if r["state"] in ("cut", "applied") and r["card"] not in out:
            out[r["card"]] = (r["lab"], r["updated"])
    path = os.path.join(ROOT, "docs", "DISPATCH.tsv")
    if not os.path.exists(path):
        return out
    lines = open(path, encoding="utf-8").read().split("\n")
    for line in lines[1:]:
        if not line.strip():
            continue
        cells = line.split("\t")
        if len(cells) < 3:
            continue
        card, lab, at = cells[0], cells[1], cells[2]
        out[card] = (lab, at)
    return out


def expand_combined(rows):
    """A return filed for several cards counts for each card it names.

    `returns/1ns-330-331-332/` is three cards' return in one directory, and the lab's own text
    names each card at the start of its line. A row whose card is such a directory name is
    replaced by one row per member card, so `returned` and `claimed` see the cards instead of
    counting the directory name (which no placement record carries). A member whose line is
    absent keeps the directory's state and reads evidence `-`: the file is not the card's.
    """
    out = []
    for r in rows:
        members = return_evidence.member_cards(r.get("card") or "")
        if not members:
            out.append(r)
            continue
        d = os.path.join(ROOT, r.get("dir") or "")
        for card in members:
            rec = return_evidence.read_card(d, card)
            word = return_evidence.evidence_word(rec)
            out.append({**r, "card": card, "evidence": word,
                        "state": "taken" if word.startswith("toolchain") else r["state"],
                        "note": f"combined return {r['return_id']}"})
    return out


def recheck_evidence(rows):
    """Re-read every return's evidence from disk. Derived data is recomputed, never remembered.

    Until 2026-12-19 this column was written once, by intake(), and never again: a return that
    arrived before the reader understood the 1ns lane's prose kept `-` for ever, so `claimed`
    read 0 while 255 real returns sat on the bridge. A return directory that is gone reads `-`.
    """
    for r in rows:
        d = os.path.join(ROOT, r.get("dir") or "")
        if not r.get("dir") or not os.path.isdir(d):
            r["evidence"] = "-"
            continue
        r["evidence"] = return_evidence.evidence_word(return_evidence.read(d))
        # A row that says not-run while its own bytes carry a run is a row contradicting itself:
        # the word was written by the old regex, the evidence is read from the same directory now.
        if r["evidence"].startswith("toolchain") and r["state"] in ("not-run", "returned"):
            r["state"] = "taken"
    return rows


def measure(args):
    root, label, sha = product_tree(args.product)
    apply_rows = read_tsv(os.path.join(FEED, "apply.tsv"), APPLY_COLS)
    pool = poolstore.read_pool()
    rows = expand_combined(recheck_evidence(read_tsv(RETURNS, RETURN_COLS)))
    write_tsv(RETURNS, RETURN_COLS, rows)
    placed = placed_cards()
    rounds = read_tsv(ROUNDS, ROUND_COLS)
    rnd = (max(int(r["round"]) for r in rounds) + 1) if rounds else 1
    by_return = {}
    for r in rows:
        by_return.setdefault(r["card"], []).append(r)
    stats = {}
    for lab in LABS:
        pool_n = sum(1 for r in pool if r["lab"] == lab and r["state"] == "candidate")
        placed_n = sum(1 for c, (l, _) in placed.items() if l == lab)
        claimed = sum(1 for c, (l, _) in placed.items() if l == lab and
                      any(x["evidence"].startswith("toolchain") for x in by_return.get(c, [])))
        returned = sum(1 for c, (l, _) in placed.items() if l == lab and by_return.get(c))
        # applied counts on the application line (docs/feed/apply.py, apply.tsv): a card is
        # applied only when it is landed on the product's main, so one card counts once and its
        # row names the link it is stuck on.  The old count - a pool row whose post-image happens
        # to match a product file - could count one card twice and could not say why it sat at 0.
        applied = 0
        unmeasurable = 0
        for r in apply_rows:
            if r.get("lab") != lab:
                continue
            if not root and r.get("state") in ("tested", "landed", "delivered"):
                unmeasurable += 1
                continue
            if r.get("state") in ("landed", "delivered"):
                applied += 1
        stats[lab] = {"pool": pool_n, "placed": placed_n, "claimed": claimed,
                      "returned": returned, "applied": applied}
    prev = {}
    for r in rounds:
        prev[r["lab"]] = r
    for lab in LABS:
        s = stats[lab]
        p = prev.get(lab)
        s["delta"] = {k: (s[k] - int(p[k])) if p and p.get(k) not in (None, "") else 0
                      for k in ("placed", "claimed", "returned", "applied")}
        rounds.append({"round": str(rnd), "ts": stamp(), "lab": lab, "pool": str(s["pool"]),
                       "placed": str(s["placed"]), "claimed": str(s["claimed"]),
                       "returned": str(s["returned"]), "applied": str(s["applied"]),
                       "stalls": "", "product_ref": label})
    write_tsv(ROUNDS, ROUND_COLS, rounds)
    line = " | ".join(fmt_lab(lab, stats[lab]) for lab in LABS)
    print(f"MEASURE round {rnd} ({label}): {line}")
    print("LEDGER applied(feed) counts only cards this feed cut that reached `landed` in "
          "docs/feed/apply.tsv. The desk's returns are not in that ledger and are not counted "
          "here; placed/claimed/returned come from the dispatch ledger and do include desk cards.")
    for miner in ("value", "documented", ""):
        cand = sum(1 for r in pool if (r.get("miner") or "") == miner and r["state"] == "candidate")
        cutn = sum(1 for r in pool if (r.get("miner") or "") == miner and r["state"] in ("cut", "applied"))
        print(f"POOL miner={miner or 'unlabelled'}: {cand} candidate(s), {cutn} card(s)")
    return rnd, stats


def fmt_lab(lab, s):
    d = s.get("delta", {})

    def one(k, label=None):
        return f"{label or k}={s[k]}" + (f"(+{d[k]})" if d.get(k) else "")

    # The name carries the ledger. `applied` is read from docs/feed/apply.tsv, which only holds
    # cards this feed cut; the desk's own returns are in a different ledger and are not read
    # here, so the number is honestly labelled rather than quietly short.
    return (f"{lab} {one('placed')} {one('claimed')} {one('returned')} "
            f"{one('applied', 'applied(feed)')} pool={s['pool']}")


# ----------------------------------------------------------------------------- stalls

def minutes_since(ts_text):
    for fmt in ("%Y-%m-%dT%H:%M:%S%z", "%Y-%m-%dT%H:%M:%S"):
        try:
            dt = datetime.strptime(ts_text, fmt)
            if dt.tzinfo is None:
                dt = dt.astimezone()
            return (now() - dt).total_seconds() / 60.0
        except ValueError:
            continue
    return None


def manifest_names_sha(card, sha):
    """True when a packet on the bridge carries a file whose sha256 is `sha`.

    A card cut as a packet and run by the lane keeps its bytes on the bridge in the packet, not
    in docs/feed/artifacts/: that dir is for cards whose post-image was merged here. Either way
    the claim is checkable, which is what the land link needs.
    """
    if not sha:
        return False
    for batch in bridge_packets().get(card, set()):
        man = os.path.join(ROOT, "packets", batch, card, "MANIFEST.tsv")
        if not os.path.isfile(man):
            continue
        for line in open(man, encoding="utf-8").read().split("\n")[1:]:
            parts = line.split("\t")
            if len(parts) >= 3 and parts[2] == sha:
                return True
    return False


def stalls(args, stats, round_no, label):
    pool = poolstore.read_pool()
    rows = read_tsv(RETURNS, RETURN_COLS)
    placed = placed_cards()
    found = []
    # a card the application line is holding is a stall with a name: its stuck link
    for r in read_tsv(os.path.join(FEED, "apply.tsv"), APPLY_COLS):
        if r.get("state") in ("landed", "delivered", ""):
            continue
        age = minutes_since(r.get("updated", "")) or 0
        if age > INTAKE_WINDOW_MIN:
            found.append((f"apply:{r.get('stuck') or 'unknown'}", r["card"],
                          f"{r.get('state')} for {int(age)} min, stuck at "
                          f"{r.get('stuck') or '?'} - {r.get('note', '')[:120]}",
                          "the link the card names is the next action: apply.py carries it one "
                          "step or writes the reason it cannot"))
    # A tested row whose bytes are nowhere on the bridge is a stall at `land`, not a card
    # waiting: 1ns-400-r2 claimed e0b01053 from a work dir under /tmp and no reader could
    # reproduce it, so the Mac receipt had nothing to compile. The artifact is part of the claim.
    for r in read_tsv(os.path.join(FEED, "apply.tsv"), APPLY_COLS):
        if r.get("state") not in ("tested", "landed", "delivered"):
            continue
        post_sha = r.get("post_sha256") or ""
        d = os.path.join(FEED, "artifacts", r["card"])
        post = os.path.join(d, "post.swift")
        if os.path.isfile(post):
            if sha256_file(post) != post_sha:
                found.append(("land", r["card"],
                              f"artifact post.swift does not hash to the row's {post_sha[:12]}",
                              "apply.py verify <card> names the byte that moved; re-apply the card"))
            continue
        if manifest_names_sha(r["card"], post_sha):
            continue
        found.append(("land", r["card"],
                      f"state {r['state']} but {post_sha[:12]} is neither under "
                      f"docs/feed/artifacts/{r['card']}/ nor named by a packet on the bridge",
                      "re-cut the card so its bytes land in the packet or the artifact dir; "
                      "the old row is a run, not an artifact"))
    for lab in LABS:
        s = stats[lab]
        if s["pool"] < POOL_FLOOR[lab]:
            found.append(("seam-pool", lab, f"{s['pool']} candidate(s), floor {POOL_FLOOR[lab]}",
                          "mine ran this round; pool still short, a new lane is needed"))
    cut_stalls = []
    for r in pool:
        if r["state"] != "candidate":
            continue
        age = minutes_since(r["updated"])
        if age is not None and age > CUT_GRACE_MIN:
            has_spec = os.path.isdir(os.path.join(SPECS, r["card"]))
            fix = ("skeleton present: the acceptance test is the missing part, operator writes it"
                   if has_spec else
                   "no spec: run `feed.py propose` and write the test")
            cut_stalls.append((age, r["card"], f"{r['file']}:{r['line_no']} candidate "
                                                 f"{int(age)} min, no packet", fix))
    cut_stalls.sort(reverse=True)
    for age, card, detail, fix in cut_stalls[:10]:
        found.append(("cut", card, detail, fix))
    if len(cut_stalls) > 10:
        found.append(("cut", f"{len(cut_stalls)} candidates",
                      "older than one round with no packet",
                      "the 10 oldest are listed; all need an acceptance test"))
    superseded = superseded_cards()
    packets = bridge_packets()
    live = live_revisions([c for c in placed if c not in superseded], packets)
    for card, (lab, at) in placed.items():
        if card in superseded or card not in live:
            continue
        rs = [r for r in rows if r["card"] == card]
        age = minutes_since(at) if at else None
        if age is None or age > STALL_WINDOW_H * 60:
            continue
        if not rs and age > CLAIM_GRACE_MIN:
            if card not in packets:
                # No packet on the bridge: the card cannot be claimed, so a claim stall would name
                # the wrong link. The ledger row and the packet tree disagree; that is the defect.
                found.append(("uncut", card,
                              f"{lab} placed {int(age)} min ago, but no packet for it on the bridge",
                              "the ledger row is stale or the packet was renamed; the operator "
                              "resolves the id, the feed re-cuts under the live id"))
            else:
                found.append(("claim", card, f"{lab} placed {int(age)} min ago, no claim",
                              "one card line re-stated in the lab queue by the operator"))
        if not rs and age > RETURN_WINDOW_H * 60:
            found.append(("return", card, f"{lab} placed {age / 60:.1f} h ago, no return",
                          "one status line owed to the lab inbox by the operator"))
        if rs and not any(r["state"] == "applied" for r in rs):
            oldest = min((minutes_since(r["ts"]) or 0) for r in rs)
            if oldest > INTAKE_WINDOW_MIN:
                found.append(("intake", card, f"return {int(oldest)} min old, not applied",
                              "answered in answers/" + card + ".md this round; apply next"))
    if found:
        lines = ["# Stalls", "",
                 f"Appended {stamp()} by `docs/feed/feed.py round` (round {round_no}, {label}).",
                 "A stall is a defect in the mechanism, not news: each line names the link, the",
                 "card or lab, and the fix this round attempted.", "",
                 "| link | subject | detail | fix attempted |", "| --- | --- | --- | --- |"]
        for link, subj, detail, fix in found:
            lines.append(f"| {link} | {subj} | {detail} | {fix} |")
        lines.append("")
        old = ""
        if os.path.exists(STALLS):
            old = open(STALLS, encoding="utf-8").read()
        write_if_changed(STALLS, old + "\n".join(lines) + "\n")
    for link, subj, detail, fix in found[:STALL_PRINT_CAP]:
        print(f"STALL {link} {subj}: {detail} -> {fix}")
    if len(found) > STALL_PRINT_CAP:
        print(f"STALL ... {len(found) - STALL_PRINT_CAP} more in docs/feed/STALLS.md")
    return found


# ----------------------------------------------------------------------------- round

def round_(args):
    root, label, sha = product_tree(args.product)
    print(f"FEED round at {stamp()} on {label}")
    capacity(args)
    mine(args)
    cut(args)
    intake(args)
    round_no, stats = measure(args)
    found = stalls(args, stats, round_no, label)
    rounds = read_tsv(ROUNDS, ROUND_COLS)
    for r in rounds:
        if r["round"] == str(round_no):
            r["stalls"] = str(len(found))
    write_tsv(ROUNDS, ROUND_COLS, rounds)
    line = " | ".join(fmt_lab(lab, stats[lab]) for lab in LABS)
    if found:
        print(f"ROUND {round_no} NOT CLEAN: {len(found)} stall(s). {line}")
        print_local_state()
        return 1
    print(f"ROUND {round_no} clean. {line}")
    print_local_state()
    return 0


def print_local_state():
    """Say out loud when this round's own files are not on the bridge yet.

    Twice now a report called a card's bytes "on the bridge" while they sat in this clone: the
    post-image in /tmp/feed-apply, then the artifacts and rows here. A round that cannot say
    where its files are is a round whose numbers are local, so it says it every time.
    """
    try:
        out = subprocess.run(["git", "-C", ROOT, "diff", "--name-only", "origin/main", "--",
                              "docs/feed"], capture_output=True, text=True, timeout=20)
    except (OSError, subprocess.SubprocessError) as exc:
        print(f"LOCAL: cannot compare with origin/main ({exc}) - treat this round as local only")
        return
    if out.returncode != 0:
        print("LOCAL: no origin/main to compare against - treat this round as local only")
        return
    # The round writes these itself every time; they are not evidence of unlanded work.
    generated = {"docs/feed/STALLS.md", "docs/feed/rounds.tsv", "docs/feed/capacity.tsv",
                 "docs/feed/returns.tsv", "docs/feed/pool.tsv"}
    files = [f for f in out.stdout.split() if f and f not in generated]
    if not files:
        print("LOCAL: clean - docs/feed matches origin/main")
        return
    print(f"LOCAL: {len(files)} file(s) under docs/feed differ from origin/main and are NOT on "
          f"the bridge until pushed: {', '.join(files[:6])}"
          + (" ..." if len(files) > 6 else ""))


def status(args):
    rounds = read_tsv(ROUNDS, ROUND_COLS)
    pool = poolstore.read_pool()
    if not rounds:
        print("no rounds recorded yet")
        return 0
    last = rounds[-2:]
    for r in last:
        print(f"round {r['round']} {r['ts']} {r['lab']}: pool={r['pool']} placed={r['placed']} "
              f"claimed={r['claimed']} returned={r['returned']} applied(feed)={r['applied']}")
    for lab in LABS:
        n = sum(1 for r in pool if r["lab"] == lab and r["state"] == "candidate")
        print(f"pool {lab}: {n} candidate(s)")
    return 0


def check_packet(args):
    """Run the cut-time checks on a packet that is already built, whichever path built it.

    `build_packet` refuses a bad packet at cut time, but a packet assembled by hand never passes
    through it. This is the same two checks, on any packet directory, so the gate holds for every
    path a card can take to the bridge.
    """
    base = args.dir if os.path.isabs(args.dir) else os.path.join(ROOT, args.dir)
    files_dir = os.path.join(base, "files")
    probs = (result_failure_problems(files_dir) + live_line_problems(files_dir)
             + manifest_parity_problems(base))
    for p in probs:
        print("PACKET_CHECK " + p)
    print(f"PACKET_CHECK {'FAIL' if probs else 'OK'} {len(probs)} problem(s) in {args.dir}")
    return 1 if probs else 0


def selftest(args):
    """Prove the revision rule both ways: superseded revisions never stall, the newest does."""
    live = live_revisions(["in2-226", "in2-226-r2", "in2-226-r3", "in2-226-r4"],
                          {"in2-226-r3": {"b"}, "in2-226-r4": {"b"}})
    ok1 = live == {"in2-226-r4"}
    print(f"SELFTEST newest revision on the bridge wins: {sorted(live)} -> {'PASS' if ok1 else 'FAIL'}")
    live2 = live_revisions(["1ns-400"], {"1ns-400": {"b"}})
    ok2 = live2 == {"1ns-400"}
    print(f"SELFTEST a single card is its own newest: {sorted(live2)} -> {'PASS' if ok2 else 'FAIL'}")
    live3 = live_revisions(["in2-300", "in2-300-r2"], {})
    ok3 = live3 == {"in2-300-r2"}
    print(f"SELFTEST no packet yet: the newest named is watched: {sorted(live3)} -> "
          f"{'PASS' if ok3 else 'FAIL'}")
    live4 = live_revisions(["in2-226-r3", "in2-226-r4"], {"in2-226-r4": {"b"}})
    ok4 = live4 == {"in2-226-r4"}
    live5 = live_revisions(["in2-226-r3"], {"in2-226-r3": {"b"}, "in2-226-r4": {"b"}})
    ok5 = live5 == {"in2-226-r4"}
    print(f"SELFTEST a packet on the bridge supersedes an older ledger row: {sorted(live5)} -> "
          f"{'PASS' if ok5 else 'FAIL'}")
    print(f"SELFTEST a genuinely unclaimed newest revision stays live: {sorted(live4)} -> "
          f"{'PASS' if ok4 else 'FAIL'}")
    ok6, ok7 = selftest_live_line()
    return 0 if (ok1 and ok2 and ok3 and ok4 and ok5 and ok6 and ok7) else 1

def selftest_live_line():
    """Prove the fixture-time rule both ways: a query before its sample is refused, at it is not."""
    import tempfile
    bad_text = (
        "var live = PresentSampler()\n"
        "live.noteSubmit(issued: 1.0, completed: 1.25)\n"
        "if case .success(let line) = live.heartbeatOutcome(now: 1.0) {\n"
        '    check("a live sample prints the line", line == "[gorav] present p95=250.0 over 10 s")\n'
        "}\n")
    with tempfile.TemporaryDirectory() as td:
        bad = os.path.join(td, "bad", "Sources", "run", "HEARTBEATSILENCE-tests.swift")
        os.makedirs(os.path.dirname(bad))
        open(bad, "w", encoding="utf-8").write(bad_text)
        refused = live_line_problems(os.path.join(td, "bad"))
        ok6 = len(refused) == 1
        print(f"SELFTEST a live-line check that queries before its sample completed is refused: "
              f"{len(refused)} problem(s) -> {'PASS' if ok6 else 'FAIL'}")
        if refused:
            print("    " + refused[0])
        good = os.path.join(td, "good", "Sources", "run", "HEARTBEATSILENCE-tests.swift")
        os.makedirs(os.path.dirname(good))
        open(good, "w", encoding="utf-8").write(bad_text.replace("now: 1.0", "now: 1.5"))
        allowed = live_line_problems(os.path.join(td, "good"))
        ok7 = allowed == []
        print(f"SELFTEST the same check querying at or after completion is allowed: "
              f"{len(allowed)} problem(s) -> {'PASS' if ok7 else 'FAIL'}")
        for p in allowed:
            print("    " + p)
        # a check that expects a refusal at an early now is not this class and stays allowed
        refusal = os.path.join(td, "refusal", "Sources", "run", "R-tests.swift")
        os.makedirs(os.path.dirname(refusal))
        open(refusal, "w", encoding="utf-8").write(
            bad_text.replace("if case .success(let line)", "if case .failure(let why)")
            .replace('line == "[gorav] present p95=250.0 over 10 s"', "why == .noSample"))
        quiet = live_line_problems(os.path.join(td, "refusal"))
        ok8 = quiet == []
        print(f"SELFTEST a check that expects a refusal at an early now is left alone: "
              f"{len(quiet)} problem(s) -> {'PASS' if ok8 else 'FAIL'}")
        ok9, ok10 = selftest_manifest_parity(td)
    return ok6, (ok7 and ok8 and ok9 and ok10)


def selftest_manifest_parity(td):
    """Prove the parity gate both ways: a matching manifest passes, a broken one is refused."""
    def make(name, manifest_rows, disk_files):
        packet = os.path.join(td, name)
        for rel, text in disk_files.items():
            p = os.path.join(packet, "files", rel)
            os.makedirs(os.path.dirname(p), exist_ok=True)
            open(p, "w", encoding="utf-8").write(text)
        lines = ["path\tbytes\tsha256\trole"]
        for rel, text in manifest_rows.items():
            lines.append(f"{rel}\t{len(text)}\t{sha256_file(os.path.join(packet, 'files', rel)) if rel in disk_files else '0'*64}\tpayload")
        open(os.path.join(packet, "MANIFEST.tsv"), "w", encoding="utf-8").write("\n".join(lines) + "\n")
        return packet
    good = make("parity-ok", {"a.py": "one\n", "b/c.txt": "two\n"},
                {"a.py": "one\n", "b/c.txt": "two\n"})
    ok9 = manifest_parity_problems(good) == []
    print(f"SELFTEST a manifest that names exactly the files on disk passes: "
          f"{len(manifest_parity_problems(good))} problem(s) -> {'PASS' if ok9 else 'FAIL'}")
    broken = make("parity-broken", {"a.py": "one\n", "gone.pyc": "x"},
                  {"a.py": "one\n", "__pycache__/a.cpython-310.pyc": "x"})
    bad = manifest_parity_problems(broken)
    ok10 = len(bad) >= 3
    print(f"SELFTEST a manifest with a missing row, an unrowed file and a cache entry is refused: "
          f"{len(bad)} problem(s) -> {'PASS' if ok10 else 'FAIL'}")
    for p in bad:
        print("    " + p)
    return ok9, ok10


def main(argv):
    ap = argparse.ArgumentParser(description="automatic lab feed")
    ap.add_argument("--product", help="product tree (gorav checkout or snapshot)")
    sub = ap.add_subparsers(dest="cmd", required=True)
    for name in ("mine", "cut", "intake", "measure", "round", "status", "propose",
                 "capacity", "ask", "selftest"):
        p = sub.add_parser(name)
        p.add_argument("--product", help="product tree (gorav checkout or snapshot)")
    rj = sub.add_parser("reject")
    rj.add_argument("card")
    rj.add_argument("--reason", required=True)
    pp = sub.add_parser("propose")
    pp.add_argument("--card", default="")
    pp.add_argument("--product", help="product tree")
    p = sub.add_parser("recut")
    p.add_argument("card")
    p.add_argument("--missing", default="")
    p.add_argument("--product", help="product tree")
    cp = sub.add_parser("check-packet")
    cp.add_argument("dir")
    args = ap.parse_args(argv)
    if args.cmd == "mine":
        return mine(args)
    if args.cmd == "cut":
        return cut(args)
    if args.cmd == "propose":
        return propose(args)
    if args.cmd == "reject":
        return reject(args)
    if args.cmd == "capacity":
        return capacity(args)
    if args.cmd == "selftest":
        return selftest(args)
    if args.cmd == "ask":
        return ask(args)
    if args.cmd == "recut":
        return recut(args)
    if args.cmd == "check-packet":
        return check_packet(args)
    if args.cmd == "intake":
        return intake(args)
    if args.cmd == "measure":
        measure(args)
        return 0
    if args.cmd == "round":
        return round_(args)
    if args.cmd == "status":
        return status(args)
    return 2


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
