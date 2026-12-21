#!/usr/bin/env python3
"""implement-present-record-refusal-names-its-reason: the query names its refusal; the boolean answer and the
bytes outside the query region are unchanged."""
import pathlib
import sys

root = pathlib.Path(sys.argv[1])
packet = pathlib.Path(__file__).resolve().parent.parent
text = (root / 'PhotonExportReadbackCore.swift').read_text(encoding='utf-8')
base = (packet / 'files' / 'slices' / 'PhotonExportReadbackCore.swift').read_text(encoding='utf-8')
fails = 0


def check(name, ok, detail=''):
    global fails
    if not ok:
        fails += 1
    print('CHECK %s %s %s' % (name, 'PASS' if ok else 'FAIL', detail))


reasons = ['noRecord', 'ptsUnrecorded', 'conflictingPts', 'noCompletedRecord', 'ptsOverflow', 'ptsMismatch']
declared = 'enum PhotonPresentedRecordRefusal' in text and 'func verdict(' in text
missing = [r for r in reasons if ('case %s' % r) not in text]
check('adds-refusal-reason-type',
      declared and not missing,
      'PhotonPresentedRecordRefusal declares the six reasons and verdict() returns one'
      if declared and not missing else 'declared=%s missing=%s' % (declared, missing))

head_text = text.split('\n')[:436]
head_base = base.split('\n')[:436]
first = next((i for i, (a, b) in enumerate(zip(head_text, head_base)) if a != b), None)
check('keeps-bytes-outside-the-query-region-unchanged',
      head_text == head_base,
      'lines 1-436 are byte-identical to the carried file'
      if head_text == head_base else 'first difference at line %s' % (first + 1 if first is not None else 'length'))

sig = 'public static func confirm(records: [PhotonPresentedFrameRecord], identity: PhotonExportFrameIdentity, ptsUs: Int64) -> Bool {'
check('keeps-confirm-signature-unchanged',
      sig in text,
      'confirm keeps its shipped signature' if sig in text else 'the shipped confirm signature is gone')
sys.exit(1 if fails else 0)
