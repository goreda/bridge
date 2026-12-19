#!/bin/sh
# One command. The audit needs the pinned tree:  sh run.sh <dir containing archive/>
set -e
cd "$(dirname "$0")/files/audit"
export PYTHONDONTWRITEBYTECODE=1
TREE="${1:-}"
if [ -z "$TREE" ]; then
  echo "usage: sh run.sh <dir containing archive/>"
  exit 2
fi
if [ ! -d "$TREE/archive/gor/Sources/gor" ]; then
  echo "SELFTEST_FAILED no archive/gor/Sources/gor under $TREE"
  exit 2
fi
if find . -name '*.pyc' -o -name '__pycache__' -o -name '*.pyo' | grep -q .; then
  echo "SELFTEST_FAILED bytecode or cache file beside the payload"
  exit 1
fi
if grep -Eq 'import subprocess|swiftc|xcrun' table_audit.py; then
  echo "SELFTEST_FAILED the audit is not a source reading any more"
  exit 1
fi

echo "--- the tree behind the symbols, checked against the pin's own manifest"
python3 table_audit.py --tree "$TREE" --check-tree | tee /tmp/exit-tree.out
if ! grep -q '^TREE files=7 held=1 mismatched=0 none$' /tmp/exit-tree.out; then
  echo "SELFTEST_FAILED the tree does not carry the pinned bytes: $(tail -1 /tmp/exit-tree.out)"
  exit 1
fi
echo "TREE_OK the seven disclosed site files carry the pin's bytes, and one is held"

echo "--- the table against the sites"
python3 table_audit.py --tree "$TREE" > /tmp/exit-audit.out || true
cat /tmp/exit-audit.out
if ! grep -q '^EXIT_TABLE verdict=PASS rows=21 sites=22 claimed=22 unclaimed=0 extra=0 variable_sites=6 enumerated=2 unmeasured=4 code_mismatches=0 sha256=70f4d5881d0890cd1dcec418b237baf462db058c934a93e67cfe8201c62cd952$' /tmp/exit-audit.out; then
  echo "SELFTEST_FAILED the verdict line is not the recorded one: $(grep '^EXIT_TABLE' /tmp/exit-audit.out)"
  exit 1
fi
if ! grep -q '^CODES mismatched=0 none$' /tmp/exit-audit.out; then
  echo "SELFTEST_FAILED the code sets do not match their rows: $(grep '^CODES' /tmp/exit-audit.out)"
  exit 1
fi
echo "AUDIT_OK every one of the 22 sites is claimed, no row stands for nothing, and no row lists the wrong codes"

echo "--- arm one: one row removed, so its site has no row"
if python3 table_audit.py --tree "$TREE" --table mutations/drop-row.md > /tmp/exit-drop.out 2>&1; then
  echo "SELFTEST_FAILED the table with a row removed still passed"; exit 1
fi
grep -E '^MISSING|^EXIT_TABLE' /tmp/exit-drop.out
if ! grep -q '^MISSING Playback/Gates.swift:run$' /tmp/exit-drop.out; then
  echo "SELFTEST_FAILED the removed row did not surface as a missing site: $(grep '^MISSING' /tmp/exit-drop.out)"
  exit 1
fi
echo "DROP_ARM_OK a row removed from the table names its own site as missing, with the symbol and not a line"

echo "--- arm two: a row added for a symbol that has no call site"
if python3 table_audit.py --tree "$TREE" --table mutations/extra-row.md > /tmp/exit-extra.out 2>&1; then
  echo "SELFTEST_FAILED the table with an invented row still passed"; exit 1
fi
grep -E '^EXTRA|^EXIT_TABLE' /tmp/exit-extra.out
if ! grep -q '^EXTRA UI/PanelFramesDump.swift noSuchSymbol$' /tmp/exit-extra.out; then
  echo "SELFTEST_FAILED the invented row was not reported as extra: $(grep '^EXTRA' /tmp/exit-extra.out)"
  exit 1
fi
echo "EXTRA_ARM_OK a row that stands for no site is reported, so a table cannot grow by invention"

echo "--- arm three: one row lists two of the three codes its site can yield"
if python3 table_audit.py --tree "$TREE" --table mutations/one-code.md > /tmp/exit-code.out 2>&1; then
  echo "SELFTEST_FAILED the table with a short code list still passed"; exit 1
fi
grep -E '^CODES|^EXIT_TABLE' /tmp/exit-code.out
if ! grep -q '^CODES mismatched=1 Playback/Gates.swift:238 table=\[0, 1\] site=\[0, 1, 3\]$' /tmp/exit-code.out; then
  echo "SELFTEST_FAILED the short code list was not caught: $(grep '^CODES' /tmp/exit-code.out)"
  exit 1
fi
echo "CODE_ARM_OK a row that lists part of a ternary's codes is caught, which is the defect that started this table"
