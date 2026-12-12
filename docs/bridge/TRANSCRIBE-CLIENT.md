# Transcribe client slice - apply order and supersessions

Recorded 2026-12-12 by the desk. Every line was measured; none of it is a claim about on-screen
behaviour.

## The client slice is superseded

`client-main-d21c205c.patch` (apply-order item 11, touching `20261212-admin-surfaces-r1/admin-probe.js`,
`20261212-admin-surfaces-r1/app.js` and `index.html`) targeted `20261212-admin-surfaces-r1`, whose
state was **superseded by `20261212-transcribe-client-r1`**. That cut already carries the same content:

- `admin-probe.js` 3,668 B, sha256 `56a6d63d295ac8be...` (the patched file)
- `app.js` 192,339 B, sha256 `2ad3e0a7...`, carrying all five note strings
- the root `index.html` served live, sha256 `f8b90b10...`, byte-identical to the repository's

Applying the slice would bind the repository back to the previous cut. It is marked superseded and
**not deleted**: the bytes are the record of what was cut and when.

## Still open, and not a measurement this record makes

Whether the five notes are visible on screen was not measured: that profile has no admin session, and
the probe mounts on the admin write surface. The absence of a measurement is stated, not filled.
