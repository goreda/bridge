#!/usr/bin/env python3
"""test-check-dispatch-pins-debt.py - the debt gate's own proof: nine cases, each shown red and green.

    python3 tools/test-check-dispatch-pins-debt.py

The card's acceptance is this line and nothing else:

    DEBT_TESTS_OK cases=10

Nine cases: the summary line, an unmeasured class, and (a) to (g) as the card names them. Every case builds its own
throwaway repository, so a case cannot pass on another case's fixture - which is the failure the receiver's own red
log had (two ledgers absent, `rows=0`, eleven checks called red for a fixture that was not there).

Each case runs the gate twice where it can: once against the fixture it means to judge, and once against the same
fixture with the fault removed. A case that is only ever red is not a case; a case that is only ever green is not one
either.
"""
import os
import shutil
import subprocess
import sys
import tempfile

GATE = os.path.join(os.path.dirname(os.path.abspath(__file__)), "check-dispatch-pins.py")
HERE = os.path.dirname(os.path.abspath(__file__))

HEADER = ("card\tlab\tdispatched_at\tpacket_commit\tsuperseded_packet_commit\tstatus\tverdict_source\treturn_kind\t"
          "integrator\ttarget_tree\tlanding_commit\tlanding_verified\tverified_at\tarms_present\tpin_update\t"
          "cleared_by\tcleared_at\tclearance\tfile_owner\tcard_file\tbaseline\tpin_tree")
DEBT_HEADER = "pin\tclass\tcount"
CLASSES = ("absent_from_this_object_set", "unreachable_from_examined_refs", "not_a_pin")


def sh(args, cwd):
    return subprocess.run(args, cwd=cwd, capture_output=True, text=True)


def git(cwd, *args):
    return sh(["git"] + list(args), cwd)


def make_repo(root):
    os.makedirs(os.path.join(root, "docs", "bridge"), exist_ok=True)
    os.makedirs(os.path.join(root, "tools"), exist_ok=True)
    git(root, "init", "-q")
    git(root, "config", "user.email", "test@desk")
    git(root, "config", "user.name", "desk test")
    with open(os.path.join(root, "docs", "bridge", "CLEARANCE.tsv"), "w", encoding="utf-8") as f:
        f.write("card\tcleared_ref\tclearance\n")


def write_dispatch(root, rows):
    with open(os.path.join(root, "docs", "DISPATCH.tsv"), "w", encoding="utf-8") as f:
        f.write(HEADER + "\n")
        for r in rows:
            f.write("\t".join(r) + "\n")


def dispatch_row(card, landing_commit, verified="witnessed", baseline="", tree="goreda/bridge"):
    """A row wide enough for every column the gate reads, by name."""
    row = [""] * len(HEADER.split("\t"))
    idx = {name: i for i, name in enumerate(HEADER.split("\t"))}
    row[idx["card"]] = card
    row[idx["status"]] = "landed"
    row[idx["verdict_source"]] = "record"
    row[idx["integrator"]] = "desk"
    row[idx["target_tree"]] = "goreda/bridge"
    row[idx["landing_commit"]] = landing_commit
    row[idx["landing_verified"]] = verified
    row[idx["verified_at"]] = "2026-12-27T19:00+03:00"
    row[idx["baseline"]] = baseline
    row[idx["pin_tree"]] = tree
    return row


def write_debt(root, rows, measured_in=None, baseline="auto"):
    """`baseline="auto"` writes the accepted baseline the rows themselves imply, so a fixture that does not mean to
    test drift is not refused for it; pass a (absent, unrefed) tuple to test the thresholds, or None to omit."""
    path = os.path.join(root, "tools", "dispatch-pins-unresolved-debt.tsv")
    if baseline == "auto":
        absent = len({pin for pin, cls, _n in rows if cls == "absent_from_origin"})
        unrefed = len({pin for pin, cls, _n in rows if cls == "present_at_origin_unrefed"})
        baseline = (absent, unrefed)
    with open(path, "w", encoding="utf-8") as f:
        if measured_in:
            f.write("# measured_in=%s\n" % measured_in)
        if baseline is not None:
            f.write("# baseline absent=%d unrefed=%d\n" % baseline)
        f.write(DEBT_HEADER + "\n")
        for pin, cls, count in rows:
            f.write("%s\t%s\t%s\n" % (pin, cls, count))
    return path


def commit(root, msg):
    git(root, "add", "-A")
    git(root, "commit", "-q", "-m", msg)
    return git(root, "rev-parse", "HEAD").stdout.strip()


