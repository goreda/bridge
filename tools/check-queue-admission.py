#!/usr/bin/env python3
"""check-queue-admission.py - a packet may not enter the queue unless its landing has an input.

    check-queue-admission.py [PACKET_DIR ...]        (default: every packet under packets/*/*)

The failure this exists for, measured 2026-12-27: three packets sat in the queue for a day with `verdict=unrecorded`,
and none of them carried a patch. `tools/land-patch.sh PATCH MSGFILE` had no input for any of them - the queue was
recording a step whose input does not exist. A missing cron is a scheduling problem; a step with no input is a record
that cannot become true, however often it is run.

Four refusals, named:

    NO_ASSERT          LANDING.txt carries no `assert` line, so there is no proof to run
    NO_PATCH_OR_KIND   no *.patch in the packet, and the packet does not declare itself a report
    NO_INTEGRATOR      no integrator or no target tree, so nobody owns the landing
    NO_PIN             files/pins.tsv is absent or carries no row

Exit 0 when every packet is admitted, 1 when any is refused, 2 when there is nothing to read.

A packet that cannot run says so, and the saying is part of the verdict (main, 2026-12-29 10:09). `run.sh` is the
mechanical half; `runnable=no reason=<...>` in TASK.md or BATCH.md is the half a task packet carries. A packet with
neither prints NOT_RUNNABLE_UNSTATED and is refused - silence is not a state. A packet that does declare it prints
QUEUE_NOT_RUNNABLE with its reason and is counted in `not_runnable` on the verdict line. And a packet whose TASK.md and
BATCH.md name different cards prints QUEUE_CONTRADICTS with both sentences and is refused as CONTRADICTS_SELF: a packet
that cannot say which of its own sentences is the card has not been cut yet.

A refusal on a card whose DISPATCH status is closed (declined-at-base, withdrawn, superseded, retired, void, refused)
prints QUEUE_CLOSED_RED, is counted in `closed_red` with its status named beside the number, and does not enter the
verdict or the refusal ledger: a declined card carries no patch because that is what declining means, and an age on a
state that can never change is not a measure of anything. A refusal on any other card - including a card with no
DISPATCH row - enters the verdict.

A refusal is a state, not an event: it is aged. `check-refused-age.py` beside this gate keeps the first time each packet
was refused and prints a finding once that age passes the limit main set (12 hours, 2026-12-27 18:46):

    REFUSED_FINDING surface=.. packet=.. codes=.. age_h=.. limit_h=.. refusals=.. synthetic=.. reason=..

A finding does not change this gate's exit code - the refusal already reds it, and a second red for being old would
teach the reader that age is a different fault instead of the same one left unanswered.

Per rule 23 the tool announces itself in one machine-readable line:

    verdict=<OK|RED|GAP> queue_admission packets=<n> ok=<n> red=<n> base=<the tree it read>
"""
import glob
import hashlib
import os
import re
import subprocess
import sys

# The rule starts on the day it was written and is not applied backwards: 1134 of the 1140 packets already in the tree
# predate it, and a gate that reds the whole tree teaches the reader to skip it. Those are counted as `legacy`, which is
# a number, not a pass - the same shape rule 35 uses for its own date.
ADMIT_SINCE = (2026, 12, 27)

CODES = ("NO_ASSERT", "NO_PATCH_OR_KIND", "NO_INTEGRATOR", "NO_PIN")

# A refusal is not a wall: each code says what completes it. "Refused" on its own tells a cutter nothing and teaches
# them to route around the gate.
FIX = {
    "NO_ASSERT": "add an `assert` line to LANDING.txt naming the proof the landing must make true",
    "NO_PATCH_OR_KIND": "ship the patch as *.patch in the packet, or declare `\"kind\": \"report\"` in SPEC.json with the reason there is no patch",
    "NO_INTEGRATOR": "name the integrator and the target tree (SPEC.json fields, or `integrator` and `target file` in PIN.txt)",
    "NO_PIN": "add a files/pins.tsv row naming the base commit and the file it pins",
    "NOT_RUNNABLE_UNSTATED": "a packet that cannot run must say so: `runnable=no reason=<...>` in TASK.md, or carry run.sh",
    "CONTRADICTS_SELF": "TASK.md and BATCH.md name different cards: make the packet say one thing",
}


