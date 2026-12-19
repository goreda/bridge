#!/usr/bin/env python3
"""Does each rejection reason in DemuxerPolicy.evaluate() name the condition that actually failed?

A table audit over the source, with no compiler and no run: the file is read, every reject site is
found, the condition that governs it is found, and the reason string is compared with the fields that
condition tests. The verdict is whatever the file gives today; nothing here says the code should behave
differently, and no acceptance is claimed.

The rules, because they decide the verdict:

  - a guard is a conditional (guard, if, else if) whose body, or whose else branch, returns
    .reject(reason: ...). Its fields are the input parameter names its condition reads;
  - a reason is classified by how it names the field its condition tests, in one of three classes:
      named_interpolated  the reason interpolates the field, directly or through a local bound to it;
      prose_named         the reason does not interpolate the field, but its own words name it: every
                          word of the field's prose name appears in the reason's literal text. The
                          interpolation expressions are not literal text, so they cannot satisfy this;
      unnamed             neither;
  - the prose name of a parameter is its camelCase words with a trailing generic word (name, count)
    dropped: sourceURL -> source + url, containerName -> container, videoStreamCount -> video + stream.
    The words looked for are printed on one line, so the mapping can be checked rather than trusted;
  - unnamed_reasons counts reject sites in the unnamed class: a reason that names none of the fields its
    own condition tests, neither in words nor by interpolation. A site that names its field only in prose
    is not unnamed: "source without a URL" names sourceURL as plainly as an interpolation would;
  - order_matches_declared compares the order of the guards with the numbered labels the file's own
    comments carry (Queue 30, Queue 31/32, ...). Labelled guards must appear in non-decreasing number
    order down the file. When the file carries no numbered labels the count is zero and the line says
    declared_order=none rather than passing silently;
  - unreachable counts reject sites that cannot fire: a guard whose condition reads no input field, or
    one that contradicts a constraint an enclosing branch already fixed on the same field;
  - verdict=PASS when unnamed_reasons=0, unreachable=0 and the labelled order holds. A reason that names
    its field in prose is not a defect and does not turn the verdict. Anything else is FAIL. The verdict
    is a reading of this file, not a statement about the product.

Standard library only: re, sys, hashlib.
"""
import hashlib
import re
import sys

PARAM_RE = re.compile(r'^\s*([A-Za-z_][A-Za-z0-9_]*)\s*:')
REJECT_RE = re.compile(r'\.reject\(reason:\s*"')
GUARD_RE = re.compile(r'^\s*(guard|if|else if)\b')
LABEL_RE = re.compile(r'Queue\s+(\d+)(?:\s*/\s*(\d+))?')


def read(path):
    with open(path, encoding='utf-8') as f:
        text = f.read()
    return text, hashlib.sha256(text.encode('utf-8')).hexdigest()


def params(lines):
    start = None
    for i, line in enumerate(lines):
        if re.search(r'func\s+evaluate\s*\(', line):
            start = i
            break
    if start is None:
        raise SystemExit("no evaluate() in this file")
    names = []
    depth = 0
    i = start
    while i < len(lines):
        line = lines[i]
        body = line[line.index('(') + 1:] if i == start else line
        depth += line.count('(') - line.count(')')
        m = PARAM_RE.match(body if i == start else line)
        if m and m.group(1) not in ('func', 'public', 'private', 'internal'):
            names.append(m.group(1))
        if depth <= 0 and i > start:
            break
        i += 1
    return names, start, i


def reject_sites(lines):
    sites = []
    for i, line in enumerate(lines):
        m = REJECT_RE.search(line)
        if not m:
            continue
        text = line
        j = i
        while text.find('"', m.end()) == -1 and j + 1 < len(lines):
            j += 1
            text += " " + lines[j]
        start = m.end()
        end = text.find('"', start)
        reason = text[start:end] if end != -1 else text[start:]
        sites.append((i, reason))
    return sites


