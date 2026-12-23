# implement-join-path-carries-its-status

The same capability failure answers two ways: `join()` at `sync.js:398` carries a `status`, `changeCode()` at
`sync.js:511` carries none. A caller of `changeCode()` cannot tell which failure it hit.

- `SPEC.md` - the claim, its lines, the base and the three acceptance clauses.
- `bash run.sh` - the desk's own measurement: shape capture green, each arm red on its own check alone.
