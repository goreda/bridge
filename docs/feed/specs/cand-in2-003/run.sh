#!/bin/sh
# One command: build and run the acceptance test.
set -e
cd "$(dirname "$0")/files"
swift run run
