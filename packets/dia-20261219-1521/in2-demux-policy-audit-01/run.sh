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
python3 demux_policy_audit.py DemuxerPolicy.swift | tee /tmp/audit-shipped.out || true
if ! grep -q 'sha256=a056bae2fac96d9aa08e640901629553a05c4906add9fabf5978cbf8aae8e35a$' /tmp/audit-shipped.out; then
  echo "SELFTEST_FAILED the audit did not read the pinned source: $(tail -1 /tmp/audit-shipped.out)"
  exit 1
fi
if ! grep -Eq '^DEMUX_POLICY verdict=(PASS|FAIL) guards=[0-9]+ distinct_fields=[0-9]+ unnamed_reasons=[0-9]+ unreachable=[0-9]+ order_matches_declared=[0-9]+ ' /tmp/audit-shipped.out; then
  echo "SELFTEST_FAILED the verdict line is not in the stated form: $(tail -1 /tmp/audit-shipped.out)"
  exit 1
fi
echo "VERDICT_LINE_OK the verdict is printed with the sha of the file it read"

echo "--- arm one: two guards swapped in a copy"
if python3 demux_policy_audit.py mutations/swap-queue-guards.swift > /tmp/audit-swap.out; then
  echo "SELFTEST_FAILED the swapped copy still passed"; exit 1
fi
tail -2 /tmp/audit-swap.out
if ! grep -q 'order_matches_declared=0 ' /tmp/audit-swap.out; then
  echo "SELFTEST_FAILED the swapped copy was not caught by the declared order"; exit 1
fi
echo "SWAP_ARM_OK a swapped guard order turns the verdict to FAIL"

echo "--- arm two: a field name removed from one reason"
if python3 demux_policy_audit.py mutations/drop-field-name.swift > /tmp/audit-drop.out; then
  echo "SELFTEST_FAILED the copy with a removed field name still passed"; exit 1
fi
tail -2 /tmp/audit-drop.out
if ! grep -q 'unnamed_reasons=2 ' /tmp/audit-drop.out; then
  echo "SELFTEST_FAILED the removed field name did not raise the unnamed count"; exit 1
fi
echo "DROP_ARM_OK a reason that stops naming its field turns the verdict to FAIL"
