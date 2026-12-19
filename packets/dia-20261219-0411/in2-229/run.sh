#!/bin/sh
# One command: build the packet and run its acceptance test.
set -e
cd "$(dirname "$0")/files"
exec swift run run