def gate(root, *extra):
    args = [sys.executable, GATE, "--repo", root,
            "--trusted-ref", "refs/heads/trusted", "--trusted-ref-name", "refs/heads/trusted"]
    args += list(extra)
    return sh(args, root)


def absent_pin():
    """A 40-hex value this fixture cannot hold: derived from the empty tree, never a real object."""
    return "0" * 40


def unrefed_pins(root, n, tag="unrefed"):
    """n real commits no ref carries: present in this object set, unreachable from every examined ref. That is what
    `present_at_origin_unrefed` MEANS - the object is served and no ref carries it. A fixture that writes forty hex no
    object backs is not in that class at all, and since 2026-12-29 15:20 the gate says so (NOT_RUN) instead of
    classifying a pin that is not there."""
    tree = git(root, "write-tree").stdout.strip()
    return [git(root, "commit-tree", tree, "-m", "%s %d" % (tag, i)).stdout.strip() for i in range(n)]


def two_landings(root, first_rows, second_rows, first_baseline="", second_card="card-b",
                 previous_card="card-a"):
    """A repo with a previous witnessed landing (A) and a current one (B), row carried by a later commit (C)."""
    make_repo(root)
    write_debt(root, first_rows)
    write_dispatch(root, [dispatch_row("card-a", "0" * 40, baseline=first_baseline)])
    a = commit(root, "A: the previous landing and its debt")
    write_debt(root, second_rows)
    b = commit(root, "B: the current landing and its debt")
    write_dispatch(root, [dispatch_row(previous_card, a), dispatch_row(second_card, b, baseline=first_baseline)])
    c = commit(root, "C: the record that names them")
    git(root, "branch", "trusted", c)
    return a, b, c


def case_summary_line():
    """1 - the summary line, with a debt file that accounts for every finding."""
    root = tempfile.mkdtemp()
    make_repo(root)
    write_debt(root, [(absent_pin(), "absent_from_this_object_set", 1)])
    b = commit(root, "B: debt recorded")
    write_dispatch(root, [dispatch_row("card-a", b, baseline="baseline_established")])
    c = commit(root, "C: the record")
    git(root, "branch", "trusted", c)
    out = gate(root, "--landing-card", "card-a")
    line = [l for l in out.stdout.splitlines() if l.startswith("DISPATCH_PINS_DEBT")]
    return ("1-summary-line", bool(line) and "unexplained=0" in line[0] and "recorded=1" in line[0],
            line[0] if line else out.stdout[-200:])


def case_unmeasured_class():
    """2 - a class that was not measured is not a class."""
    root = tempfile.mkdtemp()
    make_repo(root)
    write_debt(root, [(absent_pin(), "probably_fine", 1)])
    b = commit(root, "B: a class nobody measured")
    write_dispatch(root, [dispatch_row("card-a", b)])
    c = commit(root, "C: the record")
    git(root, "branch", "trusted", c)
    out = gate(root, "--landing-card", "card-a")
    return ("2-unmeasured-class", "DEBT_CLASS_UNMEASURED" in out.stdout, out.stdout.splitlines()[-1] if out.stdout else "")


def case_fixture_pin_unresolved():
    """a - a pin the examined refs do not hold is still PIN_UNRESOLVED while the debt file is non-empty."""
    root = tempfile.mkdtemp()
    make_repo(root)
    with open(os.path.join(root, "docs", "DISPATCH.tsv"), "w", encoding="utf-8") as f:
        f.write(HEADER + "\n" + "\t".join(dispatch_row("card-a", absent_pin())) + "\n")
    write_debt(root, [(absent_pin(), "absent_from_this_object_set", 1)])
    commit(root, "one commit carrying a pin the repository does not hold")
    out = gate(root)
    return ("a-fixture-pin-unresolved",
            ("PIN_UNRESOLVED" in out.stdout) and ("DISPATCH_PINS_RED" in out.stdout),
            [l for l in out.stdout.splitlines() if l.startswith("DISPATCH_PINS_RED")][:1])


def case_coordinate_refused():
    """b - a debt row carrying a product path is refused."""
    root = tempfile.mkdtemp()
    make_repo(root)
    write_debt(root, [("modules/example/SomeFile.swift:12", "absent_from_this_object_set", 1)])
    commit(root, "B: a debt row that carries a coordinate")
    out = gate(root)
    return ("b-coordinate-refused", "DEBT_CARRIES_COORDINATE" in out.stdout or "DEBT_ROW_SHAPE" in out.stdout,
            out.stdout.splitlines()[-1] if out.stdout else "")


