"""One vocabulary for the `landing_verified` cell, shared by the gates that read it (main, 2026-12-31).

The column spoke two languages. `check-dispatch-pins` treated only `witnessed` as verified and called `yes` and
`recorded` missing; `check-landed-claims` accepted all three. Both readings were defensible for their own purpose and
neither was a vocabulary, so a fourth word could be invented tomorrow and one gate would read it as verified while
the other read it as absent - and neither would say which word it did not know.

The set is closed here. Three words mean verified, two mean not verified, an empty cell means no record was written,
and anything else is `unknown`: a red that names the word, never a silent "not verified".
"""

VERIFIED = ('witnessed', 'recorded', 'yes')
NOT_VERIFIED = ('unmeasured', 'no')
VALUES = VERIFIED + NOT_VERIFIED


def classify(value):
    """`verified` | `not-verified` | `empty` | `unknown` for one cell value."""
    v = (value or '').strip()
    if not v:
        return 'empty'
    if v in VERIFIED:
        return 'verified'
    if v in NOT_VERIFIED:
        return 'not-verified'
    return 'unknown'
