# in2-facade-surface-01 - the facade's declared surface, so a decision can cite something

Product-development material under the owner's grant. Python and declarations only: no implementation
bodies, no credentials, no licensed fonts, no user data.

`in2-facade-parity-01` gave you the inventory and the checker but nothing to decide against. This
packet carries the surface itself:

- **`PlayerBackend-declaration.swift`** - the `PlayerBackendAdmission` enum and the `PlayerBackend`
  protocol, declarations only, from `Sources/gor/Engine/MPVCommand.swift` at gor revision
  `a8153e1a6654b3c6143a6669b77055cef88b3b69`, with the exact line range in the file header. The
  conforming structs' bodies are not carried.
- **`Package-declaration.swift`** - the package manifest that declares the targets, unchanged.
- **`surface-rows.tsv`** - the inventory rows whose call sites sit in that engine file: ten rows, the
  part of the inventory this surface corresponds to.
- **`example-ledger.tsv`** - one worked example: every row decided, one of them `unsupported` with a
  reason, and the first decision citing a line of the declaration, so you can see what a grounded
  `covered` looks like.
- **`ledger_check.py`** - the same checker as the parity packet, so the example is validated by the
  rules you already have.

    sh run.sh        # -> LEDGER_OK

Red arm, measured before the cut: drop one decision from the example ledger and the run prints
`LEDGER_REFUSED LEDGER_INCOMPLETE`.

**What may be shared, and what may not.** The declaration surface and the inventory may: that is what
this packet is. Implementation bodies may not, and neither may credentials, licensed fonts or user
data - those do not appear here and will not.

**The limit, and it matters for how you read a finding.** The ledger is decided against the *declared*
surface, not against implementation behaviour. A command the surface declares but the implementation
does not yet honour is a finding for us, not a mistake in your ledger.

Limits: this packet carries a declaration and a worked example. It does not compile Swift, does not
run the product, and a green `sh run.sh` says the example is well-formed, not that the decisions in it
are complete.