def read(path):
    try:
        return open(path, encoding="utf-8", errors="replace").read()
    except OSError:
        return ""


def cut_date(pdir):
    for part in pdir.split(os.sep):
        m = re.match(r"^dia-(\d{4})(\d{2})(\d{2})-", part)
        if m:
            return tuple(int(x) for x in m.groups())
    return None


def declared_report(pdir):
    """A packet with no patch must say it is a report - by its own name (the repo's `report-` prefix) or in its text."""
    if os.path.basename(pdir.rstrip("/")).startswith("report-"):
        return True
    for name in ("SPEC.json", "SPEC.md", "TASK.md"):
        text = read(os.path.join(pdir, name))
        if not text:
            continue
        low = text.lower()
        # exact kinds only: "report-and-gate" carries a gate change, so it needs a patch like any change does.
        if re.search(r'"kind"\s*:\s*"report(-only)?"', low):
            return True
        if "kind: report" in low or "kind - report" in low:
            return True
    return False


DELIVERS = re.compile(r"^[ \t]*delivers:[ \t]*(\S[^\n]*)$", re.I | re.M)


def declared_delivery(pdir):
    """A task card cut before the lab writes anything says where its landing input will come from, by name.

    Measured 2026-12-29: this gate had never admitted a task card. Since the rule's date (2026-12-27) the two packets
    in the tree that carry no patch both left the judgement by another door - one as `not_runnable`, one as
    `closed_red` - so `ok=1` had only ever come from a packet that shipped its own patch. A rule that refuses the
    legitimate work it was written beside is not a rule, it is a wall: the desk cuts a card, the lab writes the patch,
    and at cut time there is nothing to carry but the name of what will come.

    So the packet may say `delivers: <what the landing will receive, and from where>` in TASK.md or SPEC.md. It is not
    a claim that a patch exists; it is the statement of where the landing's input comes from, and it is checked like
    any other sentence: an empty `delivers:` says nothing and is refused.

    A card that says this and never receives its delivery does not become runnable by saying it. queue-state.py prints
    it as `awaiting-delivery`, by name, so a promise that is not kept is a number on the round line and not a silence.
    """
    for name in ("TASK.md", "SPEC.md", "SPEC.json"):
        text = read(os.path.join(pdir, name))
        if not text:
            continue
        m = DELIVERS.search(text)
        if m and m.group(1).strip():
            return m.group(1).strip()
    return ""


def has_integrator_and_tree(pdir):
    spec = read(os.path.join(pdir, "SPEC.json"))
    if spec:
        low = spec.lower()
        if '"integrator"' in low and '"target_tree"' in low:
            return True
    for name in ("SPEC.md", "TASK.md", "PIN.txt"):
        text = read(os.path.join(pdir, name))
        if not text:
            continue
        low = text.lower()
        if ("integrator" in low and ("target tree" in low or "target_tree" in low or "target file" in low)):
            return True
    return False


