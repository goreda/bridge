#!/bin/sh
set -eu
cd "$(dirname "$0")"
python3 files/check_card_coordinates.py
