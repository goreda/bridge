#!/usr/bin/env python3
"""Reverse one arm of the capture so each check is seen to refuse on its own."""
import sys

arm, src = sys.argv[1], sys.argv[2]
lines = open(src, encoding="utf-8").read().splitlines()
if arm == "arm1":
    lines = [l.replace("outage-error=authority-unavailable", "outage-error=email-flow-unavailable") for l in lines]
elif arm == "arm2":
    lines = [l.replace("outage-cause=authority", "outage-cause=flow") for l in lines]
elif arm == "arm3":
    lines = [l.replace("config-retry=absent", "config-retry=true") for l in lines]
elif arm == "arm4":
    lines = [l.replace("outage-retry=true", "outage-retry=absent") for l in lines]
elif arm == "arm5":
    lines = [l.replace("fault-error=route-fault", "fault-error=email-flow-unavailable") for l in lines]
elif arm == "arm6":
    lines = [l.replace("ROUTE name=consume answer=authority-unavailable", "ROUTE name=consume answer=email-flow-unavailable") for l in lines]
else:
    sys.stderr.write(f"unknown arm {arm}\n")
    sys.exit(2)
sys.stdout.write("\n".join(lines) + "\n")