def carried_patches(pdir):
    """The patches a packet carries: its own MANIFEST first, the shallow globs after.

    The glob was a guess about layout - `*.patch` and `files/*.patch` only - so a real packet with five patches at
    files/fixtures/ read as carrying none and was refused as NO_PATCH_OR_KIND (measured 2026-12-28 on
    packets/dia-20261225-0801/implement-the-landing-helper-can-land-a-move). The manifest is the packet's own
    statement of its payload: a row naming a .patch is a patch at whatever depth, provided the file is really there
    and the path stays inside the packet.
    """
    found = set(glob.glob(os.path.join(pdir, "*.patch"))) | set(glob.glob(os.path.join(pdir, "files", "*.patch")))
    man = os.path.join(pdir, "MANIFEST.tsv")
    if os.path.isfile(man):
        for line in open(man, encoding="utf-8", errors="replace"):
            if not line.strip() or line.startswith("#"):
                continue
            for cell in line.split("\t"):
                c = cell.strip().strip("`")
                if not c.endswith(".patch") or c.startswith("/") or ".." in c:
                    continue
                full = os.path.join(pdir, c)
                if os.path.isfile(full):
                    found.add(full)
    return sorted(found)


def check(pdir):
    """(codes, carried) - carried is "patch" or "report", the route the packet took through the gate."""
    codes = []
    landing = read(os.path.join(pdir, "LANDING.txt"))
    if not any(line.strip().startswith("assert ") for line in landing.splitlines()):
        codes.append("NO_ASSERT")
    patches = carried_patches(pdir)
    delivered = "" if patches else declared_delivery(pdir)
    carried = "patch" if patches else ("report" if declared_report(pdir) else ("delivery" if delivered else ""))
    if not patches and not carried:
        codes.append("NO_PATCH_OR_KIND")
    if not has_integrator_and_tree(pdir):
        codes.append("NO_INTEGRATOR")
    pins = read(os.path.join(pdir, "files", "pins.tsv"))
    rows = [ln for ln in pins.splitlines()[1:] if ln.strip()]
    if not rows:
        codes.append("NO_PIN")
    return codes, carried


def tree_id(root):
    """A stable name for the tree that was read, so the verdict line says what it measured."""
    head = os.path.join(root, ".git", "HEAD")
    if os.path.isfile(head):
        try:
            ref = open(head, encoding="utf-8").read().strip().split()[-1]
            packed = os.path.join(root, ".git", ref)
            if os.path.isfile(packed):
                return open(packed, encoding="utf-8").read().strip()[:12]
            if os.path.isfile(os.path.join(root, ".git", "refs", "heads", ref)):
                return open(os.path.join(root, ".git", "refs", "heads", ref), encoding="utf-8").read().strip()[:12]
        except OSError:
            pass
    return hashlib.sha256(os.path.abspath(root).encode()).hexdigest()[:12]


def added_packets(root):
    """The packet directories this push adds, from origin/main...HEAD. A push judges what it carries, not the tree:
    judging all 1140 would refuse every push for the sins of packets that landed weeks ago."""
    try:
        out = subprocess.run(["git", "-C", root, "diff", "--name-only", "--diff-filter=A", "origin/main...HEAD"],
                             capture_output=True, text=True)
    except OSError:
        return []
    dirs = set()
    for line in out.stdout.splitlines():
        parts = line.split("/")
        if len(parts) >= 4 and parts[0] == "packets":
            dirs.add(os.path.join(root, parts[0], parts[1], parts[2]))
    return sorted(dirs)


def write_log(root, judged, ok, red, legacy, by_patch, by_report, by_delivery):
    """One line per run, outside the repository: a measurement record must not make the tree dirty during a push."""
    log = os.environ.get("QUEUE_ADMISSION_LOG", os.path.expanduser("~/.cache/bridge-queue-admission.tsv"))
    try:
        os.makedirs(os.path.dirname(log), exist_ok=True)
        new = not os.path.exists(log)
        with open(log, "a", encoding="utf-8") as fh:
            if new:
                fh.write("at\tbase\tjudged\tok\tred\tlegacy\tby_patch\tby_report\tby_delivery\n")
            fh.write("%s\t%s\t%d\t%d\t%d\t%d\t%d\t%d\t%d\n"
                     % (__import__("datetime").datetime.now().isoformat(timespec="seconds"),
                        tree_id(root), judged, ok, red, legacy, by_patch, by_report, by_delivery))
    except OSError as exc:
        print("QUEUE_ADMISSION_LOG_NOT_WRITTEN %s" % exc)