def governing(lines, site, eval_start, eval_end):
    """The conditional whose body, or whose else branch, contains this reject site.

    Walk up from the reject site tracking brace balance: the first line that opens more braces than it
    closes is the block that contains the site. The statement head may be a few lines above that, when a
    guard's condition is wrapped, so the head is the nearest conditional line at or above the opener.
    """
    if GUARD_RE.match(lines[site]) and 'reject' in lines[site]:
        # The condition ends where the rejection begins; the reason is not part of the condition.
        return site, lines[site].split('.reject')[0]
    depth = 0
    opener = None
    for i in range(site - 1, eval_start, -1):
        depth += lines[i].count('}') - lines[i].count('{')
        if depth < 0:
            opener = i
            break
    if opener is None:
        return None, ""
    head = None
    for j in range(opener, eval_start, -1):
        if GUARD_RE.match(lines[j]):
            head = j
            break
        if '}' in lines[j]:
            break
    if head is None:
        return None, ""
    return head, " ".join(lines[head:opener + 1])


def label_for(lines, cond_line):
    for i in range(cond_line, max(-1, cond_line - 4), -1):
        m = LABEL_RE.search(lines[i])
        if m:
            return int(m.group(1))
    return None


def bindings(lines, eval_start, eval_end, names):
    """Local names bound straight to a parameter: `if let kind = sourceKind`, `guard let url = sourceURL`.

    A reason interpolates the local, not the parameter, so the local has to be resolved before a reason
    can be said to name a field.
    """
    local = {}
    for i in range(0, len(lines)):
        for m in re.finditer(r'let\s+([A-Za-z_][A-Za-z0-9_]*)\s*=\s*([A-Za-z_][A-Za-z0-9_]*)', lines[i]):
            if m.group(2) in names:
                local[m.group(1)] = m.group(2)
    return local


GENERIC_WORDS = ("name", "count")


def split_camel(name):
    return [w.lower() for w in
            re.findall(r'[A-Z]+(?=[A-Z][a-z])|[A-Z]?[a-z]+|[A-Z]+|[0-9]+', name)]


def prose_words(param):
    words = split_camel(param)
    if len(words) > 1 and words[-1] in GENERIC_WORDS:
        return words[:-1]
    return words


BS = chr(92)


def split_interpolations(reason):
    """Separate a reason into its literal text and its interpolation expressions.

    A Swift reason is written "text \(expr) text". The reader of a rejection sees the value of expr, but the
    words of the reason are the literal text only, so prose is judged on the literal text and interpolation
    on the expressions. Scanning by hand keeps the nesting of "(none)" style fallbacks intact.
    """
    literal_parts = []
    exprs = []
    i = 0
    while i < len(reason):
        if reason[i] == BS and i + 1 < len(reason) and reason[i + 1] == "(":
            depth = 0
            j = i + 1
            while j < len(reason):
                if reason[j] == "(":
                    depth += 1
                elif reason[j] == ")":
                    depth -= 1
                    if depth == 0:
                        break
                j += 1
            exprs.append(reason[i + 2:j])
            literal_parts.append(" ")
            i = j + 1
        else:
            literal_parts.append(reason[i])
            i += 1
    return "".join(literal_parts), exprs


def literal(reason):
    """The reason's own words. An interpolation is an expression, not text the reader sees."""
    return split_interpolations(reason)[0]


def interpolated_fields(reason, names, local):
    exprs = " ".join(split_interpolations(reason)[1])
    out = [n for n in names if re.search(r'\b%s\b' % re.escape(n), exprs)]
    for lname, pname in local.items():
        if re.search(r'\b%s\b' % re.escape(lname), exprs) and pname not in out:
            out.append(pname)
    return out


def prose_fields(reason, names):
    text = literal(reason).lower()
    out = []
    for n in names:
        words = prose_words(n)
        if words and all(re.search(r'\b%s\b' % re.escape(w), text) for w in words):
            out.append(n)
    return out


def constraint_of(cond):
    m = re.search(r'([A-Za-z_][A-Za-z0-9_]*)\s*==\s*(\d+)', cond)
    if m:
        return m.group(1), m.group(2)
    return None


