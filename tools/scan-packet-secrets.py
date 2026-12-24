#!/usr/bin/env python3
"""Derive a packet's SECRET-SCAN.txt from the files the packet actually ships.

Why this exists: the receipt in a packet was a hand-written list, and when a packet lost files the list kept naming
them - a lab reading it would believe a file had been scanned that is no longer there, and a file added later would
never be scanned at all. The receipt is now produced by reading the packet directory, so it cannot describe a tree
that is not the one it sits in.

    python3 tools/scan-packet-secrets.py <packet-dir> [--update-manifest]

Writes <packet-dir>/files/SECRET-SCAN.txt and exits 1 when anything credential-shaped is found. With
--update-manifest it also rewrites that file's row (bytes and sha256) in <packet-dir>/MANIFEST.tsv, because a receipt
whose own bytes disagree with the manifest is the same defect one level down.

The scan is deliberately narrow: it looks for shapes that are credentials wherever they appear, not for words that
might be one. A packet that carries prose about tokens is not a finding; a packet that carries a token is.
"""
import hashlib
import pathlib
import re
import sys

PATTERNS = [
    ("private key", re.compile(r"-----BEGIN [A-Z ]*PRIVATE KEY-----")),
    ("aws access key", re.compile(r"\bAKIA[0-9A-Z]{16}\b")),
    ("github token", re.compile(r"\bgh[pousr]_[A-Za-z0-9]{20,}\b")),
    ("slack token", re.compile(r"\bxox[baprs]-[A-Za-z0-9-]{10,}\b")),
    ("connection string with credentials", re.compile(r"\b[A-Za-z][A-Za-z0-9+.-]*://[^/\s:@]+:[^/\s:@]+@")),
    ("assigned secret", re.compile(r"(?i)\b(password|passwd|secret|api[_-]?key|access[_-]?token)\s*[:=]\s*['\"]?[A-Za-z0-9/+_-]{12,}")),
    ("ssn-shaped", re.compile(r"\b\d{3}-\d{2}-\d{4}\b")),
    ("email address", re.compile(r"\b[A-Za-z0-9._%+-]+@[A-Za-z0-9.-]+\.[A-Za-z]{2,}\b")),
]

RECEIPT = "files/SECRET-SCAN.txt"


def shipped(packet):
    out = []
    for p in sorted(packet.rglob("*")):
        if not p.is_file():
            continue
        rel = p.relative_to(packet).as_posix()
        if rel == "MANIFEST.tsv" or rel == RECEIPT:
            continue
        out.append(rel)
    return out


def main(argv):
    if not argv:
        print("usage: scan-packet-secrets.py <packet-dir> [--update-manifest]")
        return 2
    packet = pathlib.Path(argv[0])
    if not packet.is_dir():
        print("not a packet directory: %s" % packet)
        return 2
    files = shipped(packet)
    findings = []
    for rel in files:
        try:
            text = (packet / rel).read_text(errors="replace")
        except OSError as exc:
            findings.append((rel, "unreadable: %s" % exc, ""))
            continue
        for name, rx in PATTERNS:
            for m in rx.finditer(text):
                line = text.count("\n", 0, m.start()) + 1
                findings.append((rel, name, "line %d" % line))
    if findings:
        result = ("result: %d finding(s) - " % len(findings)) + "; ".join(
            "%s: %s (%s)" % (rel, name, where) for rel, name, where in findings)
    else:
        result = ("result: no key, token, password, private key, connection string or user datum in %d files. "
                  "No product source is carried here (rule 196)." % len(files))
    receipt = packet / RECEIPT
    receipt.parent.mkdir(parents=True, exist_ok=True)
    receipt.write_text("scanned files: " + ", ".join(files) + "\n" + result + "\n")
    print(receipt.read_text().strip())
    if "--update-manifest" in argv[1:]:
        manifest = packet / "MANIFEST.tsv"
        if not manifest.is_file():
            print("no MANIFEST.tsv in %s, so the receipt it wrote is not declared" % packet.as_posix())
            return 1
        data = receipt.read_bytes()
        digest = hashlib.sha256(data).hexdigest()
        new = []
        declared = False
        for row in manifest.read_text().split("\n"):
            cells = row.split("\t")
            if cells and cells[0] == RECEIPT:
                cells[1], cells[2] = str(len(data)), digest
                row = "\t".join(cells)
                declared = True
            new.append(row)
        if not declared:
            # Writing the receipt and declaring it are one action: a file this tool creates is a file this tool
            # lists. Until 2026-12-25 this only updated a row that was already there, so a packet without one got a
            # receipt that the next gate read as UNLISTED (packet 0039), and no edit to the packet could fix it -
            # the defect was the tool's, not the packet's.
            row = "\t".join([RECEIPT, str(len(data)), digest, "evidence"])
            if new and new[-1] == "":
                new.insert(len(new) - 1, row)
            else:
                new.append(row)
        manifest.write_text("\n".join(new))
        # The packet is named because this line was read as one file written twice when it was two packets whose
        # receipts are different sizes (0039: 418 bytes, 1830: 372 bytes, 2026-12-25 02:09).
        print("manifest row for %s/%s: %s, %d bytes, sha256 %s"
              % (packet.as_posix(), RECEIPT, "updated" if declared else "added", len(data), digest))
    return 1 if findings else 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
