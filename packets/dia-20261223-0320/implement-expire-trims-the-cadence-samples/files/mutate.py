#!/usr/bin/env python3
"""Reverse one arm of the capture, so each check can be seen to refuse on its own."""
import sys

arm, src = sys.argv[1], sys.argv[2]
lines = open(src, encoding="utf-8").read().splitlines()

if arm == "arm1":          # the count stops matching the checks it carries
    lines = [l for l in lines if not l.startswith("CHECK name=the-claim-is-literal")]
elif arm == "arm2":        # one check did not pass
    lines = [l.replace("result=PASS", "result=FAIL") if "each-check-has-its-own-name" in l else l for l in lines]
elif arm == "arm3":        # two checks share a name
    lines = [l.replace("name=each-field-is-carried-once", "name=each-check-passed") for l in lines]
elif arm == "arm4":        # a field is carried twice on one line
    lines = [l + " name=again" if l.startswith("CHECK name=each-check-passed") else l for l in lines]
elif arm == "arm5":        # the claim is not literal
    lines = [l.replace("existing-api=unchanged", "existing-api=changed") if l.startswith("CLAIM") else l for l in lines]
else:
    sys.stderr.write(f"unknown arm {arm}\n")
    sys.exit(2)

sys.stdout.write("\n".join(lines) + "\n")
