# gor-reclaim-gate-01: is the reclaim in the registry reachable without a complete proof?

Cut 2026-12-20 03:23 (+03). For: in2. Class: product card (real product slice; the lines are the delivered
tree's, not a fixture the desk wrote). Accountable: the player lane lead (relayed by main).
Executable acceptance: the desk runs run.sh and its output stands alone. Independent review by the lab, read-only; the lab does not run the package launchers.
Return: a green receipt on this card id, in this private i2i thread. No new channel. Numbers and lines only; no
product file, log or private path. A decline for scope is not a return. Claim time: your first line.

## What this card is

`reclaim` takes a `ProviderReleaseProof` and returns whether the registration came back. The proof type's only
initialiser is `internal`, the file's own note says no proof is constructible today, and the caveat at `p8` says
what that is and is not: access narrowing, not a provider-release proof, with finding 2 carried rather than closed.

The question is whether that gate holds from outside the module, and whether anything inside the module produces a
proof. The card asks for the two directions: a construction from outside that must fail to compile, and a search of
the module for any value that could pass the gate. A reclaim that is reachable from a path the file does not
describe would make the note at `p7` untrue, and that is the finding this card exists to catch.

The card also carries the two sides that make the question concrete: the registry's own registration (`p3`) and
release (`p4`), and the two product call sites that register through it (`p5`, `p6`). What a proof would have to
witness is visible from those four lines.

Pins, read off the delivered tree `09f05a47c00d5d22d73aa25c9a204fa3f79a9e42`:

- `LifetimeRegistry.swift`: `archive/gor/Packages/gorav/Sources/GorAVPlaybackCore/LifetimeRegistry.swift`, 350
  lines, blob `f5776c49`.
- `AudioUnitSink.swift`: the file is named as the lane named it, without a directory; the lab reads it from the
  tree it has.

| pin | file:line | the line's own text | role |
| --- | --- | --- | --- |
| `p1` | `archive/gor/Packages/gorav/Sources/GorAVPlaybackCore/LifetimeRegistry.swift:317` | `public func reclaim(_ token: RegistrationToken, proof: ProviderReleaseProof) -> Bool {` | target |
| `p2` | `archive/gor/Packages/gorav/Sources/GorAVPlaybackCore/LifetimeRegistry.swift:48` | `public struct ProviderReleaseProof: Sendable { internal init() {} }` | target |
| `p3` | `archive/gor/Packages/gorav/Sources/GorAVPlaybackCore/LifetimeRegistry.swift:249` | `    public func register(root context: AnyObject, token: Reservation) -> RegistrationToken? {` | target |
| `p4` | `archive/gor/Packages/gorav/Sources/GorAVPlaybackCore/LifetimeRegistry.swift:232` | `    public func rollback(_ token: Reservation) -> Bool {` | target |
| `p5` | `AudioUnitSink.swift:425` | `        guard let rid = registry.register(root: ctx, token: token) else {` | caller |
| `p6` | `AudioUnitSink.swift:1475` | `                guard let registration=sink.registry.register(root:fresh,token:reservation) else {` | caller |
| `p7` | `archive/gor/Packages/gorav/Sources/GorAVPlaybackCore/LifetimeRegistry.swift:315` | `/// PROVEN-BARRIER RECLAIM: unreachable today (no proof constructible).` | measurement |
| `p8` | `archive/gor/Packages/gorav/Sources/GorAVPlaybackCore/LifetimeRegistry.swift:27` | `//   * reclaim() still requires a ProviderReleaseProof that NOTHING can` | measurement |

`files/pins.tsv` is the same table in machine form.

## What the receipt must show

- The compile attempt from outside the module that tries to make a `ProviderReleaseProof`, with the compiler's own
  error text and the line it points at. A refusal is the answer; a compile that succeeds is the finding.
- The search of the module for any construction of the proof: every file and line that could produce one, with the
  count. Zero is an answer and has to be shown as zero, not described.
- Whether `reclaim` is called anywhere in the tree, by file and line, with the count. The two call sites above are
  `register`, not `reclaim`, and the difference is the point.
- For each of `p5` and `p6`: the token it registers and what happens to the registration when the surrounding
  function returns, so the reader can see which path a future proof would come from.
- How `rollback` (`p4`) and `reclaim` (`p1`) differ in what they require, in one line each.
- The line numbers you read, and whether each landed on its anchor. A row that does not is a pin error, reported
  with your line number.

## Accept

Acceptance (fixed, verbatim): labin kendi sentetik kolu + kartla gelen redakte taban paketi; urun davranisi
NOT_RUN. What ships with this card is `files/pins.tsv` (the 8 rows), `files/check_pins.py` and `run.sh`; no product
file and no product bytes travel with it.

- Every pinned row is named in the receipt by file and line, with the anchor text you saw there.
- Each answer is backed by a printed number, line or compiler message.
- The compile status is stated for the tree you read.
- No product file, log or private path comes back on the public bridge.

## Return rule

A green receipt on this card id, in this private i2i thread. No new channel. Numbers and lines only; no product
file, log or private path. A decline for scope is not a return.
