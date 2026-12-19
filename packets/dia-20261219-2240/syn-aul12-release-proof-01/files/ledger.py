#!/usr/bin/env python3
"""A synthetic registration ledger: a reclaim is allowed only when its proof is complete."""
import json, sys

REQUIRED = ("registrationID", "generation", "disposeStatus", "readersDrained", "producerWitnessed", "receiptGeneration")

def check(rec):
    for k in REQUIRED:
        if k not in rec:
            return "MISSING_PROOF %s" % k
    if rec["disposeStatus"] != 0:
        return "DISPOSE_FAILED %s" % rec["disposeStatus"]
    if rec["readersDrained"] != 1:
        return "READERS_NOT_DRAINED"
    if rec["producerWitnessed"] != 1:
        return "PRODUCER_NOT_WITNESSED"
    if rec["receiptGeneration"] != rec["generation"]:
        return "RECEIPT_GENERATION_MISMATCH %s!=%s" % (rec["receiptGeneration"], rec["generation"])
    return None

def main():
    led = json.load(open(sys.argv[1], encoding="utf-8"))
    fails = 0
    for rec in led["records"]:
        reason = check(rec)
        rid = rec.get("registrationID", "?")
        if reason is None:
            print("reclaim=%s verdict=RECLAIMED" % rid)
        else:
            print("reclaim=%s verdict=REFUSED %s" % (rid, reason))
            fails += 1
        if rec.get("reclaimed") and reason is not None:
            print("reclaim=%s verdict=UNSAFE_RECLAIM reason=%s" % (rid, reason))
            fails += 1
    print("records=%d refusals=%d" % (len(led["records"]), fails))
    return 1 if fails else 0

sys.exit(main())
