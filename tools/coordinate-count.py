#!/usr/bin/env python3
"""Count product coordinates in the bridge's public rows, with the discriminator named.

The rule this counts by (main, 2026-12-27 12:38): a 40-hex token is a HIT only when it is a product coordinate. A
token that resolves as a commit in this repository is a PACKET PIN, which the row is allowed to carry, and it is not a
hit. The first version of this count did not make that distinction, so it read 1977 where the card's own measure read
~1350, and two numbers that measure different sets were being compared - which is the fault this file exists to stop.

So every number here is printed with what it counts, and the pin/hit split is its own column. Nothing in this file
rewrites a row; it measures.

Usage: coordinate-count.py [--rev <rev>] [file ...]
"""
import os
import re
import subprocess
import sys

FILES = ["QUEUE-1NS.md", "QUEUE-IN2TINCT.md", "docs/DISPATCH.tsv", "RETURNS-1NS.md", "RETURNS-IN2TINCT.md",
         "LAB-BOARD.md", "INBOX-1NS.md", "INBOX-IN2TINCT.md", "INBOX-1NSTINCT.md", "INBOX-GOR.md",
         "INBOX-GORAV.md", "INBOX-MIDDOTS.md"]
# A named column whose whole job is to carry a pin. A token here is never a hit, whatever it resolves to.
PIN_COLUMNS = {"packet_commit", "superseded_packet_commit", "landing_commit", "pin", "packet"}
SHA40 = re.compile(r"\b[0-9a-f]{40}\b")
# A revision is hex, and hex that is all digits is a number: a date stamp inside a packet or block identifier looks
# exactly like one of these and is not a revision. The lookahead requires at least one a-f, which a date stamp never
# has.
# A hex string inside a word is a word: "embeddedfonts" contains eight hex characters. The guards refuse a token
# that a letter or digit touches on either side.
SHORT = re.compile(r"(?<![0-9A-Za-z])(?=[0-9a-f]{0,11}[a-f])[0-9a-f]{7,12}(?![0-9A-Za-z])")
PATTERNS = {
    "file:line": re.compile(r"\b[A-Za-z0-9_+-]+\.swift:\d+"),
    "Sources/": re.compile(r"\bSources/[A-Za-z0-9_+-]+"),
    # "block 0205 B" is a block identifier, not a byte count: a bare B after a number is a unit only when the number
    # is not part of a block or packet name. The lookbehind refuses the two words the desk writes before a block number.
    "bytes": re.compile(r"(?<!block )(?<!blocks )(?<!blok )\b\d[\d,]*\s+(?:B|bytes)\b"),
}
# A line number that lost its file name is still a coordinate: the rule says a row carries no line number, not no
# "file:line". It gets its own field and is never folded into file:line, because one number that means two things is
# the defect this counter exists to stop. A clock time, a ratio or a port is not a line number and is not counted:
# the lookbehind refuses a token that follows a digit, which is what a clock time is.
BARE_COLON = re.compile(r"(?<![0-9A-Za-z_]):[0-9]{1,4}(?![0-9])")
# A pass/fail tally ("FAIL lines 0/0/0") is a count of lines, not a reference to one, so a slash after the
# number rules it out.
BARE_WORD = re.compile(r"\blines?\s+[0-9]{1,4}\b(?!/)")
# A product file name with no path in front is still a product coordinate. A name that is part of a path or of a
# file-and-line pair is counted by those fields already, so it is excluded here: the lookbehind refuses a name that
# follows a slash or a word character, the lookahead refuses one that a line number follows.
# Every source extension the product trees carry, not one of them (main, 2026-12-28 14:52: a C file in gorav is the same
# class as a swift file, and a class narrowed to one extension under-counts by exactly the files it cannot see).
BARE_SWIFT = re.compile(r"(?<![A-Za-z0-9_/-])[A-Za-z][A-Za-z0-9_]*\.(?:swift|c|h|m|mm)\b(?!:\d)")


def resolves(token, repo="."):
    """A tree that is not on this box is UNMEASURABLE HERE, not a crash (main, 2026-12-28 14:52): the machines without a
    product tree are exactly the machines where an independent check runs, so a counter that dies there measures only
    the machines that already agree with it."""
    if not os.path.isdir(repo):
        return False
    commits = reachable(repo)
    if len(token) == 40:
        return token in set(commits)
    return any(c.startswith(token) for c in commits)


# 2026-12-28 (main, 15:15): A PUBLISHED NUMBER MAY NOT DEPEND ON THE LOCAL OBJECT DATABASE. Resolving with
# `git cat-file -e` asks this repository's object store, and a worktree that has been worked in carries unreachable
# loose commits a reader cannot see. Measured on one commit, one pair: the worktree resolved two 40-hex tokens as pins
# (pins40=17 against 15, pins-short=631 against 581, unresolved-hex=564 against 614, hits=226 against 228). A token now
# resolves against what the READER can reach - the commits reachable from the remote refs - and where a repository has
# no remote refs the oracle falls back to local refs and SAYS SO, because a silent fallback is the defect itself.
_REACHABLE, _ORACLE = {}, set()