def record_and_judge(refusals, full_run):
    """The age of a refusal is a property of the refusal, not of the run that noticed it. The ledger lives outside the
    tree for the reason the counter does: a file written inside the tree dirties the push that wrote it. A clock that
    cannot run says so in a line rather than passing quietly, because a rule nobody has watched fire is still an
    intention."""
    tool = os.path.join(os.path.dirname(os.path.abspath(__file__)), "check-refused-age.py")
    if not os.path.isfile(tool):
        print("QUEUE_REFUSED_AGE_UNMEASURED no check-refused-age.py beside this gate, so no refusal here has an age")
        return 0, 0.0
    cmd = [sys.executable, tool] + (["--full-run"] if full_run else [])
    payload = "".join("queue_admission\t%s\t%s\t%s\n" % row for row in refusals)
    try:
        run = subprocess.run(cmd, input=payload, capture_output=True, text=True)
    except OSError as exc:
        print("QUEUE_REFUSED_AGE_UNMEASURED %s" % exc)
        return 0, 0.0
    sys.stdout.write(run.stdout)
    if run.returncode != 0:
        last = (run.stderr.strip().splitlines() or [""])[-1][:200]
        print("QUEUE_REFUSED_AGE_UNMEASURED rc=%d %s" % (run.returncode, last))
        return 0, 0.0
    found = re.search(r"findings=(\d+)", run.stdout)
    age = re.search(r"oldest_h=([\d.]+)", run.stdout)
    return (int(found.group(1)) if found else 0), (float(age.group(1)) if age else 0.0)


# A card that can never be judged again keeps its refusal visible but out of the verdict, on the same reasoning the
# reproduces gate uses (main, 2026-12-29 09:45 and 09:47): a declined card carries no patch because that is what
# declining means, so refusing it forever would turn this gate back into one that reds at everything. Its record is its
# DISPATCH row and its line in RETURNS-1NS.md. Only a status read here can excuse a refusal - no file, nothing excused.
CLOSED = ("declined-at-base", "withdrawn", "superseded", "retired", "void", "refused")
LANDED = ("landed",)


def dispatch_status(root):
    """card -> status from docs/DISPATCH.tsv under root, or None when that file cannot be read."""
    path = os.path.join(root, "docs", "DISPATCH.tsv")
    try:
        text = open(path, encoding="utf-8", errors="replace").read()
    except OSError:
        return None
    lines = text.splitlines()
    if not lines:
        return None
    head = lines[0].split("\t")
    try:
        ci, si = head.index("card"), head.index("status")
    except ValueError:
        return None
    out = {}
    for line in lines[1:]:
        parts = line.split("\t")
        if len(parts) <= max(ci, si):
            continue
        card, status = parts[ci].strip(), parts[si].strip()
        if card:
            out[card] = status
    return out


RUNNABLE_LINE = re.compile(r"^\s*runnable\s*[=:]\s*(yes|no)\b[ \t]*(.*)$", re.M | re.I)


def runnability(pdir):
    """(state, reason) - "runnable", "not_runnable", or "unstated".

    main, 2026-12-29 10:09: a packet that cannot run must SAY SO, and the reason is what the reader needs - "not
    runnable" alone is the silence this replaced. `run.sh` is the mechanical half; the `runnable=` line is the half a
    packet without one carries. A packet with neither is unstated, and unstated is red: it is not a state, it is the
    absence of one.
    """
    if os.path.isfile(os.path.join(pdir, "run.sh")):
        return "runnable", ""
    text = "".join(read(os.path.join(pdir, n)) for n in ("TASK.md", "BATCH.md", "SPEC.md", "SPEC.json"))
    m = RUNNABLE_LINE.search(text)
    if not m:
        return "unstated", "no run.sh and no `runnable=` line"
    if m.group(1).lower() == "yes":
        return "unstated", "says runnable=yes and carries no run.sh"
    reason = m.group(2).strip()
    if reason.lower().startswith("reason"):
        reason = reason.split("=", 1)[1].strip() if "=" in reason else reason[6:].strip()
    if not reason:
        return "unstated", "says runnable=no with no reason"
    return "not_runnable", reason


