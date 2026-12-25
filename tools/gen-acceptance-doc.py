#!/usr/bin/env python3
"""Write the `acceptance` vocabulary into the doc from the one file that holds it.

On 2026-12-25 two seats extended the same column within an hour - one added `disputed`, the other added the refusal
rule - and git merged both because the hunks were neighbours and not overlapping. That worked by luck: both texts
were hand-written, so the next pair of edits lands on the same lines and one silently wins. main's rule after it:
the vocabulary lives in ONE machine-readable place, the doc is generated from it, and a value that is not in the
list is an error rather than a word.

The list is docs/bridge/ACCEPTANCE-VALUES.tsv, one row per value with the sentence that says when it is written and
what it means. This writes the block between the two markers in docs/bridge/DISPATCH-COLUMNS.md:

  python3 tools/gen-acceptance-doc.py            # rewrite the block
  python3 tools/gen-acceptance-doc.py --check    # exit 1 if the doc and the list disagree

`tools/dispatch-status.py --acceptance` reads the same file for its tally, so a value added to the list is counted
without touching the tool, and a value written into DISPATCH that the list does not name makes the count exit
non-zero.
"""
import argparse
import csv
import pathlib
import sys

ROOT = pathlib.Path(__file__).resolve().parent.parent
VALUES = ROOT / "docs" / "bridge" / "ACCEPTANCE-VALUES.tsv"
DOC = ROOT / "docs" / "bridge" / "DISPATCH-COLUMNS.md"
BEGIN = "<!-- BEGIN GENERATED: acceptance values (docs/bridge/ACCEPTANCE-VALUES.tsv) -->"
END = "<!-- END GENERATED -->"


def read_values(path=VALUES):
    if not path.is_file():
        raise SystemExit("ACCEPTANCE_VALUES_MISSING no vocabulary at %s" % path)
    rows = list(csv.DictReader(open(path, encoding="utf-8"), delimiter="\t"))
    out = []
    for r in rows:
        v = (r.get("value") or "").strip()
        if not v:
            continue
        out.append((v, (r.get("written_when") or "").strip(), (r.get("meaning") or "").strip()))
    if not out:
        raise SystemExit("ACCEPTANCE_VALUES_EMPTY %s names no value" % path)
    return out


def block(values):
    words = [v for v, _, _ in values]
    lines = [BEGIN, ""]
    lines.append("One of %d values, on every row, and no empty cell: %s."
                 % (len(words), ", ".join("`%s`" % w for w in words[:-1]) + " and `%s`" % words[-1]
                    if len(words) > 1 else "`%s`" % words[0]))
    lines.append("")
    lines.append("| value | written when | what it means |")
    lines.append("| --- | --- | --- |")
    for v, when, meaning in values:
        lines.append("| `%s` | %s | %s |" % (v, when, meaning))
    lines.append("")
    lines.append(END)
    return "\n".join(lines)


def main():
    ap = argparse.ArgumentParser(description=__doc__.splitlines()[0])
    ap.add_argument("--check", action="store_true", help="do not write; exit 1 if the doc disagrees with the list")
    a = ap.parse_args()
    values = read_values()
    want = block(values)
    text = DOC.read_text(encoding="utf-8")
    i, j = text.find(BEGIN), text.find(END)
    if i < 0 or j < 0:
        print("ACCEPTANCE_DOC_NO_MARKERS %s has no generated block; add the two marker lines" % DOC)
        return 1
    have = text[i:j + len(END)]
    if have.strip() == want.strip():
        print("ACCEPTANCE_DOC_OK values=%d (%s)" % (len(values), ", ".join(v for v, _, _ in values)))
        return 0
    if a.check:
        print("ACCEPTANCE_DOC_STALE %s does not match %s; run tools/gen-acceptance-doc.py" % (DOC, VALUES))
        return 1
    DOC.write_text(text[:i] + want + text[j + len(END):], encoding="utf-8")
    print("ACCEPTANCE_DOC_WRITTEN values=%d (%s)" % (len(values), ", ".join(v for v, _, _ in values)))
    return 0


if __name__ == "__main__":
    sys.exit(main())