def reachable(repo):
    if repo not in _REACHABLE:
        out = subprocess.run(["git", "-C", repo, "rev-list", "--remotes"],
                             capture_output=True, text=True).stdout.split()
        if not out:
            out = subprocess.run(["git", "-C", repo, "rev-list", "--all"],
                                 capture_output=True, text=True).stdout.split()
            _ORACLE.add("local-all:%s" % repo)
        _REACHABLE[repo] = out
    return _REACHABLE[repo]


def in_path(text, pos, token):
    """A revision inside a path is part of the path. The desk's rule allows a path, so it is not a coordinate."""
    start = text.rfind(" ", 0, pos)
    end = text.find(" ", pos + len(token))
    word = text[start + 1:end if end != -1 else len(text)]
    return "/" in word


# 2026-12-28 (main, 11:14): the product side of this split was one tree, so a product commit from any other product
# repository was classified "unknown" - and the unknown bucket is where a leak would hide. Measured at 11:15: of the 319
# distinct unknown tokens in the twelve files, 10 resolve as commits in the middots tree and were therefore product
# coordinates this counter could not see. The product side is now a LIST, and a token counts as a product sha when any
# tree on it can open it.
PRODUCT_REPOS = [p for p in os.environ.get('BRIDGE_PRODUCT_REPOS', '').split(':') if p] or [
    '/home/sandbox/work/gorav', '/home/sandbox/work/middots', '/home/sandbox/work/middots-mailing',
    '/home/sandbox/work/kni']


def in_product(token):
    return any(resolves(token, repo) for repo in PRODUCT_REPOS if os.path.isdir(repo))


def short_split(text, product_repo):
    """Short revisions, counted once per occurrence and split by what each occurrence is.

    A token that sits inside a path in one place and stands alone in another is a path there and a revision here, so the
    decision is per occurrence. Deciding per token dropped the standalone occurrence too, which made the count smaller
    than the text it measured.
    """
    product = pins = unknown = 0
    seen = {}
    for m in SHORT.finditer(text):
        token = m.group(0)
        if in_path(text, m.start(), token):
            continue
        if token not in seen:
            if in_product(token) or resolves(token, product_repo):
                seen[token] = "product"
            elif resolves(token):
                seen[token] = "pin"
            else:
                seen[token] = "unknown"
        if seen[token] == "product":
            product += 1
        elif seen[token] == "unknown":
            unknown += 1
        else:
            pins += 1
    return product, pins, unknown


def read(rev, path):
    if rev is None:
        try:
            return open(path, encoding="utf-8", errors="replace").read()
        except OSError:
            return None
    r = subprocess.run(["git", "show", "%s:%s" % (rev, path)], capture_output=True, text=True)
    return r.stdout if r.returncode == 0 else None


def free_text(text, path):
    """The text with named pin columns removed, so a pin in its own column cannot be counted as a hit."""
    if not path.endswith(".tsv"):
        return text
    out = []
    head = None
    for line in text.split("\n"):
        cells = line.split("\t")
        if head is None:
            head = cells
            out.append(line)
            continue
        keep = [c for i, c in enumerate(cells) if i >= len(head) or head[i].strip() not in PIN_COLUMNS]
        out.append("\t".join(keep))
    return "\n".join(out)


