#!/bin/sh
# One command: run the whole corpus. Standard library only.
# No bytecode: a .pyc written beside the packet is not a payload, and a manifest that
# listed one is exactly the defect this packet had to be re-cut for.
set -e
cd "$(dirname "$0")/files/harness"
PYTHONDONTWRITEBYTECODE=1 exec python3 run_corpus.py
