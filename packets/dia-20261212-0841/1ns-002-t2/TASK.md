card=2  base=464eea88  lines=467  sites=0  tree=72f37f48  revision=t2  status=test-only, one comment line

# Card 2 t2: the test's own header said n=14 while it printed n=16

One comment line in `LOAD-tests.swift`. No source change, and no test logic change: the assertions are exactly
t1's, the run prints exactly what it printed.

The t1 delivery updated the count at the start of the header and left `n=14` at its end, so the file claimed a
number its own run contradicts. A test whose header disagrees with its output is a signal that cannot tell two
states apart, which is the failure this night is about.

- `files/LOAD-tests.swift` sha256 `3c6b6b2b23651195b9ff9809f7525d5b68e2382d1ea032efcc51002985244ddd`
  (t1's was `54b7292f...`).
- Measured: `ALL_CHECKS_PASS n=16`, and the header now says `n=16`. The two agree by construction, and the check
  is the printed line, not the comment.
