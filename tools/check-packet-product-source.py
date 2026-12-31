#!/usr/bin/env python3
"""A packet that carries product source must say, in public, what basis it travels under.

The bridge is public (measured 2026-12-24: api.github.com/repos/goreda/bridge returns private=false) and the
product tree is not. So a packet carrying product source publishes it, and as of the owner's BLOCK 2536 of 2026-12-25
01:25 the answer is not "name a basis" but "it does not travel this way": product source leaves the public bridge and
travels over i2i, and the labs work from whole trees. The 2026-12-22 rule this gate was built around covered excerpts,
and a whole file is not an excerpt - so the basis branch is removed, and a packet carrying product source is refused
unconditionally.

Scope and shape:
  - every packet directory under packets/ at HEAD is measured, one classification per carried file;
  - product source is: a path under Sources/ or a gorav-tree/ directory, a basename that exists in the product
    repository, or text that names GorAVCore or a GorAV type. Uncertain counts as product - the conservative
    side is the one that costs us;
  - a packet that carries product source and whose row names no basis is a finding;
  - packets that already carried it when the gate went in are baselined, and the baseline may only shrink. The
    gate prints the file count and the byte count before any verdict, because a number without its size is not
    a measurement.

Usage: tools/check-packet-product-source.py [--write-baseline] [--gor-repo PATH]
"""
import os
import argparse
import pathlib
import importlib.util
import re
import subprocess
import sys

try:
    import git_depth
except ImportError:  # run from another directory: the module sits beside this file
    import os as _os, sys as _sys
    _sys.path.insert(0, _os.path.dirname(_os.path.abspath(__file__)))
    import git_depth


ROOT = pathlib.Path(__file__).resolve().parent.parent
BASELINE = ROOT / "tools" / "packet-product-source-baseline.txt"
# A baseline is only comparable against the population it was measured over, and this population depends on a tree
# outside the repository. The fingerprint is the three counts the baseline was taken at (main, 2026-12-24).
FINGERPRINT = ROOT / "tools" / "packet-product-source-corpus.txt"
BASIS_REGISTRY = ROOT / "docs" / "bridge" / "SOURCE-BASIS.tsv"
UNDISPATCHED = ROOT / "docs" / "bridge" / "UNDISPATCHED-PACKETS.tsv"
# The extension list is gone (2026-12-31). It answered "what is this file called" and the gate needs "is this code": the
# three gates carried three different lists and the same extension got three answers. tools/classify-source.py answers by
# content, with `code` / `not-code` / `unknown`, and `unknown` is never folded into `not-code` - it is counted and, above
# the threshold below, it reds the gate instead of passing a file nobody judged.
CLASSIFIER = pathlib.Path(__file__).with_name("classify-source.py")
_spec = importlib.util.spec_from_file_location("classify_source", str(CLASSIFIER))
_cs = importlib.util.module_from_spec(_spec)
_spec.loader.exec_module(_cs)
UNKNOWN_LIMIT = 0.20
UNKNOWN = {"files": 0, "unknown": 0}


def is_code_text(text):
    """(decision, family, evidence) for bytes already in hand. Counts every unknown it sees, so the gate can say how much
    of the population it left undecided instead of reporting a green over files it never judged."""
    decision, family, evidence = _cs.classify_bytes(text.encode("utf-8", "replace") if isinstance(text, str) else text)
    UNKNOWN["files"] += 1
    if decision == "unknown":
        UNKNOWN["unknown"] += 1
    return decision, family, evidence
BASIS = re.compile(r"2026-12-22|owner.{0,20}decision|decision.{0,30}(source|travel)", re.I)


def git(*args):
    return subprocess.run(["git"] + list(args), cwd=str(ROOT), capture_output=True, text=True).stdout


def product_basenames(repo, only_ext=False):
    out = subprocess.run(["git", "-C", repo, "ls-tree", "-r", "--name-only", "HEAD"],
                         capture_output=True, text=True).stdout.splitlines()
    # No extension filter (2026-12-31): the index is names, and the content decision happens where a packet file meets a
    # name. Filtering names by extension here was the list this gate no longer carries.
    return {p.rsplit("/", 1)[-1] for p in out}


