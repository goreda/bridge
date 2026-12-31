#!/usr/bin/env python3
"""The zero-scope counter's own proof: it reads the SHIPPED pattern out of tools/bridge-prepush.sh and measures it.

main, 2026-12-31 10:14: "NOTHING_TO_MEASURE ile 'olctum ve temiz' prepush ciktisinda ayni gorunmesin. Sifir kapsam
gececekse bile prepush satiri kac kapinin sifir kapsamla gectigini tek satirda soylesin."

A test that re-typed the pattern would prove nothing about the script, so the pattern is extracted from the script and
the arms run against it. The fixtures are the real last lines measured on goreda/bridge on 2026-12-31:
  MATCH   `verdict=OK queue_admission packets=0 judged=0 ok=0 red=0 legacy=0 base=...`   (queue-admission, zero scope)
  MATCH   `QUEUE_AGREES_OK failed=0 scope=changed mode=refusing judged=0`               (queue-row-agrees, zero scope)
  MATCH   `PUBLIC_LANGUAGE_NOTHING... packets=1 files_read=0`                            (population seen, none read)
  MATCH   `X_OK rows=0`                                                                  (the plainest case)
  NO MATCH `ACCEPTANCE_OK unrecognised=0 rows=1091`                                      (a real population)
  NO MATCH `PACKET_BASE_OK files=24 packets=1 no_payload=0 violations=0`                 (a real population, zero findings)
  NO MATCH `CARD_ACCEPTANCE_OK checked=1 ok=1 baselined=0 missing=0`                     (zero FINDINGS, one checked)
The last three are the ones that matter: a counter that fired on findings=0 would name every healthy gate.
"""
import os
import re
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
PREPUSH = os.path.join(HERE, 'bridge-prepush.sh')
fails = 0

src = open(PREPUSH, encoding='utf-8').read()

# The pattern the script actually greps with, not a copy of it.
m = re.search(r"grep -qE '\(\^\|\[\^a-z_\]\)\(judged[^']*'", src)
if not m:
    print('FAIL the zero-scope pattern is not in tools/bridge-prepush.sh any more')
    sys.exit(1)
pattern = m.group(0)[len("grep -qE '"):-1]

MATCH = [
    'verdict=OK queue_admission packets=0 judged=0 ok=0 red=0 legacy=0 base=12b496257071 exit=0',
    'QUEUE_AGREES_OK failed=0 scope=changed mode=refusing judged=0',
    'PUBLIC_LANGUAGE_NOTHING_TO_MEASURE scope=changed packets=1 files_read=0 - a gate that measured nothing',
    'X_OK rows=0',
    'CUT_PACKET_RUNNABLE_OK measured=0 packets',
]
NO_MATCH = [
    'ACCEPTANCE_OK unrecognised=0 rows=1091',
    'PACKET_BASE_OK files=24 packets=1 no_payload=0 violations=0',
    'CARD_ACCEPTANCE_OK checked=1 ok=1 baselined=0 missing=0',
    'ACCEPTED_WRITER_RED findings=2 judged=9 (each finding names the row and the cell it wants)',
    'DEBT absent=4 unrefed=244 reachable=345',
]
for line in MATCH:
    ok = re.search(pattern, line) is not None
    print(('OK ' if ok else 'FAIL ') + 'a zero population is counted: %r' % line[:80])
    if not ok:
        fails += 1
for line in NO_MATCH:
    ok = re.search(pattern, line) is None
    print(('OK ' if ok else 'FAIL ') + 'a real population or a zero FINDING is not counted: %r' % line[:80])
    if not ok:
        fails += 1

# The counters have to reach the line a reader sees, or the count is a number nobody prints.
for needle, why in [
    ('gates_zero_scope=$zero_scope', 'the count is on the pass line'),
    ('gates_zero_scope_names=${zeroscope_names:-none}', 'the names are on the pass line'),
    ('gates_zero_scope_fields=${zeroscope_fields:-none}', 'the field each was read from is on the pass line'),
    ("zero_scope=$((zero_scope + 1))", 'the counter is incremented'),
    ("grep -qE '_(NOTHING|NO_CUT|NO_CUT_PENDING|NO_SPEC)", 'a NOTHING run is left to not_measured, not counted twice'),
]:
    ok = needle in src
    print(('OK ' if ok else 'FAIL ') + why)
    if not ok:
        fails += 1

print('checks=%d fails=%d' % (len(MATCH) + len(NO_MATCH) + 5, fails))
if fails:
    print('SELFTEST_FAIL')
    sys.exit(1)
print('SELFTEST_OK')