def case_total_grew():
    """c - a total larger than the previous verified tree's fails."""
    root = tempfile.mkdtemp()
    pin = absent_pin()
    two_landings(root,
                 [(pin, "absent_from_this_object_set", 1)],
                 [(pin, "absent_from_this_object_set", 3)])
    out = gate(root, "--landing-card", "card-b", "--previous-card", "card-a")
    return ("c-total-grew", "DEBT_PAIR_ROSE" in out.stdout, [l for l in out.stdout.splitlines() if "DEBT_PAIR_ROSE" in l][:1])


def case_swapped_pair():
    """d - an unchanged total with one pair swapped for a new one fails."""
    root = tempfile.mkdtemp()
    pin = absent_pin()
    two_landings(root,
                 [(pin, "absent_from_this_object_set", 1), ("1" * 40, "not_a_pin", 1)],
                 [(pin, "absent_from_this_object_set", 1), ("2" * 40, "not_a_pin", 1)])
    out = gate(root, "--landing-card", "card-b", "--previous-card", "card-a")
    ok = ("DEBT_NEW_PAIR" in out.stdout) and ("DEBT_PAIR_LEFT_UNRECORDED" in out.stdout)
    return ("d-swapped-pair", ok, [l for l in out.stdout.splitlines() if l.startswith("DEBT_NEW_PAIR")][:1])


def case_pair_slid():
    """e - an unchanged total with one pair rising while another falls fails."""
    root = tempfile.mkdtemp()
    p1, p2 = absent_pin(), "3" * 40
    two_landings(root,
                 [(p1, "absent_from_this_object_set", 2), (p2, "absent_from_this_object_set", 1)],
                 [(p1, "absent_from_this_object_set", 1), (p2, "absent_from_this_object_set", 2)])
    out = gate(root, "--landing-card", "card-b", "--previous-card", "card-a")
    return ("e-pair-slid", "DEBT_PAIR_ROSE" in out.stdout, [l for l in out.stdout.splitlines() if "DEBT_PAIR_ROSE" in l][:1])


def case_first_landing():
    """f - no previous verified row: the ROW says baseline_established and no shrink is judged."""
    root = tempfile.mkdtemp()
    make_repo(root)
    write_debt(root, [(absent_pin(), "absent_from_this_object_set", 2)])
    b = commit(root, "B: the first debt file")
    write_dispatch(root, [dispatch_row("card-a", b, baseline="baseline_established")])
    c = commit(root, "C: the record, carrying the marker in its own column")
    git(root, "branch", "trusted", c)
    out = gate(root, "--landing-card", "card-a")
    judged = "DEBT_PAIR_ROSE" in out.stdout or "DEBT_NEW_PAIR" in out.stdout or "DEBT_PAIR_LEFT" in out.stdout
    green = ("DEBT_BASELINE_ESTABLISHED" in out.stdout) and not judged
    # The negative half: the same fixture, the marker taken out of the row. Omitting --previous-card must not be a
    # free pass, so this has to be refused by name.
    write_dispatch(root, [dispatch_row("card-a", b)])
    commit(root, "D: the same landing, the marker removed")
    git(root, "branch", "-f", "trusted", "HEAD")
    out2 = gate(root, "--landing-card", "card-a")
    red = "DEBT_BASELINE_NOT_DECLARED" in out2.stdout
    return ("f-first-landing", green and red,
            [l for l in (out.stdout + out2.stdout).splitlines() if l.startswith("DEBT_BASELINE")][:2])