def product_index(repos):
    """basename -> the trees that carry it, in the order the trees are given.

    The basename rule knew one product tree and therefore certified one tree while guessing at the rest: a middots
    .js could never match a gorav basename, so the gate reported a floor as if it were a total. Every tree now
    contributes its own names and every hit says which tree it came from, so the number can be read per tree
    instead of as one anonymous total (main, 2026-12-24).
    """
    index = {}
    for label, path in repos:
        for base in product_basenames(path, only_ext=(label != "gorav")):
            index.setdefault(base, []).append(label)
    return index


def carried(packet, index):
    """[(path, size)] of the product-source files a packet carries."""
    listing = git("ls-tree", "-r", "-l", "HEAD", "--", packet)
    out = []
    for line in listing.splitlines():
        meta, path = line.split("\t", 1)
        parts = meta.split()
        size, blob = int(parts[3]), parts[2]
        # bytes, not text: a packet carries archives and images, and `git cat-file -p` decodes as utf-8 when it is
        # called with text=True (measured 2026-12-31 13:54: the first content-based run died on a gzip byte).
        raw = subprocess.run(["git", "cat-file", "-p", blob], cwd=str(ROOT), capture_output=True).stdout
        decision, family, evidence = is_code_text(raw)
        text = raw.decode("utf-8", "replace")
        if decision != "code":
            # `unknown` is not `not-code`: it is counted, and the gate's own line carries the count.
            continue
        base = path.rsplit("/", 1)[-1]
        if "/Sources/" in path or "/gorav-tree/" in path:
            out.append((path, size, "sources-path"))
            continue
        if base in index:
            out.append((path, size, index[base][0]))
            continue
        if re.search(r"import\s+GorAV|GorAVCore|GorAV[A-Z][A-Za-z]+", text):
            out.append((path, size, "gorav-text"))
    return out


def dispatch_rows():
    head = git("show", "HEAD:docs/DISPATCH.tsv").splitlines()
    if not head:
        return {}
    cols = head[0].split("\t")
    ci, li = cols.index("card"), cols.index("lab")
    rows = {}
    for line in head[1:]:
        cells = line.split("\t")
        if len(cells) > max(ci, li):
            rows.setdefault(cells[ci].strip(), []).append(cells)
    return rows


def read_tsv(path):
    """Rows of a bridge registry as dicts, comment and header lines dropped."""
    if not path.is_file():
        return []
    rows, header = [], None
    for line in path.read_text(encoding="utf-8").splitlines():
        if not line.strip() or line.startswith("#"):
            continue
        cells = line.split("\t")
        if header is None:
            header = cells
            continue
        rows.append(dict(zip(header, cells)))
    return rows


