#!/bin/sh
# verdict-class.sh - which verdict class one line of gate output belongs to.
#
# 2026-12-31 (main): a gate's run has to leave ONE verdict line, and the pre-push step refuses a run that leaves none.
# The class is computed here rather than in the refusal so the threshold is one place, and so the threshold itself can
# be measured (tools/test-verdict-class.py).
#
# Classes, and what each one means:
#   ok            the run passed                       (_OK, verdict=OK)
#   red           the run refused                      (_RED, verdict=RED)
#   not-measured  the run had nothing to judge, or could not judge: NOTHING_TO_MEASURE, NOTHING, NOT_APPLICABLE,
#                 NOT_MEASURABLE, NOT_RUN. This is NOT a pass. NOT_RUN was added on 2026-12-31 (main): a gate that
#                 says it could not run was being refused as "no verdict token", which misnames the cause and, once
#                 prepush lets such a gate continue, would have let the same line through unnamed. A count of these is reported apart from the passes, because a
#                 night of counting showed that a thing nobody measured was being read as a thing that passed.
#   none          not a verdict at all - the last line carries counters, prose or nothing. A run that leaves this has
#                 not been shown to have measured anything, and prepush refuses it.
#
# Usage: tools/verdict-class.sh "<the gate's last non-empty line>"
# Prints one word: ok | red | not-measured | none. Never exits non-zero: this measures a string, it does not judge a run.
tok=$(printf '%s\n' "${1:-}" | awk '{print $1}')
case "$tok" in
    verdict=OK)   echo ok ;;
    verdict=RED)  echo red ;;
    *_OK)         echo ok ;;
    *_RED)        echo red ;;
    *_NOTHING|*_NOTHING_TO_MEASURE|*_NOT_APPLICABLE|*_NOT_MEASURABLE|*_NOT_RUN) echo not-measured ;;
    *)            echo none ;;
esac