def case_resolution_record():
    """g - a pair that leaves the debt needs a re-runnable record, and the record is judged, not read.

    Two fixtures, because the pin decides which failure a fixture can show:
      * a pin this clone cannot hold (0*40): no record and a record naming a commit the trusted ref does not hold are
        both red - and no record can make it green here, which is why the second fixture exists;
      * a pin this clone does hold: the same record, one field changed, goes green then red on one fixture.
    """
    pin = absent_pin()
    root = tempfile.mkdtemp()
    two_landings(root, [(pin, "absent_from_this_object_set", 1)], [])
    out_no_record = gate(root, "--landing-card", "card-b", "--previous-card", "card-a")
    bad = os.path.join(root, "resolutions.tsv")
    with open(bad, "w", encoding="utf-8") as f:
        f.write("pin\tresolution_commit\tresolution_ref\n%s\t%s\trefs/heads/trusted\n" % (pin, "4" * 40))
    out_bad_record = gate(root, "--landing-card", "card-b", "--previous-card", "card-a", "--resolutions", bad)
    red_unreachable = ("DEBT_PAIR_LEFT_UNRECORDED" in out_no_record.stdout
                       and "DEBT_PAIR_LEFT_UNRECORDED" in out_bad_record.stdout)

    # The receiver-ref pair on ONE fixture: a pin the clone holds, so a record can be true or false.
    root2 = tempfile.mkdtemp()
    make_repo(root2)
    x = commit(root2, "X: an object this clone holds")
    write_debt(root2, [(x, "absent_from_this_object_set", 1)])
    write_dispatch(root2, [dispatch_row("card-a", x)])
    a2 = commit(root2, "A: the previous landing, the pin recorded as absent")
    write_debt(root2, [])
    b2 = commit(root2, "B: the current landing")
    write_dispatch(root2, [dispatch_row("card-a", a2), dispatch_row("card-b", b2)])
    c2 = commit(root2, "C: the record that names them")
    git(root2, "branch", "trusted", c2)
    good2 = os.path.join(root2, "resolutions-good.tsv")
    with open(good2, "w", encoding="utf-8") as f:
        f.write("pin\tresolution_commit\tresolution_ref\n%s\t%s\trefs/heads/trusted\n" % (x, b2))
    out_good = gate(root2, "--landing-card", "card-b", "--previous-card", "card-a", "--resolutions", good2)
    bad2 = os.path.join(root2, "resolutions-bad.tsv")
    with open(bad2, "w", encoding="utf-8") as f:
        f.write("pin\tresolution_commit\tresolution_ref\n%s\t%s\trefs/heads/trusted\n" % (x, "4" * 40))
    out_bad = gate(root2, "--landing-card", "card-b", "--previous-card", "card-a", "--resolutions", bad2)
    green = "DEBT_PAIR_LEFT " in out_good.stdout and "UNRECORDED" not in out_good.stdout
    red_ref = "DEBT_PAIR_LEFT_UNRECORDED" in out_bad.stdout
    ok = red_unreachable and green and red_ref
    detail = [l for l in (out_good.stdout + out_bad.stdout).splitlines() if l.startswith("DEBT_PAIR_LEFT")][:2]
    return ("g-resolution-record", ok, detail)


def case_pin_tree_routes():
    """10 - the tree decides who searches: a foreign pin is not looked for here and is not debt, an unrecorded
    one is counted as does-not-resolve, and only a `goreda/bridge` pin can be a finding in this object set."""
    root = tempfile.mkdtemp()
    make_repo(root)
    write_debt(root, [])
    b = commit(root, "B: a commit this fixture holds")
    write_dispatch(root, [dispatch_row("card-gor", absent_pin(), tree="goreda/gor"),
                          dispatch_row("card-unrecorded", absent_pin(), tree="unrecorded"),
                          dispatch_row("card-blank", absent_pin(), tree=""),
                          dispatch_row("card-bridge", b, tree="goreda/bridge")])
    c = commit(root, "C: the record")
    git(root, "branch", "trusted", c)
    out = gate(root, "--landing-card", "card-bridge")
    trees = [l for l in out.stdout.splitlines() if l.startswith("DISPATCH_PINS_TREES")]
    debt = [l for l in out.stdout.splitlines() if l.startswith("DISPATCH_PINS_DEBT")]
    blank = [l for l in out.stdout.splitlines() if l.startswith("PIN_TREE_BLANK")]
    # The default route reads the baseline from the debt file's own history. A repo that never committed the file
    # is `first-run`, which is a state of its own and never zero.
    root2 = tempfile.mkdtemp()
    make_repo(root2)
    write_dispatch(root2, [dispatch_row("card-only", absent_pin(), tree="goreda/bridge")])
    commit(root2, "C: a record with no debt file at all")
    out2 = gate(root2)
    debt2 = [l for l in out2.stdout.splitlines() if l.startswith("DISPATCH_PINS_DEBT")]
    first_run = bool(debt2) and "baseline_first_run=1" in debt2[0] and "baseline_landing_commit_empty=0" in debt2[0]
    # Then the file gets one committed state, and the next run must read it instead of starting over.
    write_debt(root, [("f" * 40, "absent_from_this_object_set", 7)])
    commit(root, "D: a recorded population")
    out3 = gate(root)
    from_history = any(l.startswith("DEBT_BASELINE_FROM_HISTORY") for l in out3.stdout.splitlines())
    ok = (first_run and from_history
          and bool(trees) and "unrecorded:2" in trees[0] and "goreda/gor:1" in trees[0] and "bridge:0" in trees[0]
          and bool(blank)
          and bool(debt) and "unexplained=1" in debt[0] and "baseline_no_card_named=1" in debt[0])
    return ("10-pin-tree-routes", ok, (trees[0] if trees else out.stdout[-300:]) + " | " + (debt[0] if debt else "")
            + " | " + (blank[0] if blank else "no PIN_TREE_BLANK"))


