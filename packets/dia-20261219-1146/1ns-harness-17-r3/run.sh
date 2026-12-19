#!/bin/sh
# One command. Standard library only, no bytecode beside the payload.
set -e
cd "$(dirname "$0")/files/ref"
PYTHONDONTWRITEBYTECODE=1 exec python3 differential.py