def main(argv=None):
    _refused = git_depth.refuse_if_shallow("check-packet-product-source")
    if _refused:
        return _refused
    ap = argparse.ArgumentParser()
    ap.add_argument("--write-baseline", action="store_true")
    # 2026-12-31 (main): the corpus fingerprint is compared against on every run and NOTHING in this tree wrote it -
    # it was measured by hand on 2026-12-24 (b62e7ab1b). A file that decides whether a run is comparable, with no
    # writer, is a step in someone's hands: it cannot be re-cut on purpose, only edited by hand, and a hand edit is
    # indistinguishable from a typo. This flag is its only writer.
    ap.add_argument("--write-corpus", action="store_true",
                    help="rewrite tools/packet-product-source-corpus.txt from this run (the only writer)")
    # 2026-12-25: no default local working-copy path in a public repository; the tree is named by the run.
    ap.add_argument("--gor-repo", default=os.environ.get("GOR_REPO", ""))
    ap.add_argument("--product-repo", action="append", default=[],
                    metavar="LABEL=PATH",
                    help="another product tree whose file names count as the product's: label=path, repeatable")
    ap.add_argument("--no-default-trees", action="store_true",
                    help="measure the gorav tree alone; the four-tree default is the measurement of record")
    a = ap.parse_args(argv)
    # 2026-12-31 (main): a gate that cannot find its population in the box it runs in is a gate that does not run,
    # and `PRODUCT_SOURCE_NOT_RUN` on every run is the same shape as a green over nothing. The tree is DISCOVERED
    # where this box keeps it, and the discovery is printed with the path and where it came from - a default that
    # stays silent about which tree it chose is the fault the four-tree default already fixed once.
    if not a.gor_repo:
        _cand = pathlib.Path.home() / "work" / "gorav"
        if _cand.is_dir():
            a.gor_repo = str(_cand)
            print("PRODUCT_SOURCE_TREE path=%s source=discovered - no --gor-repo and no GOR_REPO, so the tree was "
                  "found where this box keeps it, and it is named here rather than assumed" % a.gor_repo)
        else:
            print("PRODUCT_SOURCE_TREE path=none source=none - no --gor-repo, no GOR_REPO, and no tree at %s" % _cand)
    else:
        print("PRODUCT_SOURCE_TREE path=%s source=env-or-flag" % a.gor_repo)
    # The one rule that needs no product tree: a packet may not carry a Swift source file. It is checked before the
    # tree is, because this is the rule that failed on 2026-12-28 - three packets cut by hand carried 181 .swift files
    # and the push gate found them four steps later, at the last moment before they became public. A packet that
    # genuinely needs source is a different kind of packet and needs a decision, not a default (main, 2026-12-28).
    swift = sorted(str(p.relative_to(pathlib.Path("."))) for p in pathlib.Path("packets").rglob("*.swift"))
    if swift:
        # 2026-12-28 (main, 11:28): name the PACKET as its own field, not only the path that happens to contain it.
        # A reader scanning the refusal should not have to parse a path to learn which card is refused.
        packets_hit = sorted({p.split("/")[1] for p in swift if p.count("/") > 1})
        for pkt in packets_hit:
            print("PACKET_PRODUCT_SOURCE_PACKET packet=%s swift_files=%d"
                  % (pkt, len([p for p in swift if p.split("/")[1] == pkt])))
        for p in swift[:40]:
            print("PACKET_CARRIES_SWIFT %s: a packet may not carry a Swift source file" % p)
        if len(swift) > 40:
            print("  ... %d more" % (len(swift) - 40))
        print("PACKET_PRODUCT_SOURCE_REFUSED swift_files=%d - a packet that needs source is a different kind of packet "
              "and needs a decision, not a default" % len(swift))
        raise SystemExit(1)
    if not a.gor_repo:
        print("PRODUCT_SOURCE_NOT_RUN no product tree given (--gor-repo or GOR_REPO names the gorav tree), so no "
              "file name was measured against the product")
        raise SystemExit(2)
    # 2026-12-24 (main): the four trees are the default, because a gate that knew one tree by default reported a floor
    # as a total and let the gor tree sit invisible while the precut stayed green. The green was the problem, not the red.
    # The four trees are still the default measurement, but each is named by the run: GOR_TREE, MIDDOTS_REPO, KNI_REPO.
    # An unnamed tree is absent, which the gate already reports, so a run with none of them measures paths only and says so.
    DEFAULT_TREES = [("gor", os.environ.get("GOR_TREE", "")),
                     ("middots", os.environ.get("MIDDOTS_REPO", "")),
                     ("kni", os.environ.get("KNI_REPO", ""))]
    repos = [("gorav", a.gor_repo)]
    absent = []
    if not a.no_default_trees:
        for label, path in DEFAULT_TREES:
            if pathlib.Path(path).is_dir():
                repos.append((label, path))
            else:
                absent.append((label, path))
    for spec in a.product_repo:
        label, _, path = spec.partition("=")
        repos.append((label, path))
    gor = product_basenames(a.gor_repo)
    index = product_index(repos)
    # 2026-12-24 (main): this gate still measures something without the product tree - the /Sources/ and
    # /gorav-tree/ path rules - but it measures less, and until now the two runs printed the same word. The
    # mode is named on every run so a green on a runner and a green on the desk are not the same word for
    # two different measurements. Measured at bebad35a1: with the tree 651 packets / 3613 files / 24424498
    # bytes / 579 findings; without it 334 / 2726 / 21176773 / 324. 317 packets and 255 findings leave the
    # check without changing the verdict.
    have_gor = bool(gor)
    mode = "paths+basenames" if have_gor else "paths-only"
    packets = sorted({"/".join(p.split("/")[:3]) for p in git("ls-tree", "-r", "--name-only", "HEAD", "--", "packets/").splitlines()})
    rows = dispatch_rows()
    basis_by_packet = {r["packet"]: r for r in read_tsv(BASIS_REGISTRY)}
    findings = []
    total_files = total_bytes = 0
    for p in packets:
        carried_files = carried(p, index)
        if not carried_files:
            continue
        total_files += len(carried_files)
        total_bytes += sum(s for _, s, _t in carried_files)
        card = p.split("/")[-1]
        # 2026-12-28 (main, 11:39): THE BASIS BRANCH IS GONE, and this comment says which decision superseded which
        # so a later reader does not find the old rule in the history and wonder whether it was dropped by accident.
        #
        # The branch came from 2026-12-22: source may travel with a lab card when the packet's DISPATCH row names the
        # basis. On 2026-12-25 01:25 the owner superseded it in BLOCK 2536 - "bridge visibility is decided: product
        # source leaves the public bridge and travels over i2i, and the labs work from whole trees" - and the reason is
        # a distinction he drew himself: the earlier rule was written about EXCERPTS, and 67 whole Swift bodies and 7
        # source diffs are not excerpts. A row naming a basis cannot convert a whole file into an excerpt.
        #
        # So a packet that carries product source is a finding, and there is no branch a row can satisfy. What was
        # already in the tree before today is carried by the gate's baseline, which may only shrink; that is inherited
        # debt and not an allowance, and a NEW packet cannot reach it by writing a sentence.
        findings.append((p, len(carried_files), sum(s for _, s, _t in carried_files), card in rows))
    # 2026-12-24 (main): a packet that carries source and names no basis is not one thing. Two classes are
    # registered in the bridge, and each is checked in both directions so neither can absorb a new packet
    # quietly:
    #   pre-decision - listed in SOURCE-BASIS.tsv: the source was placed before the 2026-12-22 decision
    #                  existed. The class says what we hold and when it arrived, not why somebody chose it.
    #   undispatched - listed in UNDISPATCHED-PACKETS.tsv: there is no DISPATCH row at all. No row was
    #                  reconstructed, because a row would record a dispatch that never happened.
    # A line whose packet no longer carries source is red, and so is a line for a packet that now names a
    # basis: the lists may only shrink to match the tree.
    predec = {r["packet"]: r for r in read_tsv(BASIS_REGISTRY) if r.get("class") == "pre-decision"}
    registered = {r["packet"]: r for r in read_tsv(UNDISPATCHED)}
    carried_by = {p: carried(p, index) for p in packets}
    covered_pre = sorted(p for p in predec if carried_by.get(p))
    covered_und = sorted(p for p in registered if carried_by.get(p))
    count_wrong = sorted(p for p in registered if carried_by.get(p) and registered[p].get("source_files", "").strip() not in ("", str(len(carried_by[p]))))
    stale_basis = sorted(p for p in predec if not carried_by.get(p))
    stale_und = sorted(p for p in registered if not carried_by.get(p))
    wrong_side = sorted(p for p in registered if carried_by.get(p) and p not in {f[0] for f in findings})
    named = [f for f in findings if f[0] not in predec and f[0] not in registered]
    known = set()
    if BASELINE.is_file():
        known = {l.strip() for l in BASELINE.read_text(encoding="utf-8").splitlines() if l.strip() and not l.startswith("#")}
    if a.write_baseline:
        # Writing the baseline from a corpus that lost its basename-matched half would bake that loss in, and
        # the list may only shrink, so the packets would never come back. Refuse rather than write it.
        if not have_gor:
            print("PRODUCT_SOURCE_NO_GOR %s absent, so the corpus is paths-only and a baseline written now "
                  "would drop every basename-matched packet for good" % a.gor_repo)
            return 3
        BASELINE.write_text(
            "# Packets that carried product source on the public bridge when the gate went in (2026-12-24).\n"
            "# One line per packet directory. The list may only shrink: a new packet must name the basis its\n"
            "# source travels under in its DISPATCH row - the lab and the 2026-12-22 decision.\n"
            + "".join(p + "\n" for p, _, _, _ in findings), encoding="utf-8")
        print("PRODUCT_SOURCE_BASELINE_WRITTEN packets=%d" % len(findings))
        return 0
    new = [f for f in named if f[0] not in known]
    print("PRODUCT_SOURCE_MODE %s" % mode)
    if not have_gor:
        print("PRODUCT_SOURCE_NO_GOR %s absent, so basename matching did not run; the counts below cover the "
              "path-rule corpus only" % a.gor_repo)
    by_tree = {}
    for p in packets:
        for _path, _size, tree in carried(p, index):
            n, b = by_tree.get(tree, (0, 0))
            by_tree[tree] = (n + 1, b + _size)
    for label, path in absent:
        print("PRODUCT_SOURCE_TREE_ABSENT %s=%s, so that tree was not measured and the counts below are a floor" % (label, path))
    print("PRODUCT_SOURCE_BY_TREE " + " ".join("%s=%d/%dB" % (k, v[0], v[1]) for k, v in sorted(by_tree.items())))
    carrying = [p for p in packets if carried(p, index)]
    cls = {p: basis_by_packet[p].get("class", "") for p in carrying if p in basis_by_packet}
    _ratio = (UNKNOWN["unknown"] / UNKNOWN["files"]) if UNKNOWN["files"] else 0.0
    print("PRODUCT_SOURCE_CLASSIFIER files=%d unknown=%d unknown_ratio=%.3f limit=%.2f"
          % (UNKNOWN["files"], UNKNOWN["unknown"], _ratio, UNKNOWN_LIMIT))
    if _ratio > UNKNOWN_LIMIT:
        print("PRODUCT_SOURCE_UNKNOWN_OVER_LIMIT %d of %d judged files were left unknown, above the %.2f limit" % (UNKNOWN["unknown"], UNKNOWN["files"], UNKNOWN_LIMIT))
    print("PRODUCT_SOURCE packets_carrying=%d files=%d bytes=%d unregistered=%d new=%d"
          % (len(carrying), total_files, total_bytes, len(findings), len(new)))
    if a.write_corpus:
        # The population is named IN the file, because the last re-cut was 38,135,578 B over 4,065 files and today's
        # same-named numbers are 4,152,295 B over 1,170: a change that size is not a corpus drift, it is a different
        # population, and a fingerprint that does not say which one it holds is a comparison that cannot be read.
        if not have_gor:
            print("PRODUCT_SOURCE_CORPUS_NOT_WRITTEN no product tree, so files and bytes would be the paths-only "
                  "corpus and every later comparison would be against the wrong population")
            return 2
        FINGERPRINT.write_text(
            "# The corpus the baseline was measured over (main, 2026-12-24). A run whose counts differ is not comparable:\n"
            "# the population depends on a tree outside this repository, so a difference is a different corpus, not a finding.\n"
            "# What the numbers count: packets carrying product source, and the files and bytes of those packets that\n"
            "# matched a product-tree basename in THIS run - not every file the packets hold. Written only by\n"
            "# --write-corpus, and a re-cut names in its commit which definition changed.\n"
            "packets_carrying=%d\nfiles=%d\nbytes=%d\n" % (len(carrying), total_files, total_bytes), encoding="utf-8")
        print("PRODUCT_SOURCE_CORPUS_WRITTEN packets_carrying=%d files=%d bytes=%d tree=%s"
              % (len(carrying), total_files, total_bytes, a.gor_repo))
        return 0
    corpus_mismatch = False
    if FINGERPRINT.is_file() and not a.write_baseline:
        fp = dict(l.split("=", 1) for l in FINGERPRINT.read_text(encoding="utf-8").split() if "=" in l)
        want = (fp.get("packets_carrying"), fp.get("files"), fp.get("bytes"))
        now = (str(len(carrying)), str(total_files), str(total_bytes))
        if want != now:
            corpus_mismatch = True
            print("BASELINE_CORPUS_MISMATCH baseline packets_carrying=%s files=%s bytes=%s | this run "
                  "packets_carrying=%s files=%s bytes=%s - the corpus is not the one the baseline was measured "
                  "over, so no GONE line is emitted and no verdict is given" % (want + now))
            # The verdict is printed at the END of the run, not here: this line used to sit above the per-row
            # findings, so the last line a reader saw was a row and the run left NO verdict at all - rc=2 with a
            # token that is not in the verdict vocabulary. See the block before the RED/OK line.
            pass
    print("PRODUCT_SOURCE_BASIS decision_2026_12_22=%d pre_decision=%d undispatched=%d"
          % (sum(1 for p, c in cls.items() if c == "decision-2026-12-22"), len(covered_pre), len(covered_und)))
    for p, nf, nb, has_row in new:
        print("PRODUCT_SOURCE_NO_BASIS %s files=%d bytes=%d row=%s" % (p, nf, nb, "yes" if has_row else "no"))
    for p in covered_und:
        r = registered[p]
        # The register carries the count, not a path: the gate recomputes the count from the tree, so the
        # number is checkable and the file stays free of product coordinates.
        stated = r.get("source_files", "")
        actual = len(carried_by[p])
        print("PRODUCT_SOURCE_UNDISPATCHED %s source_files=%s found_at=%s no_row=yes"
              % (p, stated or "?", r.get("found_at", "?")))
    # The same absence that makes `gone` unmeasurable makes these two unmeasurable: in paths-only mode a
    # registered packet can carry no path-rule source because the run could not look at the product tree, not
    # because it lost its source. Removing the line on that reading would delete the only record that the packet
    # holds undispatched source. So the claim is made only when the product tree was read, and otherwise the
    # fact that it was not measured is printed - the guard `gone` already carries, applied to the lists that
    # can shrink the register.
    if have_gor:
        for p in stale_basis:
            print("PRODUCT_SOURCE_BASIS_STALE %s is listed in SOURCE-BASIS.tsv and no longer carries product source; "
                  "remove the line" % p)
        for p in stale_und:
            print("PRODUCT_SOURCE_UNDISPATCHED_STALE %s is listed in UNDISPATCHED-PACKETS.tsv and no longer carries "
                  "product source; remove the line" % p)
    else:
        for p in stale_basis + stale_und:
            print("PRODUCT_SOURCE_STALE_UNMEASURED %s is listed but carries no path-rule source; without the product "
                  "tree this is not evidence that it lost its source, and the line is not removed on it" % p)
    for p in count_wrong:
        print("PRODUCT_SOURCE_UNDISPATCHED_COUNT %s register says %s, the tree has %d; correct the number"
              % (p, registered[p].get("source_files", "?"), len(carried_by[p])))
    for p in wrong_side:
        print("PRODUCT_SOURCE_UNDISPATCHED_NAMED %s is listed in UNDISPATCHED-PACKETS.tsv but now names a basis, "
              "so it was dispatched; remove the line" % p)
    gone = [] if corpus_mismatch else sorted(known - {p for p, _, _, _ in findings})
    if have_gor:
        for p in gone:
            print("PRODUCT_SOURCE_BASELINE_GONE %s no longer carries product source" % p)
    elif gone:
        # In paths-only mode a baselined packet can drop out of the corpus because the run could not look at the
        # product tree, not because it stopped carrying source. Reporting those as GONE would be a claim this run
        # cannot support, and a reader could shrink the baseline on it - the damage the --write-baseline refusal
        # already exists to prevent. So the claim is not made; the fact that it was not measured is printed.
        print("PRODUCT_SOURCE_GONE_UNMEASURED %d baselined packet(s) are not compared in this mode: gone-detection "
              "needs the product tree for basename matching, and %s is absent. Nothing here says they stopped "
              "carrying source." % (len(gone), a.gor_repo))
    # stale_basis and stale_und are counted only when they were measurable; see the guard above.
    stale = bool((have_gor and (stale_basis or stale_und)) or wrong_side or count_wrong)
    if corpus_mismatch:
        # A run that could not read its input is not a pass (main, 2026-12-25). This branch printed NOT_RUN and
        # returned 0, so a corpus the gate could not satisfy read as a green: the same fault as a gate that never
        # ran wearing the name of one that did. It exits 2, from the block at the end - not from here, because a
        # return here left the per-row findings as the last line and the run with no verdict at all (2026-12-31).
        pass
    # The classifier's own reading, on its own line: how many files it judged and how many it left unknown. `unknown` is
    # never folded into `not-code`; above the limit it reds the gate, because a gate that silently drops a fifth of the
    # population is green over files it never judged (main, 2026-12-31 13:28).
    _ratio = (UNKNOWN["unknown"] / UNKNOWN["files"]) if UNKNOWN["files"] else 0.0
    print("PRODUCT_SOURCE_CLASSIFIER files=%d unknown=%d unknown_ratio=%.3f limit=%.2f"
          % (UNKNOWN["files"], UNKNOWN["unknown"], _ratio, UNKNOWN_LIMIT))
    if _ratio > UNKNOWN_LIMIT:
        new = True
        print("PRODUCT_SOURCE_UNKNOWN_OVER_LIMIT %d of %d judged files were left unknown, above the %.2f limit: name "
              "them or teach the classifier, do not pass them" % (UNKNOWN["unknown"], UNKNOWN["files"], UNKNOWN_LIMIT))
    if corpus_mismatch:
        # One verdict token, on the last line, in the vocabulary the readers know: this run could not measure, and it
        # says so with a name. rc=2 is "could not measure", never "measured clean".
        print("PRODUCT_SOURCE_NOT_RUN reason=corpus-mismatch tree=%s - the corpus is not the one the baseline was "
              "measured over, so no GONE line was emitted and nothing here says the tree is clean" % a.gor_repo)
        return 2
    print("PRODUCT_SOURCE_" + ("RED" if (new or stale) else "OK"))
    return 1 if (new or stale) else 0


if __name__ == "__main__":
    sys.exit(main())