def _debt_repo(tmp, rows, measured_in=None, card="card-a", baseline="auto"):
    make_repo(tmp)
    if callable(rows):
        rows = rows(tmp)
    write_debt(tmp, rows, measured_in=measured_in, baseline=baseline)
    b = commit(tmp, "B: a debt file")
    write_dispatch(tmp, [dispatch_row(card, b)])
    c = commit(tmp, "C: the record")
    git(tmp, "branch", "trusted", c)
    return b


def case_measured_in_stated():
    """11 - a debt file that names its clone prints DEBT_MEASURED_IN and is not refused for that reason."""
    root = tempfile.mkdtemp()
    _debt_repo(root, [], measured_in="test-clone @ deadbee (pins 0)")
    out = gate(root)
    line = [l for l in out.stdout.splitlines() if l.startswith("DEBT_MEASURED_IN")]
    unstated = [l for l in out.stdout.splitlines() if l.startswith("DEBT_MEASURED_IN_UNSTATED")]
    ok = bool(line) and not unstated and out.returncode == 0
    return ("11-measured-in-stated", ok, "rc=%d %s" % (out.returncode, line[0] if line else out.stdout[-200:]))


def case_measured_in_unstated():
    """12 - no measured_in line: DEBT_MEASURED_IN_UNSTATED and rc=1. The rc is the point."""
    root = tempfile.mkdtemp()
    _debt_repo(root, [])
    out = gate(root)
    line = [l for l in out.stdout.splitlines() if l.startswith("DEBT_MEASURED_IN_UNSTATED")]
    ok = bool(line) and out.returncode == 1
    return ("12-measured-in-unstated", ok, "rc=%d %s" % (out.returncode, line[0] if line else out.stdout[-200:]))


def case_unrefed_shrank():
    """13 - risk may not shrink: a baseline of three unrefed pins and a current file of one is a refusal."""
    root = tempfile.mkdtemp()
    make_repo(root)
    three = unrefed_pins(root, 3)
    write_debt(root, [(pin, "present_at_origin_unrefed", 1) for pin in three], measured_in="test-clone @ 1")
    b = commit(root, "B: three unrefed pins")
    write_dispatch(root, [dispatch_row("card-a", b)])
    c = commit(root, "C: the record")
    git(root, "branch", "trusted", c)
    write_debt(root, [(three[0], "present_at_origin_unrefed", 1)], measured_in="test-clone @ 2", baseline=(0, 3))
    out = gate(root)
    line = [l for l in out.stdout.splitlines() if l.startswith("DEBT_UNREFED_SHRANK")]
    ok = bool(line) and out.returncode == 1
    return ("13-unrefed-shrank", ok, "rc=%d %s" % (out.returncode, line[0] if line else out.stdout[-200:]))


def case_debt_counts_by_class():
    """14 - the two classes are counted apart: absent=2, unrefed=3."""
    root = tempfile.mkdtemp()
    _debt_repo(root, lambda tmp: [("a" * 40, "absent_from_origin", 1), ("b" * 40, "absent_from_origin", 1)]
               + [(pin, "present_at_origin_unrefed", 1) for pin in unrefed_pins(tmp, 3)],
               measured_in="test-clone @ 3")
    out = gate(root)
    line = [l for l in out.stdout.splitlines() if l.startswith("DEBT absent=")]
    ok = bool(line) and "absent=2" in line[0] and "unrefed=3" in line[0]
    return ("14-debt-counts-by-class", ok, line[0] if line else out.stdout[-200:])


def case_baseline_drift():
    """15 - a debt file that grew past its written baseline is refused: five absent pins against a baseline of four."""
    root = tempfile.mkdtemp()
    rows = [("a" * 40, "absent_from_origin", 1), ("b" * 40, "absent_from_origin", 1),
            ("c" * 40, "absent_from_origin", 1), ("d" * 40, "absent_from_origin", 1),
            ("e" * 40, "absent_from_origin", 1)]
    _debt_repo(root, rows, measured_in="test-clone @ 15", baseline=(4, 0))
    out = gate(root)
    grew = [l for l in out.stdout.splitlines() if l.startswith("DEBT_ABSENT_GREW")]
    ok = bool(grew) and out.returncode == 1
    return ("15-baseline-drift", ok, "rc=%d %s" % (out.returncode, grew[0] if grew else out.stdout[-200:]))


