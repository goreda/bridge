#!/usr/bin/env python3
"""Gate: a receipt may not read green while its A/V evidence is empty.

The owner's one absolute rule is that A/V sync does not break, and the step that used to be called
"behaviour" proves chrome geometry, not lip sync. The A/V step measures decode media time only; the
presentation clock (audio render vs display swap) needs paired physical playback and is never measured
here. So two things must hold in the workflow:

  1. the A/V step writes a chain item on every exit path, and every item says what it measured
     (scope=decode-media-time) and what it did not (presentation-clock=NOT_MEASURED);
  2. the receipt's chain word cannot be PASS when that item is absent or NOT_RUN - it becomes
     INCOMPLETE and prints the item, so "chain=PASS" is never read as lip-sync proof.

Nothing here compiles or runs a Mac; this pins the workflow's own shape and proves its arms with
mutants. Exit 0 green, 1 red, 4 incomplete checkout. ROOT comes from this file, never from the cwd.
"""
import re
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[4]
WORKFLOW = ROOT / ".github/workflows/mac-compile.yml"
ITEMS = (
    ("av-sync NOT_RUN reason=tool-missing", "the case is missing"),
    ("av-sync FAIL reason=mutant-arm", "the deliberate-break arm is red"),
    ("av-sync FAIL reason=did-not-pass", "the case did not pass"),
    ("av-sync PASS ", "the case passed"),
)


def av_items(text):
    return re.findall(r"printf 'av-sync [^']*'", text)


def checks(text):
    fails = []
    items = av_items(text)
    if len(items) < len(ITEMS):
        fails.append("workflow: %d av-sync chain items, expected at least %d (one per exit path)"
                     % (len(items), len(ITEMS)))
    for head, what in ITEMS:
        if not any(head in i for i in items):
            fails.append("workflow: no chain item for %s (%r)" % (what, head))
    for i in items:
        if "scope=decode-media-time" not in i:
            fails.append("workflow: an av-sync item does not name its scope: %s" % i)
        if "presentation-clock=NOT_MEASURED" not in i:
            fails.append("workflow: an av-sync item does not name the unmeasured presentation clock: %s" % i)

    if 'case "$av_item" in' not in text or '"av-sync PASS "*)' not in text:
        fails.append("receipt: no rule that reads the av-sync chain item by name")
    elif "chain_word=INCOMPLETE" not in text.split('case "$av_item" in', 1)[1][:400]:
        fails.append("receipt: the av-sync item cannot make the chain INCOMPLETE")
    if 'AV_SYNC_CHAIN:' not in text:
        fails.append("receipt: the run does not print the av-sync item it read")

    for line in text.splitlines():
        m = re.match(r"\s*(?:-\s*)?(?:name|id):\s*(.+)$", line)
        if not m:
            continue
        label = m.group(1).lower()
        if "behaviour" in label or "behavior" in label or "lip-sync" in label or "lipsync" in label:
            fails.append("workflow: a step claims behaviour/lip sync by name: %r" % m.group(1).strip())

    if "A/V SYNC SCOPE:" not in text:
        fails.append("workflow: the A/V step does not print its scope on the pass path")
    return fails


def main():
    if not WORKFLOW.is_file():
        print("INCOMPLETE_CHECKOUT .github/workflows/mac-compile.yml is not in this tree")
        return 4
    text = WORKFLOW.read_text()
    fails = checks(text)

    mutants = [
        ("M1 no pass item", text.replace(
            "printf 'av-sync PASS scope=decode-media-time presentation-clock=NOT_MEASURED\\n'", "", 1)),
        ("M2 chain rule dropped", text.replace(
            '          case "$av_item" in\n            "av-sync PASS "*) : ;;\n'
            '            *) [ "$chain_word" = FAIL ] || chain_word=INCOMPLETE ;;\n          esac\n', "", 1)),
        ("M3 scope word dropped", text.replace(
            "printf 'av-sync PASS scope=decode-media-time presentation-clock=NOT_MEASURED\\n'",
            "printf 'av-sync PASS\\n'", 1)),
        ("M4 step renamed to claim behaviour", text.replace(
            "      - name: Chrome geometry cases (fast)", "      - name: Behaviour cases (fast)", 1)),
    ]
    red = []
    for name, mutated in mutants:
        if mutated == text:
            fails.append("mutant %s: the text it changes was not found" % name)
            continue
        got = checks(mutated)
        if not got:
            fails.append("mutant %s stayed green" % name)
        else:
            red.append("%s (%s)" % (name, got[0].split(":")[0]))

    if fails:
        for f in fails:
            print("FAIL " + f)
        print("FAIL av-sync evidence scope: %d failed propert(ies)" % len(fails))
        return 1
    print("PASS av-sync evidence scope: %d chain items, each naming scope and the unmeasured presentation "
          "clock; the chain cannot be PASS without a PASS item; %d mutants red (%s)"
          % (len(av_items(text)), len(red), ", ".join(red)))
    return 0


if __name__ == "__main__":
    sys.exit(main())
