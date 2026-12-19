"""Answer one question about a timeline at a clock reading. Returns a value, a code, or None."""
import rules

CODES = {"TIMELINE_MISSING", "RULE_UNKNOWN", "CLOCK_NOT_A_TIME"}


def ask(rule, timeline_text, clock):
    fn = rules.RULES.get(rule)
    if fn is None:
        return ("code", "RULE_UNKNOWN")
    if timeline_text is None:
        return ("code", "TIMELINE_MISSING")
    if clock != clock or clock in (float("inf"), float("-inf")):
        return ("code", "CLOCK_NOT_A_TIME")
    return ("value", fn(timeline_text, clock))
