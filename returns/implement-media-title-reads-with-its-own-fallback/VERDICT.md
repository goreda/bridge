# implement-media-title-reads-with-its-own-fallback - the desk's verdict

**Label: (d) nobody owns it, and the change is not in the tree.** Written 2027-01-02 from the desk's own measurement.

**What the return claims.** One existing display consumer should get an opt-in read of `mediaTitle`, keeping its
current title as the fallback when the value is absent, unavailable or blank.

**What the desk measured.** In the gorav tree copy it holds, `.mediaTitle` is published at
`GorAVEmbeddedSession.swift:2869` (`observations.publish(.mediaTitle, .string(md["title"] ?? titleFallback))`), and the
only reader of it is a test, `observation-tests/main.swift:41`. No display consumer reads it, so the consumer read the
card asks for is not in the tree.

**Why (d).** Not present in the tree, no landing blocked on a named thing, and no seat has taken it.

**What is not claimed.** No product build or runtime. The card's own acceptance section is marked NOT_RUN and this
document does not upgrade it: the desk measured the tree, not the product.