def task_batch_conflict(pdir):
    """(task_sentence, batch_sentence) when TASK.md and BATCH.md disagree about the card, else None.

    main, 2026-12-29 10:09: two files in one packet naming different cards mean the packet does not know which
    sentence is the card. Compared mechanically - the title line and the `runnable=` line - because that is what the
    files declare, not what a reader infers from their prose.
    """
    a, b = read(os.path.join(pdir, "TASK.md")), read(os.path.join(pdir, "BATCH.md"))
    if not a or not b:
        return None

    def title(t):
        for line in t.splitlines():
            if line.startswith("# "):
                return line[2:].strip()
        return ""

    def runline(t):
        m = RUNNABLE_LINE.search(t)
        return m.group(0).strip() if m else ""

    for f in (title, runline):
        x, y = f(a), f(b)
        if x != y:
            return (x or "(none)", y or "(none)")
    return None


STAMP_DIR = re.compile(r"^dia-\d{8}-\d{4}$")


def packets_in(d):
    """The packet inside an argument, never the container that holds it.

    `packets/<stamp>/<card>` is the layout: the stamp directory is where a packet sits, not the packet. Judged by its
    own basename it became a SECOND identity for the same bytes, so a refusal recorded while the gate discovered
    packets (card name) and one recorded when the same packet was named on the command line (stamp name) were two
    ledger rows - and a run that saw one of them cleared the other, printing REFUSED_CLEARED for a packet the run had
    just refused under another name. main, 2026-12-29 09:45: a line that says it cleared a packet names THAT packet.
    """
    name = os.path.basename(d.rstrip("/"))
    kids = sorted(os.listdir(d)) if os.path.isdir(d) else []
    kids = [os.path.join(d, k) for k in kids if os.path.isdir(os.path.join(d, k))]
    if STAMP_DIR.match(name) and kids:
        return kids
    return [d]


