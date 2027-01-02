#!/usr/bin/env python3
"""A card's acceptance section names the packet directory it is the acceptance of.

Why: on 2026-12-30 the same card was re-cut three times, and each re-cut copied the previous TASK.md. The third cut
(`dia-20261230-1258`) carried three sentences about itself that its own bytes refuted: a "corrected at 11:25" that
belongs to the 11:24 cut, a header line claiming the acceptance sentence names its directory, and a measured-at line
claiming the same. The acceptance section named no directory at all - and the re-cut existed BECAUSE the previous
acceptance named the wrong one. A copied sentence carries the copied directory's defects.

So the rule is measured here, per packet:

  the acceptance section (the same headings check-card-acceptance.py accepts) must contain the packet's own
  directory name (`dia-YYYYMMDD-HHMM`), and must not contain another packet's.

Scope: `--changed` reads the packet directories this push adds or changes; `--all` is a census that prints the count
and refuses nothing from history; positional arguments check exactly those directories.

Usage: check-acceptance-names-its-directory.py [--changed|--all] [packet-dir ...]
Exit 0 green, 1 red, 2 the scope could not be read (a gate with no subject is not a gate).
"""
import pathlib
import re
import subprocess
import sys

sys.path.insert(0, str(pathlib.Path(__file__).resolve().parent))
import card_identity  # noqa: E402
import gatebase  # noqa: E402

ROOT = pathlib.Path(__file__).resolve().parent.parent
HEADING = re.compile(r"^(#+)\s*(acceptance|definition of done|done means|done when|acceptance criterion)\b", re.I)
ANY_HEADING = re.compile(r"^(#+)\s")
BLOCK = re.compile(r"\bdia-\d{8}-\d{4}\b")


def acceptance_section(text):
    lines = text.split("\n")
    start = None
    level = 0
    for i, line in enumerate(lines):
        m = HEADING.match(line.strip())
        if m:
            start, level = i, len(m.group(1))
            break
    if start is None:
        return None
    out = [lines[start]]
    for line in lines[start + 1:]:
        m = ANY_HEADING.match(line.strip())
        if m and len(m.group(1)) <= level:
            break
        out.append(line)
    return "\n".join(out)


def packet_dirs_changed():
    base = None
    for name in ("CUT_BASE_SHA", "GATE_BASE_SHA"):
        import os
        if os.environ.get(name):
            base = os.environ[name]
            break
    if base is None:
        import os
        ref = os.environ.get("CUT_BASE_REF", "origin/main")
        r = subprocess.run(["git", "rev-parse", ref], capture_output=True, text=True, cwd=str(ROOT))
        if r.returncode != 0:
            return None
        base = r.stdout.strip()
    r = subprocess.run(["git", "diff", "--name-only", "%s...HEAD" % base, "--", "packets/"],
                       capture_output=True, text=True, cwd=str(ROOT))
    if r.returncode != 0:
        return None
    dirs = set()
    for line in r.stdout.split("\n"):
        p = line.strip()
        if not p:
            continue
        parts = p.split("/")
        if len(parts) >= 3:
            dirs.add("/".join(parts[:3]))
    return sorted(dirs)


def check(d):
    base = ROOT / d
    if not base.is_dir():
        base = pathlib.Path(d)          # an explicit path may be absolute: --changed names repo-relative dirs
    path = base / "TASK.md"
    if not path.is_file():
        path = base / "SPEC.md"
    if not path.is_file():
        return "no_task_file", ""
    text = path.read_text(encoding="utf-8", errors="replace")
    m = BLOCK.search(str(d))
    own = m.group(0) if m else d.rstrip("/").split("/")[-2]
    sec = acceptance_section(text)
    if sec is None:
        return "no_acceptance_section", ""
    named = set(BLOCK.findall(sec))
    if own not in named:
        other = sorted(named - {own})
        if other:
            return "names_another_directory=%s" % ",".join(other), sec.strip().split("\n")[0][:80]
        return "no_directory_named", sec.strip().split("\n")[0][:80]
    return None, ""


