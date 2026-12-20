#!/usr/bin/env python3
"""Rename-tolerant gate rule: a moved file's old finding is not new; a genuinely new finding still fails."""
import importlib.util, pathlib
R = pathlib.Path(__file__).resolve().parents[2]
sp = importlib.util.spec_from_file_location('pg', R / 'tools/push_gate.py'); pg = importlib.util.module_from_spec(sp); sp.loader.exec_module(pg)
K = 'B1 member not declared on type'
base = {(K, 'Sources/gor/Player/Old.swift', 'T.a')}
cur = {(K, 'Sources/gor/Export/Merged.swift', 'T.a'), (K, 'Sources/gor/Export/Merged.swift', 'T.new')}
assert pg.new_findings(cur, base) == {(K, 'Sources/gor/Export/Merged.swift', 'T.new')}, 'moved finding must pass, new finding must fail'
assert pg.new_findings({(K, 'x.swift', 'T.a')}, set()) == {(K, 'x.swift', 'T.a')}, 'no base: everything is new'
assert pg.new_findings({('B2 undefined project symbol', 'x.swift', 'T.a')}, base) == {('B2 undefined project symbol', 'x.swift', 'T.a')}, 'same detail, other kind is new'
print('PASS push gate rename tolerance: moved finding passes, new finding and new kind still fail')

# The length rule for a new station file: the 4000 ceiling still fires, the retired 150 floor does not.
# Owner decision 2026-12-11; the floor fired only on legitimate single-purpose types (PdfPages 68, PollDiff 63).
assert pg.station_size_findings('Sources/gor/Media/PdfPages.swift', 68) == [], 'the retired floor must not fire'
assert pg.station_size_findings('Sources/gor/Controller/New.swift', 149) == [], 'there is no minimum length'
assert pg.station_size_findings('Sources/gor/Controller/AtCap.swift', 4000) == [], 'the ceiling is exclusive'
over = pg.station_size_findings('Sources/gor/Controller/Over.swift', 4001)
assert len(over) == 1 and 'over 4000 lines' in over[0], over
print('PASS push gate station size: the 4000 ceiling still fires; the retired 150 floor does not')