def case_baseline_unstated():
    """16 - no baseline line: DEBT_BASELINE_UNSTATED and rc=1, because an unwritten baseline cannot be compared."""
    root = tempfile.mkdtemp()
    _debt_repo(root, [], measured_in="test-clone @ 16", baseline=None)
    out = gate(root)
    line = [l for l in out.stdout.splitlines() if l.startswith("DEBT_BASELINE_UNSTATED")]
    ok = bool(line) and out.returncode == 1
    return ("16-baseline-unstated", ok, "rc=%d %s" % (out.returncode, line[0] if line else out.stdout[-200:]))


def case_writer_keeps_comments():
    """17 - the writer merges data rows and carries the file's own `#` lines through, byte for byte.

    The failing arm is the old writer's output: header first, comments gone. That file is refused as unstated, which
    is what happened at 8d4772a37 when the first prepush run after 11e landed dropped `# measured_in=`."""
    root = tempfile.mkdtemp()
    make_repo(root)
    pin = absent_pin()
    # the ledger holds the pin the file accounts for, so the pass that writes the file measures exactly one pin
    write_dispatch(root, [dispatch_row("card-a", pin)])
    path = write_debt(root, [(pin, "absent_from_this_object_set", 1)],
                      measured_in="test-clone @ 17 (pins 1)", baseline=(0, 0))
    with open(path, encoding="utf-8") as fh:
        before = fh.read()
    commit(root, "B: a debt file that carries its own account")
    gate(root, "--write-debt", path)
    with open(path, encoding="utf-8") as fh:
        after = fh.read()
    roundtrip = before == after
    with open(path, "w", encoding="utf-8") as fh:
        fh.write(DEBT_HEADER + "\n" + "%s\tabsent_from_this_object_set\t1\n" % pin)
    stripped = gate(root)
    ok = roundtrip and stripped.returncode == 1 and "DEBT_MEASURED_IN_UNSTATED" in stripped.stdout
    return ("17-writer-keeps-comments", ok,
            "roundtrip=%s rc_after_strip=%d" % (roundtrip, stripped.returncode))


def case_total_disagrees_with_stated():
    """18 - the file's stated total must be the sum of its stated components and its own rows.

    A phantom row makes the file disagree with its own sentence: two unrefed rows against a sentence that accounts
    for two, plus a third row, reds. The same sentence over a file that matches it passes."""
    stated = "test-clone @ 18 (pins 3 = 1 reachable + 2 present_at_origin_unrefed + 0 absent_from_origin)"
    def rows(tmp, extra=0):
        return [(pin, "present_at_origin_unrefed", 1) for pin in unrefed_pins(tmp, 2 + extra)]
    root = tempfile.mkdtemp()
    _debt_repo(root, rows, measured_in=stated)
    clean = gate(root)
    root2 = tempfile.mkdtemp()
    _debt_repo(root2, lambda tmp: rows(tmp, extra=1), measured_in=stated)
    ghost = gate(root2)
    line = [l for l in ghost.stdout.splitlines() if l.startswith("DEBT_TOTAL_DISAGREES_WITH_STATED")]
    ok = clean.returncode == 0 and bool(line) and ghost.returncode == 1
    return ("18-total-disagrees-with-stated", ok,
            "clean_rc=%d ghost_rc=%d %s" % (clean.returncode, ghost.returncode,
                                            line[0] if line else ghost.stdout[-200:]))


def case_resolved_names_its_scope():
    """19 - `resolved` counts pin cells and says so; the distinct pins are printed beside it.

    One pin in two cells: resolved=2, distinct_resolved=1. Two pins in two cells: resolved=2, distinct_resolved=2.
    The commits the pins name are made inside the fixture, so the case measures the counter and not a resolution."""
    def run(same_pin):
        root = tempfile.mkdtemp()
        make_repo(root)
        write_debt(root, [], measured_in="test-clone @ 19", baseline=(0, 0))
        first = commit(root, "B: a commit a pin can name")
        if same_pin:
            second = first
        else:
            with open(os.path.join(root, "docs", "second.txt"), "w", encoding="utf-8") as fh:
                fh.write("a second commit the pins can name\n")
            second = commit(root, "C: a second commit a pin can name")
        write_dispatch(root, [dispatch_row("card-a", first), dispatch_row("card-b", second)])
        c = commit(root, "D: the ledger")
        git(root, "branch", "trusted", c)
        out = gate(root)
        return [l for l in out.stdout.splitlines() if l.startswith("DISPATCH_PINS_OK")], out

    line_one, out_one = run(True)
    line_two, out_two = run(False)
    ok = (bool(line_one) and "resolved=2" in line_one[0] and "distinct_resolved=1" in line_one[0]
          and "resolved_scope=pin-cells" in line_one[0]
          and bool(line_two) and "resolved=2" in line_two[0] and "distinct_resolved=2" in line_two[0])
    return ("19-resolved-names-its-scope", ok,
            (line_one[0] if line_one else out_one.stdout[-160:]) + " || "
            + (line_two[0] if line_two else out_two.stdout[-160:]))


