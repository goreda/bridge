#!/bin/sh
# One command: run the harness over its own corpus.
set -e
cd "$(dirname "$0")/files/harness"
exec python3 check.py "$@"
