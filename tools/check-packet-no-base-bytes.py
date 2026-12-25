#!/usr/bin/env python3
"""Rule 196: a packet carries the card's text, never the base file.

The base file (FrameCadence.swift, app.js, ...) travels to the lab over its own private channel. On the bridge it
raises two problems at once: the disclosure argument, and the question of whether the lab should build its own clone.
A packet that lists a base source file is red; a packet that carries only the card's text, the wanted behaviour and
the acceptance is green.

Usage: check-packet-no-base-bytes.py [packet dir ...]   (default: packets)

This gate and rule 193 (tools/check-packet-carries-base.py) are a pair, and they are meant to fire together on a
withheld-base card that ships the base: this one refuses the bytes in the packet, that one refuses a packet that
names no base blob sha256. Neither alone says what the card must look like - name the base, never ship it (main,
2026-12-24, on the 0315 re-cut).
"""
import os
import pathlib
import subprocess
import sys as _sys

_sys.path.insert(0, str(pathlib.Path(__file__).resolve().parent))
import gatebase  # noqa: E402
import re
import sys

ROOT = pathlib.Path(os.environ.get("CUT_ROOT") or pathlib.Path(__file__).resolve().parent.parent)
SOURCE_EXT = {".swift", ".js", ".mjs", ".ts", ".py"}
HARNESS = re.compile(r"^((check|mutate|gate|arm|run|gen|verify)[-_a-z0-9]*\.py|witness-[a-z0-9_-]+\.swift)$")


def _names_current(packet):
    """True when a queue row or a dispatch row still names this packet as the card.

    Main, 2026-12-23 06:12: a SUPERSEDED.md marker must not become a way to switch this check off. A packet cannot be
    both marked done and still the card: if QUEUE-*.md or docs/DISPATCH.tsv names it without saying superseded or
    closed, the marker buys nothing and the packet is scanned like any other.
    """
    needle = str(packet)
    for name in ("docs/DISPATCH.tsv",):
        f = ROOT / name
        if f.is_file():
            for line in f.read_text(encoding="utf-8", errors="replace").splitlines():
                if needle in line and "superseded" not in line.lower() and "closed" not in line.lower():
                    return True
    for f in sorted(ROOT.glob("QUEUE*.md")):
        for line in f.read_text(encoding="utf-8", errors="replace").splitlines():
            if needle in line and "superseded" not in line.lower() and "closed" not in line.lower():
                return True
    return False


def changed_dirs(base):
    """Only the cut directories this tree adds or changes: the historical corpus does not block a new cut.

    2026-12-25 (main): the base read had no return code check at all, so an unresolvable base produced an empty
    string, files=0, and `PACKET_NO_BASE_BYTES_NOTHING ... did not run` with exit 0 - a gate that did not run being
    a pass on the push path. The base is resolved once and a failed read raises.
    """
    r = subprocess.run(["git", "diff", "--name-only", gatebase.range_args(base), "--", "packets/"],
                       capture_output=True, text=True)
    if r.returncode != 0:
        raise gatebase.BaseUnresolved("git diff %s failed: %s" % (gatebase.range_args(base), (r.stderr or "").strip()[:200]))
    out = r.stdout
    dirty = subprocess.run(["git", "status", "--porcelain", "packets"], capture_output=True, text=True).stdout
    paths = [l for l in out.split("\n") if l.strip()]
    paths += [l.split()[-1] for l in dirty.split("\n") if l.strip()]
    # packet level, not cut level: a cut directory holds several packets and touching one of them must not put its
    # neighbours in scope. (Learned on 2026-12-23: the marker on one 1157 packet pulled the other 1157 packet's
    # twelve pre-rule-196 base-byte files into the cut in hand.)
    dirs = {"/".join(l.split("/")[:3]) for l in paths if l.startswith("packets/") and len(l.split("/")) >= 3}
    # 2026-12-23: a historical packet that gains only its superseded marker is not a cut in hand - but only when no
    # queue or dispatch row still calls it the card. A gate that can be switched off by the thing it checks is not a
    # gate; this is the one narrow exception and it says so by name in the log.
    marker_only, refused = set(), set()
    for d in dirs:
        changed_here = [l for l in paths if l.startswith(d + "/")]
        marker = [l for l in changed_here if l.endswith("/SUPERSEDED.md")]
        rest = [l for l in changed_here if not (l.endswith("/SUPERSEDED.md") or l.endswith("/MANIFEST.tsv"))]
        if not marker or rest:
            continue
        if _names_current(d):
            refused.add(d)
            print("MARKER_ONLY_REFUSED %s (a queue or dispatch row still names this packet as the card: scanned anyway)" % d)
        else:
            marker_only.add(d)
            print("MARKER_ONLY_EXCLUDED %s (only a SUPERSEDED.md marker and its MANIFEST row changed: not a cut in hand)" % d)
    return [pathlib.Path(d) for d in sorted(dirs - marker_only)]


def main(argv):
    all_mode = "--all" in argv
    # An argument this gate does not understand is refused, never ignored. `--ref HEAD` was read as a cut
    # directory named HEAD and printed CUT_QUEUED_OK with cards=0, and a typo like `--change` for `--changed`
    # would run the whole-tree mode in silence. A gate that reports success about an argument it never
    # understood is worse than one that fails, because the green is the thing people act on (main, 2026-12-23 13:06).
    _known = {'--all'}
    _unknown = [a for a in argv if a.startswith("--") and a.split("=")[0] not in _known]
    if _unknown:
        print("BAD_ARG %s: this gate does not understand %s, so it did not run"
              % (__file__.rsplit("/", 1)[-1], ", ".join(_unknown)))
        sys.exit(2)
    argv = [a for a in argv if not a.startswith("--")]
    base = None
    if argv:
        dirs = [pathlib.Path(a) for a in argv]
    elif all_mode:
        dirs = [pathlib.Path("packets")]
    else:
        try:
            base = gatebase.resolve()
            dirs = changed_dirs(base)
        except gatebase.BaseUnresolved as exc:
            return gatebase.refuse("check-packet-no-base-bytes.py", exc)
    bad = checked = 0
    for d in dirs:
        for f in sorted((ROOT / d).rglob("*")):
            if not f.is_file():
                continue
            checked += 1
            rel = str(f.relative_to(ROOT))
            if f.suffix.lower() in SOURCE_EXT and not HARNESS.match(f.name):
                print(f"PACKET_BASE_BYTES {rel}")
                bad += 1
    print("packet_no_base_bytes files=%d violations=%d base=%s"
          % (checked, bad, base if base else "none (whole corpus)"))
    # A cut in hand with no packet file in it has not been checked, and saying OK about it is the same green about
    # nothing as a scan of a directory that is not there (main, 2026-12-23 13:11). It is named as a nothing, the
    # way CARD_PRIVACY_NO_CUT_PENDING and PACKET_BASE_NO_CUT already are, so a skip never reads like a pass.
    if checked == 0 and not all_mode:
        print("PACKET_NO_BASE_BYTES_NOTHING files=0 no packet file in the cut in hand, so this gate did not run")
        return 0
    if all_mode:
        print("PACKET_NO_BASE_BYTES_ALL_REPORT (historical corpus: reported, not blocking)")
        return 0
    # 2026-12-25 (main): bare pass token; the files examined and the violations go on the verdict line.
    print(("PACKET_NO_BASE_BYTES_RED files=%d violations=%d" % (checked, bad)) if bad
          else ("PACKET_NO_BASE_BYTES_OK files=%d violations=0" % checked))
    return 1 if bad else 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
