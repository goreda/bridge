// Loopback live-HTTP witness for CAP-source-http (gorav product lane).
// Measures the landed product remote-open path against scripted loopback
// servers (kits/loopback-server) serving a REAL admitted audio object:
// H1 range-honored live open decodes PCM identical to a local decode of the
// same bytes; H2 redirect-chain (3 hops, relative Locations) open decodes the
// same PCM; H3 unknown path -> typed open failure (404); H4 redirect loop ->
// typed open failure. Loopback only, no external endpoint, no credentials, no
// certificate-validation or Darwin claim.