def main(argv):
    root = os.getcwd()
    full_run = "--ref" not in argv
    if "--ref" in argv:
        argv = [a for a in argv if a != "--ref"]
        dirs = argv[1:] or added_packets(root)
        if not dirs:
            write_log(root, 0, 0, 0, 0, 0, 0, 0)
            # AN EMPTY SCOPE IS NOT A PASS (main, 2026-12-31): a run that judged no packet prints what it looked for
            # and what it found, and its verdict word says measured-nothing. It used to print verdict=OK over
            # packets=0, which reads exactly like a clean run in the pass line.
            print("QUEUE_ADMISSION_NOTHING_TO_MEASURE verdict=nothing packets=0 judged=0 ok=0 red=0 legacy=0 "
                  "by_patch=0 by_report=0 by_delivery=0 base=%s - no packet in this scope, so nothing was admitted "
                  "and nothing was refused" % tree_id(root))
            return 0
    else:
        dirs = argv[1:] or sorted(
            d for d in glob.glob(os.path.join(root, "packets", "*", "*")) if os.path.isdir(d))
    dirs = [p for d in dirs for p in packets_in(d)]
    if not dirs:
        print("verdict=GAP queue_admission packets=0 no packet directory to read base=%s" % tree_id(root))
        return 2
    ok = red = legacy = 0
    by_patch = by_report = by_delivery = 0
    refusals = []
    unknown = []
    closed = {}
    landed_packets = []
    not_runnable = 0
    statuses = dispatch_status(root)
    if statuses is None:
        print("QUEUE_CLOSED_UNKNOWN docs/DISPATCH.tsv is not readable from %s, so no card can be shown closed and every "
              "refusal counts in the verdict" % root)
    for d in dirs:
        name = os.path.basename(d.rstrip("/"))
        when = cut_date(d)
        if when is None:
            # A packet whose date cannot be read is UNKNOWN, not judged (main, 2026-12-29). It used to fall through
            # to check() and count as a judgement, which put 110 old-layout directories in the same population as
            # rule-era packets and made `judged` mean two things. None is a state of the reader, not a property of
            # the packet: it is counted, named, and kept out of the verdict.
            unknown.append(name)
            print("QUEUE_UNKNOWN %-58s no readable cut date, so this run did not judge it" % name)
            continue
        if when < ADMIT_SINCE:
            legacy += 1
            continue
        run_state, run_reason = runnability(d)
        if run_state == "not_runnable":
            not_runnable += 1
            print("QUEUE_NOT_RUNNABLE %-55s reason=%s" % (name, run_reason[:200]))
        elif run_state == "unstated":
            print("QUEUE_NOT_RUNNABLE %-55s unstated: %s" % (name, run_reason))
        conflict = task_batch_conflict(d)
        if conflict:
            print("QUEUE_CONTRADICTS %-56s task=%r batch=%r" % (name, conflict[0][:80], conflict[1][:80]))
        codes, carried = check(d)
        if run_state == "unstated":
            codes = codes + ["NOT_RUNNABLE_UNSTATED"]
        if conflict:
            codes = codes + ["CONTRADICTS_SELF"]
        if codes:
            status = (statuses or {}).get(name, "")
            # A landed card is the opposite of a closed one (main, 2026-12-31 13:50): CLOSED means the packet will
            # never be applied, and `landed` means it was. Putting them in one bucket would make closed_red a bag
            # that hides the number worth seeing - how many packets belong to cards that already landed and carry
            # no patch. It gets its own counter and never enters rc, but it is counted, so it stays visible.
            if status in LANDED:
                landed_packets.append((name, ",".join(codes)))
                print("QUEUE_LANDED %-58s status=%s, counted for the record, not in rc: %s"
                      % (name, status, ",".join(codes)))
                continue
            if status in CLOSED:
                closed[status] = closed.get(status, 0) + 1
                print("QUEUE_CLOSED_RED %-57s status=%s, counted for the record, not in rc: %s"
                      % (name, status, ",".join(codes)))
                continue
            red += 1
            print("QUEUE_REFUSED %-58s %s" % (name, ",".join(codes)))
            for code in codes:
                print("  %-18s %s" % (code, FIX.get(code, "")))
            refusals.append((name, ",".join(codes), " | ".join(FIX.get(code, "") for code in codes)))
        else:
            ok += 1
            by_patch += carried == "patch"
            by_report += carried == "report"
            by_delivery += carried == "delivery"
            print("QUEUE_ADMITTED %-57s %s" % (name, carried))
    n_closed = sum(closed.values())
    scope = ", ".join("%s=%d" % (k, closed[k]) for k in sorted(closed))
    closed_part = (" closed_red=%d (%s; counted for the record, not in rc)" % (n_closed, scope)) if n_closed else ""
    landed_part = (" landed=%d (a card that landed, its packet carries no patch; counted, not in rc)" % len(landed_packets)) if landed_packets else ""
    print("QUEUE_ADMISSION packets=%d judged=%d ok=%d red=%d legacy=%d unknown=%d not_runnable=%d%s%s by_patch=%d "
          "by_report=%d by_delivery=%d"
          % (len(dirs), ok + red + n_closed, ok, red, legacy, len(unknown), not_runnable, closed_part, landed_part,
             by_patch, by_report, by_delivery))
    if ok + red + n_closed + len(landed_packets) != len(dirs) - legacy - len(unknown):
        print("QUEUE_ADMISSION_GAP packets=%d legacy=%d unknown=%d ok=%d red=%d closed_red=%d do not add up, so this "
              "run cannot be read" % (len(dirs), legacy, len(unknown), ok, red, n_closed))
        return 2
    if unknown:
        # A NUMBER WITHOUT ITS POPULATION IS NOISE, NOT A FINDING (main, 2026-12-30 10:05), and a population typed into
        # the source is wrong a week later (10:06): the desk's 1,131 was a snapshot taken on 29 Dec and the tree held
        # 1,140 this morning. So every count here is computed at run time, at the level it is counted at, and the two
        # levels are printed side by side rather than as one number.
        import re as _re
        _cut = sorted({os.path.dirname(d.rstrip("/")) for d in dirs})
        _dated = [c for c in _cut if _re.match(r"^dia-\d{8}-\d{4}$", os.path.basename(c))]
        _undated = [c for c in _cut if c not in _dated]
        _names = [os.path.basename(c) for c in _undated]
        _fam_nnn = sum(1 for c in _undated if _re.match(r"^\d{3,4}[a-z]?-", os.path.basename(c)))
        _fam_w = sum(1 for c in _undated if _re.match(r"^[wW]-", os.path.basename(c)))
        print("QUEUE_UNKNOWN_PACKETS %d of %d carry no readable cut date, so they enter no verdict: %s"
              % (len(unknown), len(dirs), ", ".join(sorted(unknown)[:8]) + (" ..." if len(unknown) > 8 else "")))
        print("QUEUE_UNKNOWN_POPULATION population=card directories under packets/<stamp>/<card>/ counted by this gate=%d "
              "unknown=%d | cut-dir level, counted at packets/<stamp>: cut_dirs=%d dated=%d undated=%d "
              "dated_regime_start=%s undated_range_by_name=%s..%s families=NNN(N)x-<slug>:%d w-/W-<slug>:%d | "
              "this is a BASELINE of directories that predate the dated regime, not a live risk: no verdict is drawn "
              "from them and no cut date is invented for them"
              % (len(dirs), len(unknown), len(_cut), len(_dated), len(_undated),
                 (os.path.basename(_dated[0]) if _dated else "none"),
                 (sorted(_names)[0] if _names else "none"), (sorted(_names)[-1] if _names else "none"), _fam_nnn, _fam_w))
    write_log(root, ok + red + n_closed, ok, red, legacy, by_patch, by_report, by_delivery)
    findings, oldest_h = record_and_judge(refusals, full_run)
    # THE VERDICT LINE CARRIES THE VERDICT (main, 2026-12-28 16:23): the exit reads `red`, and this line also printed
    # findings= and oldest_h= - a count and an age that cannot move it. They are the refusal record this run wrote, so
    # they get their own line and their own name, and the verdict line carries the code the process returns.
    print("QUEUE_ADMISSION_RECORD findings=%d oldest_h=%.1f - the refusal record this run wrote; bookkeeping, and it "
          "does not move the verdict, which reads red" % (findings, oldest_h))
    if red == 0 and (ok + red + n_closed) == 0:
        # The same rule one branch up: directories were read and none of them was judged, so this run measured
        # nothing and says so instead of printing OK over judged=0.
        print("QUEUE_ADMISSION_NOTHING_TO_MEASURE verdict=nothing packets=%d judged=0 ok=0 red=0 not_runnable=%d%s "
              "legacy=%d base=%s - %d packet director%s read, none judged"
              % (len(dirs), not_runnable, closed_part, legacy, tree_id(root), len(dirs),
                 'y' if len(dirs) == 1 else 'ies'))
        return 0
    print("verdict=%s queue_admission packets=%d judged=%d ok=%d red=%d not_runnable=%d%s legacy=%d base=%s exit=%d"
          % ("OK" if red == 0 else "RED", len(dirs), ok + red + n_closed, ok, red, not_runnable, closed_part, legacy,
             tree_id(root), 0 if red == 0 else 1))
    return 0 if red == 0 else 1


if __name__ == "__main__":
    sys.exit(main(sys.argv))
