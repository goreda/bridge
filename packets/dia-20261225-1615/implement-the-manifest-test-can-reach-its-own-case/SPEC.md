# implement-the-manifest-test-can-reach-its-own-case

Kind: change. This card is the desk's own tree: the test it names, the sweep it drives and the fixtures it builds are all
in `goreda/bridge`.

Base: goreda/bridge fc177752 (the tree this card was cut on; the exact bytes of `tools/check-packet-manifest.py` and
`tools/test-check-packet-manifest.py` at that commit are what the witness measures against).

Integrator: the desk. Target tree: `goreda/bridge` main. A return is one patch, the acceptance run and one LEDGER row.

**What is being changed.** `tools/test-check-packet-manifest.py` is the control for the manifest sweep, and at this tree
it fails. Its fixture packets are written under `packets/cut/<name>/MANIFEST.tsv`, and the sweep counts packet
directories with the two-level glob `packets/dia-*/*` - so `--all` reads zero packets, and the three assertions that
need a packet to read can never be satisfied by any tree. The control cannot reach the case it asserts.

Measured 2026-12-25 on `fc177752`, unmodified tree:

```
$ python3 tools/test-check-packet-manifest.py
FAIL the sweep did not count two packets and one bad: 'PACKET_MANIFEST_STATES scope=tree present=0 ...
PACKET_MANIFEST_NOT_A_PACKET 2 manifest(s) sit inside a packet rather than at a packet path and are not counted as
packets: packets/cut/bad/MANIFEST.tsv, packets/cut/good/MANIFEST.tsv
PACKET_MANIFEST_OK scope=tree packets=0 rows=0 ... rev=none'
```

The gate is right and the test is wrong: a fixture that is not where the sweep looks proves nothing about the sweep. It
is the same shape as the day's other failures - a check whose scope and whose subject are not the same set - and it is
why the sweep now prints `packets=0` with its scope instead of a bare OK.

**Acceptance.** The test's fixtures sit where the sweep counts them, so that:

1. a tree holding a stale packet makes `--all` fail and names that packet with its scope;
2. a clean tree prints `scope=tree packets=1 rows=1`;
3. an unknown flag still exits 2 with `BAD_ARG`.

and the test is red before the change and green after it, on the same command the prepush path would run.
