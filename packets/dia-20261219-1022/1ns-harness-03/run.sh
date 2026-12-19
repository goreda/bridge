#!/bin/sh
# One command: run the whole corpus. Standard library only.
set -e
cd "$(dirname "$0")/files/harness"
exec python3 run_corpus.py
