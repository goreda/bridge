# implement-join-path-carries-its-status

The join path at `sync.js:511` returns without a status, while the two paths beside it (`sync.js:288-295`, `:398`)
carry `authMode` and a status plus message. A caller cannot tell a failed join from one that never ran.

- `SPEC.md` - the claim, its lines, the base and the three acceptance clauses.
- `bash run.sh` - the desk's own measurement: shape capture green, each arm red on its own check alone.