def main(argv):
    mode = "--changed"
    explicit = []
    for a in argv:
        if a in ("--changed", "--all"):
            mode = a
        else:
            explicit.append(a.rstrip("/"))
    if explicit:
        targets = explicit
    elif mode == "--changed":
        targets = packet_dirs_changed()
        if targets is None:
            print("ACCEPTANCE_NAMES_DIR_NOT_RUN scope=changed - the base could not be resolved, so no packet was read")
            print("  a gate that cannot resolve its base is red and prints no count")
            return 2
    else:
        # One definition of a card (tools/card_identity.py), so a payload directory is not measured as a card whose
        # acceptance fails to name its own packet.
        targets = sorted({str(p.parent.relative_to(ROOT)) for p in (ROOT / "packets").rglob("TASK.md")
                          if card_identity.is_card(p.parent)[0]})
    if not targets:
        # Nothing to judge is not a refusal and not a pass: a push that adds no packet has no acceptance
        # section to read, and refusing it would stop work this rule has nothing to say about. The value
        # names itself so a reader cannot mistake it for a green.
        print("ACCEPTANCE_NAMES_DIR_NOT_APPLICABLE packets=0 judged=0 scope=%s - no packet directory in scope, so "
              "nothing was measured and nothing was judged" % mode)
        return 0
    # --changed and explicit paths go through the same definition as the census (tools/card_identity.py): a directory
    # that carries no card identity is not a card whose acceptance can fail. Measured 2026-12-31 14:47: --changed read a
    # payload directory as a card and reddened it for `no_task_file`.
    targets = [d for d in targets if card_identity.is_card(pathlib.Path(d) if pathlib.Path(d).is_dir() else ROOT / d)[0]]
    if not targets:
        print("ACCEPTANCE_NAMES_DIR_NOT_APPLICABLE packets=0 judged=0 scope=%s - no card directory in scope after the shared card definition, "
              "so nothing was measured and nothing was judged" % mode)
        return 0
    bad = []
    for d in targets:
        reason, head = check(d)
        if reason:
            bad.append((d, reason, head))
    # 2027-01-02 (main, 09:39): this gate reddened a card cut on 2026-12-21 for a rule that came in on 2026-12-27,
    # while check-card-acceptance.py passed the same card on the same day. Two gates answering one card differently
    # is the defect, and the fix is not to rewrite the card: history is not rewritten to a rule it predates. A packet
    # whose directory names a date before CUT_RULE_FROM is BASELINED - counted, named, and printed on a line that is
    # not red - and a packet cut on or after that date is judged exactly as before, which is the arm that keeps this
    # from becoming a gate that excuses everything.
    baselined = []
    if mode != "--all":
        judged = []
        for d, reason, head in bad:
            where = pathlib.Path(d) if pathlib.Path(d).is_dir() else ROOT / d
            if not gatebase.is_new_cut(where):
                baselined.append((d, reason, gatebase.cut_date(where)))
            else:
                judged.append((d, reason, head))
        bad = judged
        for d, reason, cut in baselined:
            print("ACCEPTANCE_NAMES_DIR_BASELINED_BY_DATE %s %s - cut %s, before %s when the rule came in; the card is "
                  "counted and not rewritten to a rule it predates" % (d, reason, cut, gatebase.CUT_RULE_FROM))
    if bad and mode != "--all":
        for d, reason, head in bad:
            print("ACCEPTANCE_NAMES_DIR_RED %s %s%s" % (d, reason, (" head=%r" % head) if head else ""))
        # The last line of a red run says RED. It used to say _OK with bad=1, and the pusher reads the last
        # line's verdict class: a gate that measured a refusal announced it with a pass word.
        print("ACCEPTANCE_NAMES_DIR_RED ok=%d baselined=%d bad=%d scope=%s"
              % (len(targets) - len(bad) - len(baselined), len(baselined), len(bad), mode))
        return 1
    if mode == "--all":
        for d, reason, head in bad[:5]:
            print("ACCEPTANCE_NAMES_DIR_LEGACY %s %s" % (d, reason))
        print("ACCEPTANCE_NAMES_DIR_CENSUS ok=%d bad=%d total=%d (history is counted, not refused)"
              % (len(targets) - len(bad), len(bad), len(targets)))
        return 0
    print("ACCEPTANCE_NAMES_DIR_OK ok=%d baselined=%d bad=0 scope=%s"
          % (len(targets) - len(baselined), len(baselined), mode))
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