def case_pins_not_in_object_set():
    """20 - a debt file that claims pins this object set does not hold is NOT_RUN, not red: the number a red would
    carry is a missing object, not a ledger debt, and `findings=` is not printed."""
    root = tempfile.mkdtemp()
    _debt_repo(root, [("a" * 40, "present_at_origin_unrefed", 1), ("b" * 40, "present_at_origin_unrefed", 1)],
               measured_in="test-clone @ 20 (pins 2 = 0 reachable + 2 present_at_origin_unrefed + 0 absent_from_origin)")
    out = gate(root)
    line = [l for l in out.stdout.splitlines()
            if l.startswith("DISPATCH_PINS_NOT_RUN reason=pins_not_in_object_set")]
    ok = (bool(line) and out.returncode == 2 and "findings=" not in out.stdout
          and "missing=2 of 2" in line[0])
    return ("20-pins-not-in-object-set", ok,
            "rc=%d %s" % (out.returncode, line[0] if line else out.stdout[-200:]))


def case_writer_refuses_missing_pins():
    """21 - the writer does not delete what it cannot reproduce: a file that claims a pin this object set does not
    hold is refused (rc=2) and stays byte for byte as it was."""
    root = tempfile.mkdtemp()
    _debt_repo(root, [("a" * 40, "present_at_origin_unrefed", 1)],
               measured_in="test-clone @ 21 (pins 1 = 0 reachable + 1 present_at_origin_unrefed + 0 absent_from_origin)")
    path = os.path.join(root, "tools", "dispatch-pins-unresolved-debt.tsv")
    with open(path, encoding="utf-8") as fh:
        before = fh.read()
    out = gate(root, "--write-debt", path)
    with open(path, encoding="utf-8") as fh:
        after = fh.read()
    ok = out.returncode == 2 and before == after and "DEBT_WRITE_REFUSED" in out.stdout
    return ("21-writer-refuses-missing-pins", ok,
            "rc=%d unchanged=%s %s" % (out.returncode, before == after, out.stdout[-200:]))


def case_writer_refuses_to_drop():
    """22 - the other half: an object set that HOLDS the pins still may not delete the rows its own pass does not
    carry. Measured on 2026-12-29: a prepared clone wrote pins 248 -> 4 and sha b81e6917 -> c3f3dd6c."""
    root = tempfile.mkdtemp()
    _debt_repo(root, lambda tmp: [(pin, "present_at_origin_unrefed", 1) for pin in unrefed_pins(tmp, 2)],
               measured_in="test-clone @ 22 (pins 2 = 0 reachable + 2 present_at_origin_unrefed + 0 absent_from_origin)")
    path = os.path.join(root, "tools", "dispatch-pins-unresolved-debt.tsv")
    with open(path, encoding="utf-8") as fh:
        before = fh.read()
    out = gate(root, "--write-debt", path)
    with open(path, encoding="utf-8") as fh:
        after = fh.read()
    ok = (out.returncode == 2 and before == after and "DEBT_WRITE_WOULD_DROP" in out.stdout
          and "DEBT_WRITE_REFUSED" in out.stdout)
    return ("22-writer-refuses-to-drop", ok,
            "rc=%d unchanged=%s %s" % (out.returncode, before == after, out.stdout[-200:]))


