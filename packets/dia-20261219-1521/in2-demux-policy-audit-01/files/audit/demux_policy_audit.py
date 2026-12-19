#!/usr/bin/env python3
"""Does each rejection reason in DemuxerPolicy.evaluate() name the condition that actually failed?

A table audit over the source, with no compiler and no run: the file is read, every reject site is
found, the condition that governs it is found, and the reason string is compared with the fields that
condition tests. The verdict is whatever the file gives today; nothing here says the code should behave
differently, and no acceptance is claimed.

The rules, because they decide the verdict:

  - a guard is a conditional (guard, if, else if) whose body, or whose else branch, returns
    .reject(reason: ...). Its fields are the input parameter names its condition reads;
  - a reason names a field when the reason string interpolates or spells that parameter name;
  - unnamed_reasons counts reject sites whose reason names none of the fields their own condition tests;
  - order_matches_declared compares the order of the guards with the numbered labels the file's own
    comments carry (Queue 30, Queue 31/32, ...). Labelled guards must appear in non-decreasing number
    order down the file. When the file carries no numbered labels the count is zero and the line says
    declared_order=none rather than passing silently;
  - unreachable counts reject sites that cannot fire: a guard whose condition reads no input field, or
    one that contradicts a constraint an enclosing branch already fixed on the same field;
  - verdict=PASS when unnamed_reasons=0, unreachable=0 and the labelled order holds. Anything else is
    FAIL. The verdict is a reading of this file, not a statement about the product.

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
    unreachable = 0
    labelled = []
    for (site, reason) in sites:
        cond_line, cond = governing(lines, site, start, end)
        tested = [n for n in names if re.search(r'\b%s\b' % re.escape(n), cond)]
        for lname, pname in local.items():
            if re.search(r'\b%s\b' % re.escape(lname), cond) and pname not in tested:
                tested.append(pname)
        named = [n for n in names if n in reason]
        for lname, pname in local.items():
            if re.search(r'\b%s\b' % re.escape(lname), reason) and pname not in named:
                named.append(pname)
        foreign = [n for n in named if n not in tested]
        unnamed_here = len(tested) > 0 and not (set(named) & set(tested))
        if unnamed_here:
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
                     ",".join(tested) or "-", ",".join(named) or "-", ",".join(foreign) or "-",
                     "unnamed" if unnamed_here else "ok", dead or "live", label if label else "-"))
    for r in rows:
        print("REJECT_SITES line=%d guard_line=%d tests=%s names=%s foreign=%s reason=%s reachable=%s queue=%s" % r)
    distinct = sorted({f for r in rows for f in r[2].split(",") if f != "-"})
    print("FIELDS distinct=%d list=%s" % (len(distinct), ",".join(distinct)))
    order_ok = 1
    for a, b in zip(labelled, labelled[1:]):
        if b[1] < a[1]:
            order_ok = 0
    print("LABELS labelled_guards=%d declared_order=%s order_matches=%d"
          % (len(labelled), "none" if not labelled else ",".join(str(l[1]) for l in labelled), order_ok))
    verdict = "PASS" if (unnamed == 0 and unreachable == 0 and order_ok == 1) else "FAIL"
    print("DEMUX_POLICY verdict=%s guards=%d distinct_fields=%d unnamed_reasons=%d unreachable=%d "
          "order_matches_declared=%d declared_order=%s sha256=%s"
          % (verdict, len(rows), len(distinct), unnamed, unreachable, order_ok,
             "none" if not labelled else "yes", sha))
    return 0 if verdict == "PASS" else 1


if __name__ == '__main__':
    if len(sys.argv) != 2:
        print("usage: demux_policy_audit.py <DemuxerPolicy.swift>")
        raise SystemExit(2)
    sys.exit(audit(sys.argv[1]))