def main(argv):
    rev = None
    product_repo = "/home/sandbox/work/gorav"
    emit = None
    files = []
    i = 0
    while i < len(argv):
        if argv[i] == "--rev":
            rev = argv[i + 1]
            i += 2
            continue
        if argv[i] == "--emit":
            emit = argv[i + 1]
            i += 2
            continue
        if argv[i] == "--product-repo":
            product_repo = argv[i + 1]
            i += 2
            continue
        files.append(argv[i])
        i += 1
    files = files or FILES
    # printed BEFORE the loop: a reader who sees a crash or an empty class must already know which tree was missing.
    print("COORDINATES_ORACLE object_oracle=%s product_repos=%s bridge=. missing=%s"
          % (('remote-refs' if not _ORACLE else ','.join(sorted(_ORACLE))),
             ':'.join(r for r in PRODUCT_REPOS if os.path.isdir(r)),
             ':'.join(r for r in PRODUCT_REPOS if not os.path.isdir(r)) or 'none'))
    total_hits = total_pins = total_bare = total_prod = total_unknown = total_swift = 0
    # The bytes class is a MEASUREMENT, not a coordinate (main, 2026-12-28 14:32): 17,808 bytes names nothing, resolves
    # nowhere, and writing a reference over it deletes a measurement to gain an identity that does not exist. It is
    # counted and printed as its own field on every run - a class that stops being counted is a class that becomes
    # invisible, and this one must stay visible so that growth shows.
    total_measure = 0
    # A sha in a hit position is an IDENTITY, not a locator (main, 2026-12-28 14:43): it names no file, resolves nowhere
    # in the bridge, rebuilds no bytes, and it is the only check that a landing's bytes are the bytes claimed. Turning it
    # into a reference would destroy the one verifiable thing in the row. Counted and printed every run as identity=.
    total_identity = 0
    total_short_pins = 0
    print("scope: the text of the named files - paths, .swift names, line numbers, byte counts and short revisions. "
          "The contents of archives (.tar, .zip, .gz) are NOT opened and are outside this count; a clean result here "
          "says nothing about what is packed inside them")
    print("rule: a 40-hex token that resolves as a commit in this repository is a packet pin, not a hit; a token in a "
          "named pin column is never a hit; the three path/byte patterns are hits wherever they appear; a line number "
          "without a file name is a bare-line coordinate and is counted on its own, never folded into file:line; a "
          "short revision counts as product-sha only when it resolves as a commit in the product tree; a product file "
          "name with no path in front is counted as bare-file")
    for f in files:
        text = read(rev, f)
        if text is None:
            continue
        body = free_text(text, f)
        counts = {k: len(v.findall(body)) for k, v in PATTERNS.items()}
        bare = len(BARE_COLON.findall(body)) + len(BARE_WORD.findall(body))
        bare_swift = len(BARE_SWIFT.findall(body))
        prod_short, pin_short, unknown_short = short_split(body, product_repo)
        total_short_pins += pin_short
        tokens = set(SHA40.findall(body))
        pins = {t for t in tokens if resolves(t)}
        hits = tokens - pins
        total = sum(counts.values()) + len(hits)
        total_hits += total
        total_pins += len(pins)
        total_bare += bare
        total_swift += bare_swift
        total_prod += prod_short
        total_unknown += unknown_short
        total_measure += counts["bytes"]
        total_identity += len(hits)
        print("%-24s hits=%-5d (file:line %-4d Sources/ %-4d bytes %-4d sha %-3d) pins=%-3d bare-line=%-4d "
              "product-sha=%-4d unresolved-hex=%-5d bare-file=%-4d pins-short=%d"
              % (f, total, counts["file:line"], counts["Sources/"], counts["bytes"], len(hits), len(pins), bare,
                 prod_short, unknown_short, bare_swift, pin_short))
    if emit:
        with open(emit, "w", encoding="utf-8") as fh:
            fh.write("scope: the text of the named files; archive contents (.tar, .zip, .gz) are NOT opened\n")
            fh.write("hits=%d\n" % total_hits)
            fh.write("bare-line=%d\n" % total_bare)
            fh.write("product-sha=%d\n" % total_prod)
            fh.write("unresolved-hex=%d\n" % total_unknown)
            fh.write("bare-file=%d\n" % total_swift)
            fh.write("pins40=%d\n" % total_pins)
            fh.write("pins-short=%d\n" % total_short_pins)
    # The oracle list is printed on every run: a constant nobody re-reads is how the middots hole opened, and a reader
    # who can see the list can see the gap (main, 2026-12-28 11:19).

    print("COORDINATES measurement=%d identity=%d" % (total_measure, total_identity))
    # Every field names its own population on the same line (main, 2026-12-28 14:47). Four times today a reader quoted a
    # number with the wrong population beside it - 452 against 320, 315 against 293, 17 against 55, 131 against 2 - and
    # each time the cause was the same: the line printed a number and not what it counted.
    print("COORDINATES_POPULATION files=%d scope=the named files' text, archive contents not opened; "
          "hits=every coordinate-shaped token in those files INCLUDING the bytes and identity classes; "
          "measurement=byte counts, a size names nothing and resolves nowhere; identity=sha tokens, an identity and "
          "not a locator; bare-file=a product file name with no path in front; pins-short=short revisions in pin "
          "positions; bare-line=a line number that lost its file name" % len(files))
    print("COORDINATES hits=%d pins40=%d pins-short=%d bare-line=%d product-sha=%d unresolved-hex=%d bare-file=%d (six fields, six sets: pins are "
          "allowed by the rule and are not hits; a bare line number is a coordinate that lost its file name; a short "
          "revision that resolves in the product tree is a product coordinate; a short revision that resolves in "
          "neither tree is unmeasurable here and is named rather than counted as a hit; a product file name with no "
          "path in front is its own count)"
          % (total_hits, total_pins, total_short_pins, total_bare, total_prod, total_unknown, total_swift))
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