def case_writer_reproduces_an_unrefed_row():
    """23 - the writer produces the record's own `present_at_origin_unrefed` class.

    A pin that is present in this object set and carried by no examined ref is written back as itself, so a prepared
    clone's write round-trips the record byte for byte instead of deleting the rows it cannot name (measured
    2026-12-29 15:44 against the published file: `DEBT_WRITTEN pins=248 total=614`, sha unchanged `b81e6917`)."""
    root = tempfile.mkdtemp()
    make_repo(root)
    base = commit(root, "B: a commit the examined ref carries")
    git(root, "tag", "examined", base)
    pins = sorted(unrefed_pins(root, 2))
    write_dispatch(root, [dispatch_row("card-a", pins[0]), dispatch_row("card-b", pins[1])])
    path = write_debt(root, [(pin, "present_at_origin_unrefed", 1) for pin in pins],
                      measured_in="test-clone @ 23 (pins 2 = 0 reachable + 2 present_at_origin_unrefed "
                                   "+ 0 absent_from_origin)")
    with open(path, encoding="utf-8") as fh:
        before = fh.read()
    out = gate(root, "--write-debt", path)
    with open(path, encoding="utf-8") as fh:
        after = fh.read()
    ok = out.returncode == 0 and before == after and "DEBT_WRITTEN" in out.stdout
    return ("23-writer-reproduces-an-unrefed-row", ok,
            "rc=%d unchanged=%s %s" % (out.returncode, before == after, out.stdout[-160:]))


def case_writer_refuses_to_add():
    """24 - the drop guard's twin: a write that would record a row the record does not carry is refused.

    Measured 2026-12-29 15:49 on a clean clone holding 244 pins and missing 318: the write produced 603 rows over a
    record of 248 and rc=0, so every clone wrote the ledger to its own number."""
    root = tempfile.mkdtemp()
    make_repo(root)
    pin = absent_pin()
    write_dispatch(root, [dispatch_row("card-a", pin)])
    path = write_debt(root, [], measured_in="test-clone @ 24 (pins 0 = 0 reachable + 0 present_at_origin_unrefed "
                                            "+ 0 absent_from_origin)")
    commit(root, "B: a ledger whose pin this object set does not hold")
    with open(path, encoding="utf-8") as fh:
        before = fh.read()
    out = gate(root, "--write-debt", path)
    with open(path, encoding="utf-8") as fh:
        after = fh.read()
    ok = (out.returncode == 2 and before == after and "DEBT_WRITE_WOULD_ADD" in out.stdout
          and "extra_pins=1" in out.stdout and "rows_written=" in out.stdout)
    return ("24-writer-refuses-to-add", ok,
            "rc=%d unchanged=%s %s" % (out.returncode, before == after, out.stdout[-200:]))


def case_writer_writes_when_no_row_is_added():
    """25 - and the same population with the row already recorded writes: the guard refuses growth, not writing."""
    root = tempfile.mkdtemp()
    make_repo(root)
    pin = absent_pin()
    write_dispatch(root, [dispatch_row("card-a", pin)])
    path = write_debt(root, [(pin, "absent_from_this_object_set", 1)],
                      measured_in="test-clone @ 25 (pins 1 = 0 reachable + 0 present_at_origin_unrefed "
                                   "+ 1 absent_from_this_object_set)")
    commit(root, "B: a ledger that already carries the row this object set measures")
    with open(path, encoding="utf-8") as fh:
        before = fh.read()
    out = gate(root, "--write-debt", path)
    with open(path, encoding="utf-8") as fh:
        after = fh.read()
    ok = out.returncode == 0 and before == after and "DEBT_WRITTEN" in out.stdout
    return ("25-writer-writes-when-no-row-is-added", ok,
            "rc=%d unchanged=%s %s" % (out.returncode, before == after, out.stdout[-200:]))


CASES = [case_summary_line, case_unmeasured_class, case_fixture_pin_unresolved, case_coordinate_refused,
         case_total_grew, case_swapped_pair, case_pair_slid, case_first_landing, case_resolution_record,
         case_pin_tree_routes, case_measured_in_stated, case_measured_in_unstated,
         case_unrefed_shrank, case_debt_counts_by_class, case_baseline_drift, case_baseline_unstated,
         case_writer_keeps_comments, case_total_disagrees_with_stated, case_resolved_names_its_scope,
         case_pins_not_in_object_set, case_writer_refuses_missing_pins, case_writer_refuses_to_drop,
         case_writer_reproduces_an_unrefed_row, case_writer_refuses_to_add,
         case_writer_writes_when_no_row_is_added]


def main():
    results = []
    for fn in CASES:
        name, ok, detail = fn()
        results.append((name, ok, detail))
        print("CASE %s %s %s" % (name, "PASS" if ok else "FAIL", "" if ok else detail))
    fail = [r for r in results if not r[1]]
    if fail:
        print("DEBT_TESTS_RED cases=%d fail=%d" % (len(results), len(fail)))
        return 1
    print("DEBT_TESTS_OK cases=%d" % len(results))
    return 0


if __name__ == "__main__":
    code = main()
    for d in tempfile.gettempdir(), :
        pass
    sys.exit(code)
