# implement-a-privacy-certificate-issued-at-intake

delivers: patch from the lab - one patch to the bridge's own tools and the certificate file, plus the proof file
that runs the three clauses. This packet is cut before the work, so it carries the name of what will come, not a
patch; until that patch arrives the card sits in the queue as `awaiting-delivery`.

Read `SPEC.md` first. The design this implements is `docs/bridge/PRIVACY-CERTIFICATE-DESIGN.md` at the base; it is
accepted and unbuilt, and it is the shape to follow rather than to reinvent.

Order, because each step needs the one before it:

1. **The manifest and the certificate file.** `docs/bridge/PRIVACY-CERTIFICATES.tsv`, append-only, one header row, the
   eight columns `SPEC.md` lists. A helper that turns a payload directory into the sorted `path<TAB>sha256` manifest and
   its `manifest_sha256`.
2. **The check at intake.** `tools/check-bridge-privacy.py` gains a mode that reads the private list, judges the
   payload, and writes a certificate row. It must not print a value; it prints counts and the class it matched.
3. **The ask in `tools/mirror-return.sh`.** Intake calls that mode, and refuses when it refuses. `--incoming` stays:
   structure is still worth judging, and this card does not remove a check, it adds the one that reads values.
4. **The proof.** `tools/test-check-bridge-privacy-certificate.py`, running the three clauses in `SPEC.md` by name:
   `red-first`, `mutant`, `intake-actually-asks`. Each clause gets its own fixture and its own line.

Files this card may touch: the four above, and `tools/bridge-prepush.sh` only if the certificate replaces a read of
the private list there - and if it does, the push path must still refuse a payload whose certificate does not match.

Do not put a value, a hash of the list, or a path to the private record in any file under this repository. The
certificate carries `list_version`, never the list.

Done is `SELFTEST_OK` from the proof file with all three clauses green, and a push whose certificate is present and
matching passing the gate it used to fail.