def audit(path):
    text, sha = read(path)
    lines = text.split("\n")
    names, start, end = params(lines)
    local = bindings(lines, start, end, names)
    sites = reject_sites(lines)
    rows = []
    unnamed = 0
    interpolated_count = 0
    prose_count = 0
    prose_sites = []
    unreachable = 0
    labelled = []
    for (site, reason) in sites:
        cond_line, cond = governing(lines, site, start, end)
        tested = [n for n in names if re.search(r'\b%s\b' % re.escape(n), cond)]
        for lname, pname in local.items():
            if re.search(r'\b%s\b' % re.escape(lname), cond) and pname not in tested:
                tested.append(pname)
        named = interpolated_fields(reason, names, local)
        prose = prose_fields(reason, names)
        foreign = [n for n in named if n not in tested]
        if [n for n in tested if n in named]:
            klass = "named_interpolated"
            interpolated_count += 1
        elif [n for n in tested if n in prose]:
            klass = "prose_named"
            prose_count += 1
            prose_sites.append(site + 1)
        else:
            klass = "unnamed"
            unnamed += 1
        dead = ""
        if not tested:
            dead = "no_input_field"
        else:
            for back in range((cond_line or start), start, -1):
                if not GUARD_RE.match(lines[back]):
                    continue
                c = constraint_of(" ".join(lines[back:back + 2]))
                if c and c[0] in tested:
                    mine = re.search(r'%s\s*==\s*(\d+)' % re.escape(c[0]), cond)
                    if mine and mine.group(1) != c[1]:
                        dead = "contradicts_enclosing_branch"
                    break
        if dead:
            unreachable += 1
        label = label_for(lines, cond_line) if cond_line is not None else None
        if label is not None:
            labelled.append((site + 1, label))
        rows.append((site + 1, (cond_line + 1) if cond_line is not None else 0,
                     ",".join(tested) or "-", ",".join(named) or "-", ",".join(prose) or "-",
                     ",".join(foreign) or "-", klass, dead or "live", label if label else "-"))
    for r in rows:
        print("REJECT_SITES line=%d guard_line=%d tests=%s interpolated=%s prose=%s foreign=%s class=%s "
              "reachable=%s queue=%s" % r)
    distinct = sorted({f for r in rows for f in r[2].split(",") if f != "-"})
    print("FIELDS distinct=%d list=%s" % (len(distinct), ",".join(distinct)))
    order_ok = 1
    for a, b in zip(labelled, labelled[1:]):
        if b[1] < a[1]:
            order_ok = 0
    print("LABELS labelled_guards=%d declared_order=%s order_matches=%d"
          % (len(labelled), "none" if not labelled else ",".join(str(l[1]) for l in labelled), order_ok))
    print("CLASSES named_interpolated=%d prose_named=%d unnamed=%d"
          % (interpolated_count, prose_count, unnamed))
    print("PROSE_NAMED sites=%s" % (",".join(str(n) for n in prose_sites) or "none"))
    print("PROSE_WORDS %s" % " ".join("%s=%s" % (n, "+".join(prose_words(n))) for n in names))
    verdict = "PASS" if (unnamed == 0 and unreachable == 0 and order_ok == 1) else "FAIL"
    print("DEMUX_POLICY verdict=%s guards=%d distinct_fields=%d named_interpolated=%d prose_named=%d "
          "unnamed_reasons=%d unreachable=%d order_matches_declared=%d declared_order=%s sha256=%s"
          % (verdict, len(rows), len(distinct), interpolated_count, prose_count, unnamed, unreachable,
             order_ok, "none" if not labelled else "yes", sha))
    return 0 if verdict == "PASS" else 1


if __name__ == '__main__':
    if len(sys.argv) != 2:
        print("usage: demux_policy_audit.py <DemuxerPolicy.swift>")
        raise SystemExit(2)
    sys.exit(audit(sys.argv[1]))
