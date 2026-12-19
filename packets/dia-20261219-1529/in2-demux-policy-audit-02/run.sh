#!/bin/sh
# One command. Standard library only, no compiler, no bytecode beside the payload.
set -e
cd "$(dirname "$0")/files/audit"
export PYTHONDONTWRITEBYTECODE=1
if find . -name '*.pyc' -o -name '__pycache__' -o -name '*.pyo' | grep -q .; then
  echo "SELFTEST_FAILED bytecode or cache file beside the payload"
  exit 1
fi
# The audit reads the source as text. If it ever grew a compiler or a process call, that would be a
# different card, so the absence is checked rather than assumed.
if grep -Eq 'import subprocess|swiftc|xcrun' demux_policy_audit.py; then
  echo "SELFTEST_FAILED the audit is not a source reading any more"
  exit 1
fi

echo "--- the shipped source, as it is today"
if ! python3 demux_policy_audit.py DemuxerPolicy.swift > /tmp/audit2-shipped.out 2>&1; then
  echo "SELFTEST_FAILED the shipped source does not audit clean: $(tail -1 /tmp/audit2-shipped.out)"
  exit 1
fi
cat /tmp/audit2-shipped.out
if ! grep -q '^DEMUX_POLICY verdict=PASS guards=9 distinct_fields=7 named_interpolated=8 prose_named=1 unnamed_reasons=0 unreachable=0 order_matches_declared=1 declared_order=yes sha256=a056bae2fac96d9aa08e640901629553a05c4906add9fabf5978cbf8aae8e35a$' /tmp/audit2-shipped.out; then
  echo "SELFTEST_FAILED the verdict line is not the recorded one: $(tail -1 /tmp/audit2-shipped.out)"
  exit 1
fi
if ! grep -q '^CLASSES named_interpolated=8 prose_named=1 unnamed=0$' /tmp/audit2-shipped.out; then
  echo "SELFTEST_FAILED the class counts are not 8/1/0: $(grep '^CLASSES' /tmp/audit2-shipped.out)"
  exit 1
fi
if ! grep -q '^PROSE_NAMED sites=43$' /tmp/audit2-shipped.out; then
  echo "SELFTEST_FAILED the prose-named site is not line 43: $(grep '^PROSE_NAMED' /tmp/audit2-shipped.out)"
  exit 1
fi
echo "VERDICT_LINE_OK the verdict, the class counts and the prose-named site are the recorded ones"

echo "--- arm one: two guards swapped in a copy"
if python3 demux_policy_audit.py mutations/swap-queue-guards.swift > /tmp/audit2-swap.out 2>&1; then
  echo "SELFTEST_FAILED the swapped copy still passed"; exit 1
fi
grep -E '^LABELS|^CLASSES|^DEMUX_POLICY' /tmp/audit2-swap.out
if ! grep -q 'order_matches_declared=0 ' /tmp/audit2-swap.out; then
  echo "SELFTEST_FAILED the swapped copy was not caught by the declared order"; exit 1
fi
if ! grep -q 'unnamed_reasons=0 unreachable=0 order_matches_declared=0 ' /tmp/audit2-swap.out; then
  echo "SELFTEST_FAILED the swapped copy failed for a reason other than the order: $(tail -1 /tmp/audit2-swap.out)"
  exit 1
fi
echo "SWAP_ARM_OK a swapped guard order turns the verdict to FAIL, and nothing else about it is wrong"

echo "--- arm two: one reason loses its interpolation and keeps its words"
if ! python3 demux_policy_audit.py mutations/drop-interpolation.swift > /tmp/audit2-di.out 2>&1; then
  echo "SELFTEST_FAILED a reason that names its field in prose was failed: $(tail -1 /tmp/audit2-di.out)"
  exit 1
fi
grep -E '^REJECT_SITES line=49 |^CLASSES|^PROSE_NAMED|^DEMUX_POLICY' /tmp/audit2-di.out
if ! grep -q '^CLASSES named_interpolated=7 prose_named=2 unnamed=0$' /tmp/audit2-di.out; then
  echo "SELFTEST_FAILED dropping the interpolation did not move line 49 to prose_named: $(grep '^CLASSES' /tmp/audit2-di.out)"
  exit 1
fi
if ! grep -q '^PROSE_NAMED sites=43,49$' /tmp/audit2-di.out; then
  echo "SELFTEST_FAILED the prose-named sites are not 43,49: $(grep '^PROSE_NAMED' /tmp/audit2-di.out)"
  exit 1
fi
echo "PROSE_ARM_OK interpolation gone, words kept: prose_named, and the verdict stays PASS"

echo "--- arm three: one reason loses both the interpolation and the words"
if python3 demux_policy_audit.py mutations/drop-both.swift > /tmp/audit2-db.out 2>&1; then
  echo "SELFTEST_FAILED a reason that names nothing still passed"; exit 1
fi
grep -E '^REJECT_SITES line=49 |^CLASSES|^DEMUX_POLICY' /tmp/audit2-db.out
if ! grep -q '^CLASSES named_interpolated=7 prose_named=1 unnamed=1$' /tmp/audit2-db.out; then
  echo "SELFTEST_FAILED dropping both did not make line 49 unnamed: $(grep '^CLASSES' /tmp/audit2-db.out)"
  exit 1
fi
echo "DROP_ARM_OK a reason that names neither its field nor its words is unnamed, and the verdict is FAIL"
