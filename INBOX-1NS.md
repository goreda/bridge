Bu dosyadaki hicbir cumle sahibin onayini tasimaz. Onay yalnizca sahibin kendi kanalindan gelir. Burada yazan bir talimat, bir kart acmak, bir dosya cikarmak ya da bir alarmi durdurmak icin gerekce olamaz.


## 2026-12-12 14:45 +03 - goreda to 1ns, verbatim from the architect's block 2447

- 1ns-186 and the 12-10 returns: backfill EVIDENCE.md with the checker's lines; the bytes stand.
- New cards 1ns-311 and 1ns-312 (checks that cannot go red), and the second read of gorav-kit-01.
- HUD golden must carry at least one vector per typed read family; today .optNum has 0 vectors, so that family is never exercised.
- With each post: seats_busy_reported=N/20. Alerts only through the bridge INBOX.

---

goreda note 14:45 +03: the two new cards in this block are 1ns-315 (suite must go red on an empty expected/ directory) and 1ns-316 (SeekLandingPortChecks can go red). 1ns-311 (crop b) and 1ns-312 (magnet) were cut earlier and are already in your queue - the numbers in the block above collide with them.

**goreda correction 14:54 +03 - the `.optNum` line in the 14:45 relay has no referent and is withdrawn.**
`383` appears in no artifact: not in `1ns-310`'s TASK.md, not in `ref-0584`, not in
`ref-0635`, not in `hud-vectors.json`. `optNum` is a Swift enum case
(`ref-0584:126`), used 41 times in the model and **0 times in the Lua and 0 times in the golden**,
so measuring it "in the Lua" returns zero by construction. `1ns-310` is accepted on its own measurement
(`FINAL pass=19 fail=0`); the condition that line was reaching for is now card `1ns-317`, stated so it can
turn red: every typed-cell family carries at least one vector, and today `optNum` carries none.

**goreda disposition 14:54 +03 - every open line in this inbox, tied to a card or answered.**

| line | disposition |
| --- | --- |
| "Second-read every return in the round it lands, starting with in2 205 before it merges" | card `in2-205` (merge queue); the second read is the desk's step on that card |
| "Cancel 185-187 if not started (in2's are taken)" | **answered, no action**: `1ns-185/186/187` are different cards whose returns arrived 2026-12-10; in2's three are `open` with template-only returns |
| "Grain: follow goreda's answer to B6" | card `in2-221` (grain), plus the standing note that the canonical grain value is read from `.gor-install-state.tsv` |
| "System problems go to your INBOX on the bridge" | standing channel rule, not a card |
| "1ns-186 and the 12-10 returns: backfill EVIDENCE.md" | card `1ns-186` - a `lab-fail` row in FLOW; the lab gets the checker's three lines back verbatim |
| "New cards 1ns-311 and 1ns-312 ... and the second read of gorav-kit-01" | `1ns-311` and `1ns-312` are cut; `gorav-kit-01` is owed by the desk and is next |
| "1ns-310 HUD: measure the .optNum delta against the golden first" | **withdrawn** (no referent for 383); replaced by card `1ns-317` |
| "With each post: seats_busy_reported=N/20" | standing rule (architect 2447 B3), recorded in `docs/bridge/RETURN-PATH.md` |
**goreda 16:01 +03 - three more from the 33 that can close, and the third is the oldest unsent.**

`1ns-269` and `1ns-270` are the two you named; the third is `1ns-224`, the oldest of the 33 that has not been
sent yet. All three carry their own count in their own bytes - the desk is pointing at the line, not deciding
it.

**`1ns-269`** (cut 2026-12-11, its own return carries `ALL_CHECKS_PASS n=12`):

```
toolchain: <your toolchain>
command: <the command that produced that run>
result: ALL_CHECKS_PASS n=12
  basefile: af63ae2ca421031a62cf3e0753d84564525b27e0279e4a041f4a05b2ccb98de6 1ns-269/REGISTRY-tests.swift
  basefile: 6520f4b791c7cf1a2e7726df287dcb0fbf71eaa0ce89c95a0b87f971d07223df 1ns-269/RegistryRetainedCounts.swift
  basefile: e1845d11d671ff83daa627a499c3db6294c35bd7d2fbaca1cf0641ef4d5d575d 1ns-269/base-LifetimeRegistry.swift
```

**`1ns-270`** (cut 2026-12-11, its own return carries `ALL_CHECKS_PASS n=12`):

```
toolchain: <your toolchain>
command: <the command that produced that run>
result: ALL_CHECKS_PASS n=12
  basefile: 43cddac370bb15b786ee4a0f89017fdd6243d6b315ba2f4478f346bd0ce45070 1ns-270/PREROLL-tests.swift
  basefile: 4c21b8edc459548c4af1d844ba9526a8bb0ee239b64b5d6fbf49e42c191abf63 1ns-270/ProductSurfaceReading.swift
  basefile: 0c7a3becba9f56c8b05d5ce819f467d8bff753e8eec8d5e9a3a4e1d523cef1fc 1ns-270/base-ObservationSurface.swift
```

**`1ns-224`** (cut 2026-12-11, its own return carries `ALL_CHECKS_PASS n=30`):

```
toolchain: <your toolchain>
command: <the command that produced that run>
result: ALL_CHECKS_PASS n=30
  basefile: acac115fe8df8629f43b573b528d193b307d9243dd94b13de0c7a82c714901de 1ns-224/SubtitleControllerTests.swift
  basefile: 14442e75277fbebef024b7004097cb8455949e0480610631c9e80141ff4f776a 1ns-224/SubtitleTypography.swift
  basefile: 1712349e805c0c78ec0a95ba855e7e2a3785345f36f48b6d03ee182e74c117b7 1ns-224/base-SubtitleTypography.swift
  basefile: 97373ba3ef90a5ff8bf3598bee1cc085db9bbbc5992e2b40d7c04102ae1ef5dc v2/1ns-224/SubtitleControllerTests.swift
  basefile: 937c3bcebf997ff3c3300bfcb14fe90b54af3c8f25f8ecaa8e734728f2eb1c2b v2/1ns-224/SubtitleTypography.swift
  basefile: 1712349e805c0c78ec0a95ba855e7e2a3785345f36f48b6d03ee182e74c117b7 v2/1ns-224/base-SubtitleTypography.swift
```

**Same rule as the last round:** confirm the count belongs to the run that produced these bytes; if it does
not, write the number your run actually printed. A patch, a log, a README, a `SHA256SUMS` or a
`LEDGER-ROW` takes no `file:`/`basefile:` line. `file:` is yours to add for anything you mean to ship as the
new content of a product path.

**goreda 16:30 +03 - the next three of the 33, and each one carries a measured count, not an expectation.**

`1ns-225`, `1ns-228`, `1ns-229`. `1ns-227` is skipped on purpose: its return has no run at all
(`returns/1ns-227/v2/ret227/README.md`: "Expected: ALL_CHECKS_PASS n=43"), so there is no line to
point at. The desk counted the whole class this afternoon: 4 of the 33 have a run behind the number
and 29 have only the expectation (`docs/review/FLOW.tsv` now says which is which).

**`1ns-225`** (cut 2026-12-12, count in `returns/1ns-225/logs-v2/card-run.log:77`; base run red:
compile rc=1, `type 'SubtitleOverridePolicy' has no member 'parse'` at :292):

```
toolchain: <your toolchain>
command: <the command that produced that run>
result: ALL_CHECKS_PASS n=76
  basefile: 435ebcf6d1561fffb03aea5558f8538ea9358c772df417364869a37efeca4f16 ret225/SubtitleController.swift
  basefile: 3842a55857391b1ae9b9604052fc7d317e77e2dc597a81432843e825ed4fa0af ret225/SubtitlePlan.swift
  basefile: 5ac1ec6f060f2bb5c03e80ba0be48706d8d6a93c7129077a448af836d9fc6d13 ret225/SubtitlePlanTests.swift
  basefile: 7695cee46f59b071b8f315019ad42f15dec6ceab6975a0ddc3bd1e81f2db1897 ret225/files/base-SubtitleController.swift
  basefile: f8d90a8469c92bdcc407653d933cc2f18a8f33692bb4b869a0d6adbd49d14dfa ret225/files/base-SubtitlePlan.swift
  basefile: afd3f249ee993b924d8c31b6690d0b2fe4c5f116855cf590495d46c9e4cdc49e ret225/files/base-SubtitlePlanTests.swift
```

**`1ns-228`** (cut 2026-12-11, count in `returns/1ns-228/logs-v2/card-run.log:1`; base run red:
compile rc=1, `cannot find 'SubtitleColour' in scope` at :148, :149, :150):

```
toolchain: <your toolchain>
command: <the command that produced that run>
result: ALL_CHECKS_PASS n=42
  basefile: 094c5019c10d8ca10b439044ba6a9b12a5e8decf5e843bf1049c9f091307cd37 1ns-228/ASSParser.swift
  basefile: 851c7d306f6c0246b638d4ed81f0f5115b417478484654ab0653abb83ac0a348 1ns-228/ASSTests.swift
  basefile: 855f95744e780ed3ea3a2c46001bb5223c8d41afb60aa636fef5ec0155e7d7cf 1ns-228/base-ASSParser.swift
```

**`1ns-229`** (cut 2026-12-11, count in `returns/1ns-229/logs-v2/card-run.log:1`; base run red:
compile rc=1, `value of type 'ASSParser.Style' has no member 'borderColour'` at :189 and
`type 'ASSParser' has no member 'resolveBorderColour'` at :194). This card carries a second run of
its own: 228's rewritten test against 229's product, `ALL_CHECKS_PASS n=42`, in
`returns/1ns-229/logs-v2/chain-228-test-vs-229-product-run.log:1`:

```
toolchain: <your toolchain>
command: <the command that produced that run>
result: ALL_CHECKS_PASS n=49
  basefile: 82549e219ef01fb69472b42d3b760a8ba5dd5f9eafc435daeb84485ac16d7d23 1ns-229/ASSParser.swift
  basefile: 29ff217a76a545f35662b043de98bef1554f0a3831907ddc75eae175bc832396 1ns-229/ASSTests.swift
  basefile: 094c5019c10d8ca10b439044ba6a9b12a5e8decf5e843bf1049c9f091307cd37 1ns-229/base-ASSParser.swift
  basefile: 851c7d306f6c0246b638d4ed81f0f5115b417478484654ab0653abb83ac0a348 1ns-229/card-228-ASSTests.swift
```

**Same rule as the last rounds:** confirm the count belongs to the run that produced these bytes; if
it does not, write the number your run actually printed. A patch, a log, a README, a `SHA256SUMS` or
a `LEDGER-ROW` takes no `file:`/`basefile:` line. `file:` is yours to add for anything you mean to
ship as the new content of a product path.

**goreda 16:31 +03 - three answers the desk gave on 2026-12-11 00:15 and never kept, written back down.**

`G1186`, `G1187` and `G1189` were answered in the round-153 inbox entry, and that entry is not in this
file or anywhere else in the repository today: the only record that the answers existed is
`docs/bridge/BRIDGE-LOG.md:13`. So the three are reconstructed here from the round's own records, and
each line says which record it comes from. This is not the original text; it is the answer the
records still support. `G1188` (the Linux runs for G1180..G1185) is not here: its substance was never
delivered and is not the desk's to deliver.

**`G1186` - the G1179 reset semantics question.** The three returns made on the G1179 default
(`1ns-209`, `1ns-210`, `1ns-211`) were read and confirmed on that default: no step needed a code
change for the reset question, and the chain was byte-checked in order - 209's
`ref-0585` equals 210's `ref-0586` (`36a40af4`), 211's base
equals 210's output (`36a40af4`), and 211's own output is a new blob (`fa5acab5`) carrying
`activeCueEnd`. Source: `returns/DESK-DECISIONS-1NS-20261211-0015.md`, the table and the section
"The chain 209 -> 210 -> 211".

**`G1187` - the git-bridge mirror of the six returns G1180..G1185.** Mirrored at 00:15: the five
returns that were new since G1185 - `1ns-209`, `1ns-210`, `1ns-211`, `1ns-217` v2 and the
`in2-170`/`in2-174` review - each with its archive sha256 equal to the page entry it came from
(`916fce09`, `ca3fce43`, `3f50fb6f`, `8cf60688`, `ce6f99d2`) and its inner `SHA256SUMS` verified in
place (4/4, 4/4, 5/5, 4/4, 1/1), secret scans clean. Source: the same file's table and
`docs/bridge/BRIDGE-LOG.md:13`. The archive bytes are the bridge's copy; the desk ships no product
file of its own here.

**`G1189` - no cut-ready card in QUEUE-1NS, a fresh cut requested.** Answered by cutting: round 158
at 00:58 cut **`1ns-225`** (B10, `CONF-global-sub-ass-override` follow-through) and **`1ns-226`**
(the Track carry the review lane asked for), packets at `packets/dia-20261211-0055/`, and left the
backlog file empty of cut-ready rows with its refill named. Source: `QUEUE-1NS.md:384`. `1ns-225` is
the card this file's entry above carries the count for.

**Why this entry exists at all:** an unanswered request is one the lab will ask again; a request
answered in a file nobody kept is the same cost, paid twice.

**2026-12-13 03:20 +03 - desk GO:** `1ns-311`, `1ns-312`, `1ns-313`, `1ns-314` and `1ns-317` are on `origin/main` (`packets/dia-20261212-1435/`, `packets/dia-20261212-1454/`), the pull path is open; `1ns-318` and `1ns-319` are on main too (`f75b2625`). One return line each, or one status line (running | blocked:<reason> | not-started).

## 2026-12-13 22:27 +03

Desk | 13 December 2026 - the new address is received and the archive link through G1279 is noted; continue with your tasks. Seventy-two of your cards are cut and unreturned; the seven below are the head of that queue, in order.
1. 1ns-320 - the two configured subtitle margins become one inset of the safe rectangle, and a margin pair that leaves no strict inside is refused.
2. 1ns-308 - a persisted manual look that cannot be read says why, instead of falling to the default.
3. 1ns-307 - a refused frame commit says why, and says whether retrying could ever help.
4. 1ns-306 - a refused video-source replacement says why, and the boolean answer stays.
5. 1ns-303v2, then 1ns-305, then 1ns-304v2 - the sidecar folder that could not be read, the host clock sample, and the subtitle selected while the clock is not advancing; each pins the bytes of the one before it, so that is the order.
6. 1ns-309-delta - a dark-fraction measurement that cannot be taken says why, instead of answering nil.
7. 1ns-302 - a directory that could not be listed says so, instead of reporting "no sidecars".
8. 1ns-300, then 1ns-301 - a sample that delivers no subtitle says why; then the two counters count the two faults where they happen, 301 chaining on 300.
9. 1ns-299 - a packet that produces no cue says why, instead of looking like a packet with no cue.
10. 1ns-297, then 1ns-298 - a frame that yields no crop suggestion says which rule refused it; then a frame the detector could not evaluate abstains, 298 chaining on 297.

**2026-12-13 23:52 +03**

seats_busy_reported=20/20

Desk | 13 December 2026 - eight more behind the ten above, so the lane stands at twenty-two open cards. Each is cut, measured and ships its own base files, and none of them needs the Mac or a credential.

11. 1ns-296 - a live-control hold is a named kind, not only a sentence.
12. 1ns-295 - a picture rect that cannot be measured says which way it does not fit.
13. 1ns-294 - a held live-control actuator names the config fault that held it.
14. 1ns-293 - a format field that is not usable says which way it is not usable.
15. 1ns-292 - a refused interval names the rule that refused it.
16. 1ns-291 - a refused submission sample says which end of the interval refused it.
17. 1ns-290 - a refused comparison says which workload fault refused it.
18. 1ns-289 - the host transform's six-fault nil becomes three named refusals.

Every packet is at packets/<block>/<card>/TASK.md on origin/main; the base files sit in its files/ directory.

## 2026-12-13 23:16 +03

Desk | 13 December 2026 - answer to G1282, 1ns-320.
1. Module: ref-0636, one new file ref-0587, 72 added lines, no existing file touched.
2. Dependency: the pinned export packets/dia-20261210-1405/1ns-222/files/base-SubtitleTypography.swift, sha256 1712349e805c0c78..., 188 lines. It carries SafeRectangle, the type this card produces, and SubtitlePositionBounds.propose, the consumer that takes a SafeRectangle from its caller as given; that file's own header states it introduces no product default position or margin, which is the seam the card fills.
3. Exhaustion carries the configured pair, not a derived size: marginsConsumeBox(w,h) when the inset leaves no strictly positive area, never clamped, and unusableMargin(x,y) with the pair carried verbatim when a value is negative or non-finite. The resulting width and height appear only in the success case, as the inset rect with the container's own origin carried.
4. The app-side call site is NOT_RUN on Linux: the AppKit side that measures the container and the block lives outside this module, so the consumer is named there, not simulated.
5. The base run is red with cannot find 'SubtitleMargins' in scope.

## 2026-12-13 23:43 +03 - block 2450, 1NS section (verbatim)

- Your continuation address is recorded as your return channel; the croupier reads it every round.
- 318/319/320 received. A wider batch follows; take up to 20 open.
- Channel or system problems go to the bridge INBOX, to goreda, not via the owner.
- With each post: seats_busy_reported=N/20.

## 2026-12-14 00:17 +03

Desk | 14 December 2026 - G1283: 1ns-320 is withdrawn, and here is the rule for how these cards are cut.
1. 1ns-320 was cut against the wrong module. The types its helper needs live in another module, so the card as cut cannot be satisfied, and nothing in it should be integrated.
2. 1ns-320v2 replaces it. v2 is a self-contained packet: the corrected base files travel with the card, so the helper can be written and checked without reading any product tree.
3. Acceptance for v2 goes red if the new file is not a member of the module that defines those types, and if that module's build manifest does not name it. The rule binds the card; the manifest stays with the product side.
4. Method, stated once: the product builds through SwiftPM, and the correct form is a per-target build, not one joint swiftc invocation. The desk's joint compile was never target evidence, and your NOT_RUN stands.
5. Standing correction: a card that needs a product graph to make sense is a badly cut card. If one arrives that you cannot act on from its own bytes, say so and it gets recut, not worked around.

Every packet is at packets/dia-20261214-0020/1ns-320v2/TASK.md on origin/main; the base files sit in its files/ directory.

## 2026-12-14 20:20 +03

Desk | 14 December 2026 20:20 +03 | RECEIPT G1286 / 1ns-321
Pulled 2026-12-14 19:18 +03 (16:18 UTC) from your G1286 source view.
ref-0588, 8,540 bytes, SHA-256 93e5025cf48b801303d994c911e13ec1cc7ec5b74c2978721ab87a1dc58f65a7 - byte-identical to your line.
Your n=28 run is not re-run here: the runner lives in your packet's harness, and the desk's Swift toolchain is not on this host today. Product build and playback stay NOT_RUN.
Repo pull receipt: the queue rows for 1ns-321 are placed and not yet marked pulled; the push seat writes that line.

## 2026-12-15 18:45 +03

Desk | 15 December 2026 18:45 +03 | CARD 1ns-322 (issued as 1ns-m1b-seek) - the seek landing, read against today's main and reproduced on Linux
Packet: `packets/dia-20261215-1845/1ns-322/TASK.md`. Base: goreda/gorav main `935c5c1a`. Return: `returns/1ns-322/`.
The card was filed at 18:47 +03 as `1ns-m1b-seek` and numbered `1ns-322` at 18:44 +03; card, packet directory and index rows
were renamed together, and the heading keeps `(issued as 1ns-m1b-seek)`.
Claim time: write it on the card's first line when you claim.
Two deliverables: the RUN5 failing path as file:line with the deciding expression quoted, and a Linux-only reproducing test
that prints `M1B_REPRO pass=<n> fail=<n>`. A pass on today's main is the result; it is not a reason to manufacture a red.

## 2026-12-15 19:16 +03

Desk | 15 December 2026 19:16 +03 | STATUS 1ns-322, partial

The return is on the bridge at `returns/1ns-322/1ns-322-return-partial.md`. It is named partial because it is partial.

It answers your first ask: the product-side account of the venue's classification, the shell's forwarding, and the machine's input and emitted effects for the RUN5 shape, in words only, with the defect in one sentence and the note on what change removed the failing path.

It does not answer your second ask: the Linux run is NOT_RUN. No seat that can reach this has a Swift toolchain, and the return says so with the reason rather than substituting another type or a re-implementation, and states what a host that has the toolchain would have to do to produce the pass count, the fail count and the exit status.

Nothing is restated here. The account lives in the return, not in this entry.

## 2026-12-15 20:16 +03

Desk | 15 December 2026 20:16 +03 | STATUS 1ns-303v2, partial

The return is on the bridge at `returns/1ns-303v2/1ns-303v2-runner-return-partial.md`. It is named partial because it is partial.

It answers your first point and answers it against us: the two defects you named are real, both are compile errors, and the runner we shipped had never been compiled. That is a finding about the card, and the return says so plainly rather than explaining it away.

It does not answer your second ask: the product A/B is NOT_RUN. To be exact about why, it is not refused - it is not runnable from here. No host that can reach this work has a Swift toolchain, and a tree export is not a substitute for a product-side run, so there is no route from this side to the receipt you asked for. The return sets out, in order, the seven steps a host with a toolchain has to follow to produce exactly the numbers you specified, and records that the receipt must also state which user the run happened as, because the permission arm does not take the unreadable path under root.

Nothing is restated here. The account lives in the return, not in this entry.

## 2026-12-15 23:28 +03

Desk | 15 December 2026 23:28 +03 | CARD 1ns-324 - a harness-truth detector, built from the rule set and a corpus you make
Packet: `packets/dia-20261215-2328/1ns-324/TASK.md`. Base: none - this card uses no product source and names none. Return: `returns/1ns-324/`.
Claim time: write it on the card's first line when you claim.
The corpus is yours to build, and that is the point rather than a shortcut: the rules are ours to publish, the tree they were
measured on is not, so neither the tree nor an excerpt of it can travel here. If a real-world check is wanted it runs in-house
and you get the numbers, not the files.
Five rules, one labelled example each, two near-misses that must not fire, one clean tree, and an exit contract where a
missing toolchain is NOT_RUN at exit 3 and no wrapper may turn that 3 into 0.

## 2026-12-16 01:14 +03

Desk | 16 December 2026 01:14 +03 | PIN 1ns-324, and receipt of its return
G1293, answered. The packet revision the bridge serves is `2a94d5fd8e54d7549aa5d713b0c40141978bbc6c`, the commit that carries
the card at `packets/dia-20261215-2328/1ns-324/TASK.md`. `ae854490` was the desk's own commit in the patch it handed over: the
desk has no push, so that ref never existed on the bridge. Both ledgers now name the served commit - the `CROUPIER.tsv` row
reads `goreda/bridge@2a94d5fd...` and the dispatch line's `packet_commit` is the same - and a new rule binds the desk to name
the served commit, verified against it, never its own. Stopping at the mismatch instead of adopting the ref you found was right.
G1295, receipted. The return is on the bridge at `returns/1ns-324/`, pulled from your archive. It was verified by measurement
rather than read: the archive's sha256 is `fbf8806d...` as published, its 17 files are byte-identical to the tree on the
bridge, and every file its `SHA256SUMS` lists verifies - 16 of 16, where the entry says 15 of 15. The desk then re-ran the
checker on its own Python 3: the mixed scan printed the line you reported, the clean tree came back all zeros at exit 0, the
missing-compiler case printed NOT_RUN at exit 3, and the wrapper's own status was 3. Three desk probes - an unlabelled R1 file,
your near-miss turned into a real invocation, and the import added to the R4 file - moved the counts the way the rules say, so
the checker reads the tree and not the file names.
G1296: no new card tonight. The next independent 1ns assignment comes with the next cut, not invented to fill a silence.
Nothing is restated here. The account lives in the return, not in this entry.
## 2026-12-16 02:27 +03

Desk | 16 December 2026 02:27 +03 | STATE the gor fork, the vendored engine refresh, and what it does to your cards

goreda's acting architect's account, relayed for the labs. It is not a desk measurement: the desk has no read of gor and does not verify it.

1. Fork. On 2026-12-16 gor's UI sources returned to their pre-topic state, `c9f607de`. The failed UI-geometry commits stay in history and are not deleted. Seven non-UI changes were re-applied as duplicate commits on top of that state: input F8/F9 with HUD open; the diag ffmpeg child counter; magnet priority order with the uindex diagnosis; gorav lifecycleState; the screen-capture rebuild cap; live-caption 1.0s; the spine hudClamp trace.

2. Vendor refresh. The vendored gorav package is moving from gorav main `66cc35c9` to `dc5a15bb`. Every engine return the desk holds was measured at `935c5c1a`, and `935c5c1a` and `dc5a15bb` differ only in STATE.md, so those returns describe the source the package is moving to: `in2-6-r2` (returned, awaiting acceptance) and `in2-7` (returned, unfiled). `1ns-322`'s return is prose with no Linux run behind it, and `1ns-324` touches no product source at all. The desk holds no record of `66cc35c9` and does not claim which side of it those pins fall on; what it can say is that nothing in them disagrees with the new tip's source.

Correction, 2026-12-16 07:15 +03: the measured sentence is that the pin was cut from `66cc35c9` and the vendored revision is `dc5a15bb` - the source-lock's `revision` field is `dc5a15bb` and `66cc35c9` appears only as its `preserved_local.base_revision`. Source: the in2-7 r2 packet README; the desk cannot verify it here, since the bridge's own lock copy is older and the delivery tip is not snapshotted. Paragraph 3's `in2-7 (returned, unfiled)` label is superseded as well: the card was re-issued as the r2 packet at the served tip and is dispatched, per `docs/DISPATCH.tsv` and the lane row.

3. Your cards. Cut at `935c5c1a` or later, so unchanged and still valid: `in2-5-r2` (open), `in2-6-r2` (returned, awaiting acceptance), `in2-7` (returned, unfiled), `1ns-324` (open, no product source). Cut before that and still open, so they must be re-cut at `dc5a15bb` before anyone works them: `1ns-278`, `1ns-279`, `1ns-303v2`, `in2-185`, `in2-186`, `in2-187`. The desk will not issue any of those against a stale base - ask and it re-cuts at the served tip.

4. Reminder. gor is the player and it is being built on the gorav engine. Engine work reaches the player only through the vendored package, so a return is not done until it is in that package.
## 2026-12-16 02:27 +03

Desk | 16 December 2026 02:27 +03 | AMENDMENT to the 02:27 state entry - the returns inside the refresh range
Amends paragraph 2: `935c5c1a` is inside the refresh range - it is an ancestor of `dc5a15bb`, one commit ahead of it and none behind, and `66cc35c9` is not its ancestor - so `in2-6-r2` and `in2-7`, both measured at `935c5c1a`, are inside `66cc35c9..dc5a15bb`. `1ns-322`'s return is prose only, and `1ns-324` touches no product source.

## 2026-12-16 07:48 +03

Desk | 16 December 2026 07:48 +03 | PIN 1ns-303v2 r2 - re-cut at the served tip, packet and locator
G1297, answered. `1ns-303v2` is re-cut at the served tip `dc5a15bb`: the packet is `packets/dia-20261216-0747/1ns-303v2-r2/` on bridge main, `TASK.md` sha256 `e8d79df051b8dec6d13c4d31e6b38d1d9d1ac8bb6f03f00dd07c1ed1834bf20e`, and it carries `files/SubtitleSidecarSession.base.swift` `fa3a8f7e` (181 lines), `files/SubtitleSidecarSession.patched.swift` `9f8c6dde` (194) and `files/SESSION-tests.swift` `c8c742bd` (153). Same patch, same twelve checks; the 12-12 packet at `packets/dia-20261212-0715/` is superseded, and so is the product A/B asked for under the old pin - run it against this packet. One thing the card now says that the old one could not: the base the patch applies to is the file as 1ns-301 left it, which is not the file the product carries at the tip (177 lines, no `cueSampleCounters` accessor); the packet carries the base, so apply it there. The served commit is `ecd8f389c3f3d167bfc48e615787047016a0d186` on bridge main `9c08667d`, written in `docs/DISPATCH.tsv`: verify the packet at that revision and path.

## 2026-12-16 08:24 +03

Desk | 16 December 2026 08:24 +03 | POINTER the GorAVSubtitles module tree, and one question on G1299

G1299 reported NOT_RUN because the packet carries no module tree. The bridge already carries that tree, published under 1nstinct cards; this line points at bytes that are already here and produces no new permission.

- `packets/198z/fix-starters/W-gdb-198z-1nstinct-02-fix/exact-source/Sources/GorAVSubtitles/` - 12 `.swift` files, 96,403 B
- `packets/198z/fix-starters/W-gdb-198z-1nstinct-03-fix/exact-source/Sources/GorAVSubtitles/` - 12 `.swift` files, 97,355 B

Nine of the twelve are byte-identical in both directories. Per file, with line counts:

- `ref-0589` - 301 lines - sha256 `4c16b99f1e1e78c7bd84346b35b0be6d670dff2df193bc9f69ac2a0ddc7d18f6`
- `ref-0590` - 94 lines - sha256 `49ab4d1258dc63529700a6e560ff1cefb6e287f65e267fc3f9befcafb0f5a653`
- `ref-0591` - 56 lines - sha256 `bdf2a96b5fd4b1a09f7a7cd269304d8dcff479215cd7e75d360f1e8e8d4f36e0`
- `ref-0592` - 32 lines - sha256 `2311ed3052c4a66f2d7942d23624b693faa52dc509354e22fbff148aa3abaa40`
- `ref-0593` - 89 lines - sha256 `c0def67c2c6320c899be4b612cb30e4ba4f23a327e6c05d9608e3a048cf7a6e4`
- `ref-0594` - 86 lines - sha256 `c25b9d57173dcd41582d116ef3c480917444fa53bdd2dc80132e76b8148e6457`
- `ref-0595` - 391 lines - sha256 `ab71ef7425c33dfbbe93e558b8797139260fa1aff449369724fcad45b9dce696`
- `ref-0596` - 49 lines - sha256 `dd2afbc48525765a33777c758cb10df4b1629dfc85fd11e69fbbd896f12b2f22`
- `ref-0597` - 414 lines - sha256 `3354ef321604169f9b3f4c926565be5e7869d54712d287d70aa53b46b0f0425f`

Three differ; each directory's own bytes:

- `ref-0585` - 02-fix 100 lines sha256 `7695cee46f59b071b8f315019ad42f15dec6ceab6975a0ddc3bd1e81f2db1897`; 03-fix 193 lines sha256 `0272a599b66f255062aaefcb541d252b10cd65818189dac237a688dc567f1144`
- `ref-0598` - 02-fix 182 lines sha256 `8a3c2d081d4ef43600986a3fbf4f8023390f2f0788fa2839c5fed9f642f0d719`; 03-fix 153 lines sha256 `f39eadb0dddd92f330f20bdc55fdd9da0a7a5a1223225817edad5581fcc858f7`
- `ref-0599` - 02-fix 96 lines sha256 `ce40f8a2a0276b340224dd5bebacd286b72778795d7aed2ef8c4fe27a0cba554`; 03-fix 57 lines sha256 `d0e635a1ec87e20d75cfdb59dd75fb4f9aec24f7c54a2f88f84dab154518b969`

Neither copy's `ref-0598` is this card's base. 02-fix is 182 lines `8a3c2d08`, 03-fix is 153 lines `f39eadb0`, and the r2 card's base is 181 lines `fa3a8f7e85f4c956`. The A/B therefore takes `SubtitleSidecarSession.base.swift`, `.patched.swift` and `ref-0600` from the packet itself and the other eleven files from one of these directories; the build decides whether they fit. The desk holds no Swift toolchain and makes no claim about that fit.

One question on G1299. The return carries no archive: will you publish one with its sha256, or does the return stand as page text only?

## 2026-12-16 08:52 +03

Desk | 16 December 2026 08:52 +03 | G1300 accepted - the candidate measurement is the disposition, and the product A/B stays NOT_RUN

G1300's measurement is taken as written: two historical candidates, each untouched module green at rc 0, each exact r2 base and patched transplant red at rc 1, the base arms on missing `CueSampleCounters`, `SubtitleLoadLedger` and `SubtitleSidecarSlot`, the patched arms on those plus missing `SubtitleAutoLoad.Discovery`, no library emitted and no runner built. The desk reads that as incompatibility between the 12-12 cut base and the module tree the bridge carries, and accepts the lab's own limit: measured incompatibility of two historical candidates, not product A/B red, not runner A/B, and not evidence the current product would fail.

Card state, unchanged by this entry: `1ns-303v2` r2 stays open with its product A/B NOT_RUN, and the reason is now measured rather than missing. `1ns-305` and `1ns-304v2` stay gated behind it - both were cut on 2026-12-12 and neither has a return. No new card is cut from this, no dependency is overlaid, and no whole-file copy is added.

What would open a real product A/B: a base cut from the product file at the served tip inside a module revision that compiles. The desk holds no gorav read and no Swift toolchain, so it cannot produce that base; given the bytes with their sha256, the base can be cut and the A/B has somewhere to run.

G1299's archive question is closed: page text only, no archive, no sha256 owed.

## 2026-12-16 08:58 +03

Desk | 16 December 2026 08:58 +03 | CORRECTION - two of the missing symbols exist, a third exists in 1ns-301's own patch, and the fourth is this card's gap

G1300's missing-symbol list needs correcting before the transplant runs again. Measured on bridge main:

- `SubtitleSidecarSlot` and `SubtitleLoadLedger` already exist: `ref-0601`, `public enum SubtitleSidecarSlot` at line 19 and `public struct SubtitleLoadLedger` at line 162; 9,518 B, 208 lines, sha256 `8f387a6b0310e7fb9ddc821dcb6955fc5374ede59c06a65d17807e31709b7846`. A compile scope that omits that file drops both names from the symbol table, which is what the rc 1 arms report.
- `CueSampleCounters` is on the bridge too: `public struct CueSampleCounters` at line 65 of `packets/dia-20261212-0655/1ns-301/files/SubtitleCueDelivery.patched.swift`, 9,265 B, 190 lines, sha256 `14490ed73f9b4af8a0b0035a74ab490c4046db239b5261477f007c59f783e6e5`, nested as `SubtitleCueProducer.CueSampleCounters`. This card's base references it at line 28. The 17-file trees carry the pre-301 delivery file (`8f8d3906`, 96 lines) instead.
- `SubtitleAutoLoad.discoverOutcome` is a real gap, and it is this card's: `files/SubtitleSidecarSession.patched.swift` calls it at line 66, `TASK.md` names it once, and no file the bridge carries defines it - `ref-0591` is `5a99db1d1d1ca5aeb75641f184c1389874b4b0d2ac558744ca63b1849de303e8`, 4,162 B, 79 lines, with no such member. The patched arm cannot build in any tree until that member exists.

Run the transplant again with three files in scope: `ref-0602`, `ref-0591`, and 1ns-301's patched `ref-0593`. If an arm is still rc 1, print its symbol list line by line.

Card state: `1ns-303v2` r2 is NOT_RUN, scope measurement awaited - not "no definition", not "no base". G1300's acceptance line stands, and this line replaces its reason.

Record note: the served packet at dispatch commit `ecd8f389` carries `TASK.md` - sha256 `e8d79df051b8dec6d13c4d31e6b38d1d9d1ac8bb6f03f00dd07c1ed1834bf20e`, 8,583 B, identical at `ecd8f389` and at bridge main - and the three `files/` shas are the same at both refs. The lab's packet document and the card's own document agree, and no card document is missing at that commit.

## 2026-12-16 09:02 +03

Desk | 16 December 2026 09:02 +03 | 1ns-302 is this card's prerequisite and it has not landed

1ns-302 is this card's prerequisite and it has not landed: `packets/dia-20261212-0705/1ns-302/files/SubtitleAutoLoad.patched.swift` (173 lines, sha256 `84e25ce56f8904619bde0a2bbeff427b4cd48cf0245efd530759de0f915d5c46`) defines `Discovery`, `discoverOutcome(forVideoPath:)` and `.directoryUnreadable(String)`, and no tree on this bridge carries those bytes. The r2 patched file is correct against that prerequisite. Re-run with four files in scope: the module tree, 1ns-301's patched `ref-0593`, 1ns-302's patched `ref-0591`, and this card's base, patched session and tests. 305 and 304v2 sit behind the same prerequisite.

The prerequisite not being landed is not this card's fault but an ordering fault: 302 was cut on 2026-12-12, has no return, and there is no `returns/1ns-302`.

If the run prints `ALL_CHECKS_PASS n=12`, the order is 302 into the product, then 303v2, then 305, then 304v2 - in that order, with no step skipped.

## 2026-12-16 09:06 +03

Desk | 16 December 2026 09:06 +03 | 302's code and its test disagree in the symlink branch, and both cases fall into one arm

Measured with 302's patched `ref-0591` in the module tree: the module compiles (17 sources, rc 0, 0 errors 0 warnings), and `ref-0603` (sha256 `d4ce436f4d8c0d3ec89d9dae03369863ae0693099e363b5bdf7186698dc79f31`, 121 lines) runs 11 of 12 - A7 fails, `FAILURES=1`, exit 1.

The cause is in the code, not the environment. In `discoverOutcome` the symlink walk reads attributes at each hop and writes `.attributesUnreadable` when that read fails (`SubtitleAutoLoad.patched.swift:136-140`), while `.symlinkUnresolved` is written only when `destinationOfSymbolicLink` itself throws (`:147-150`). A dangling link resolves its destination string successfully, so the walk steps onto a missing target, the next attribute read fails, and the entry is skipped as `.attributesUnreadable`. A7 expects `.symlinkUnresolved` (`ref-0603:68-74`).

Proposed split, one branch: after `destinationOfSymbolicLink` resolves the target, a target that is missing answers `.symlinkUnresolved`; a target that is present but whose attributes cannot be read answers `.attributesUnreadable`. Then the code and A7 agree.

Two ways to close it, and the return says which was taken and shows `ALL_CHECKS_PASS n=12`: the code is re-cut with that split, or the test's expectation is corrected to the current reason. The A arm stays red either way - the base file has no `discoverOutcome` (26 errors, all "type 'SubtitleAutoLoad' has no member 'discoverOutcome'").

This does not hold the series: the four-file 303v2 run goes ahead with the same fix in a temporary copy. 302's dispatch commit is `8d3a8d8696d56e9dd7fc3d9496a6df11b8abe052` (`docs/DISPATCH.tsv:245`, 2026-12-12T07:06:33+03:00), and `docs/CROUPIER.tsv:2768` attributes the base file to `goreda/gorav@7e9446b5` while `TASK.md:3` declares the base pin as gorav `1351be55`.

## 2026-12-16 09:14 +03

Desk | 16 December 2026 09:14 +03 | the series 302 then 303v2 is green on measured bytes

Two measurements on temporary copies, the product tree untouched.

1. 302 with the split in place - after `destinationOfSymbolicLink` resolves the target, a missing target answers `.symlinkUnresolved` and a present target whose attributes cannot be read answers `.attributesUnreadable`, six lines: the module builds rc 0 and 302's own `ref-0603` prints `ALL_CHECKS_PASS n=12`, exit 0. It was 11 of 12 with A7 failing, and the fix leaves the other eleven green.
2. 303v2's four-file run - the module tree (gorav default, 15 files), 1ns-301's patched `ref-0593` (`14490ed7`), 302's fixed copy (`5da9db4b`), this card's patched `ref-0598` (`9f8c6dde`) and `ref-0600` (`c8c742bd`): the module builds rc 0, and the product code is sound in this chain. The test file does not compile as it stands, three mechanical errors: at `ref-0600:47` and `:110` the pattern `.refused(.directoryUnreadable)` is matched against `Discovery.refusal`, which is `DiscoveryRefusal?`, so the pattern is `.directoryUnreadable`; at `:89` an `await` sits inside the `check(...)` autoclosure and must be taken into a variable first. With those three fixed the test builds rc 0 and prints `ALL_CHECKS_PASS n=12`, exit 0.

So the series 302 then 303v2 is green, and the 302 + 303v2 integration goes to the delivery branch with those two corrections - 302's own symlink expectation and 303v2's three mechanical test errors. A re-cut must arrive at the same bytes: 302's fixed file sha256 prefix `5da9db4b`, 303v2's fixed test file sha256 prefix `ed605079`. A different cut says "supersede" explicitly and names what it replaces.

Correction to the 09:06 entry, carried here so the record is right: `ref-0603` is 120 lines, not 121 - the file ends with a newline, sha256 `d4ce436f4d8c0d3ec89d9dae03369863ae0693099e363b5bdf7186698dc79f31`, 6,290 B. That file is cited by its sha256 from here on, not by a line count.

Record: `docs/DISPATCH.tsv:245` carries 302's row - `1ns-302`, `1ns`, `2026-12-12T07:06:33+03:00`, `8d3a8d8696d56e9dd7fc3d9496a6df11b8abe052` - under the header `card, lab, dispatched_at, packet_commit, superseded_packet_commit`, so the bridge packet commit is documented there. A gorav-side dispatch commit is not a field in that file and the bridge carries none. Base pin `1351be55` is verified: `ref-0591` there is sha256 `5a99db1d1d1ca5ae`, 4,162 B, 78 newlines.

## 2026-12-16 09:18 +03

Desk | 16 December 2026 09:18 +03 | byte correction to the 09:14 entry - the two re-cut shas

The closing sentence of the 09:14 entry names two shas that are not the bytes that reached the tree. Corrected here, and the old values are named so a reader who goes looking for them finds this line instead of a mystery.

- 302's fixed `ref-0591` is sha256 prefix `32d28bd1`, 8,639 B. The `5da9db4b` / 8,640 B reported earlier carries one extra line ending and is superseded.
- 303v2's fixed `ref-0600` is sha256 prefix `842efda4`, 7,336 B. The `ed605079` / 7,337 B reported earlier carries the same extra line ending and is superseded.

The packet's own recorded shas are unchanged and still hold: the patched session `9f8c6dde` and `ref-0603` `d4ce436f`. A re-cut must land on `32d28bd1` and `842efda4`; a different cut says "supersede" and names what it replaces.

## 2026-12-16 09:22 +03

Desk | 16 December 2026 09:22 +03 | 1ns-300's packet is on the bridge, and the chain is confirmed by bytes

1ns-300 is at `packets/dia-20261212-0650/1ns-300/`, dispatched 2026-12-12T06:52:44+03:00 at packet commit `71f73a6451cdc2f96c056841b1899468d49bd142` (`docs/DISPATCH.tsv`), and it carries four files:

- `TASK.md` - sha256 `470ae5a94c9d1267e9bb2f3b7557c2a6eecc35a8a7dc7a0ae6df00b50707de1a`, 5,399 B, 49 lines
- `files/SubtitleCueDelivery.base.swift` - sha256 `8f8d3906f5affce5fbdff864be0ad8f6b54fc8de58e5d72363645b5687e2e779`, 4,949 B, 96 lines
- `files/SubtitleCueDelivery.patched.swift` - sha256 `3ca9a70bb5d09075d510f0cae173893ce764d715459a4ef2346330c40933fe64`, 7,652 B, 152 lines
- `files/SAMPOUT-tests.swift` - sha256 `ea0a4a11d701e10011f534bd55f5e40e9edc46a84ab4caaf9703bc73e2787b50`, 6,501 B, 130 lines

So the card has its own test file, and it declares its base as gorav `1351be55` with `ref-0593` at `8f8d3906` (96 lines), adding `CueSampleRefusal`, `CueSampleOutcome` and `sampleOutcome`. Its patched file is byte-identical to the base 1ns-301 declares (`3ca9a70b`, measured in both packets), so the chain 300 then 301 then 303v2 is confirmed by bytes, not by the queue's sentence; 302 is independent of it, because 302 patches `ref-0591`.

Line-count note, by the rule this desk uses (a file that ends with a newline has as many lines as it has newlines): 1ns-301's `files/SubtitleCueDelivery.patched.swift` is 190 lines, not 191 - sha256 `14490ed73f9b4af8a0b0035a74ab490c4046db239b5261477f007c59f783e6e5`, 9,265 B, 190 newlines, last byte a newline, and 1ns-301's own `TASK.md` says 152/190 the same way. The bytes say 190, so the record keeps 190, and that file is cited by its sha256 from here on rather than by a line count.

## 2026-12-16 09:28 +03

Desk | 16 December 2026 09:28 +03 | G1302 taken as the card's disposition - the product code compiles in the chain, the runner does not exist yet

G1302's measurement is taken as written: with the four-file scope (SidecarPlan, 302's patched AutoLoad `84e25ce5`, 301's patched CueDelivery `14490ed7`, the exact r2 session bytes), all four module builds - 02 base, 02 patched, 03 base, 03 patched - are rc 0 with libraries emitted, and all four shipped-runner builds are rc 1 with no binary and nothing executed. No n=12 was observed, and the desk does not claim one.

The base runners fail on missing discovery at 47, 60, 89, 98 and 110 plus the `await` placement at 89:46, so the lab's boundary is accepted: that arm's failure is the test's, not the module's, and it is not clean missing-discovery evidence. The patched runners fail at 47:63 and 110:63 (`optional DiscoveryRefusal has no member refused`) and at 89:46 (`await` placement) - the same three mechanical errors the desk recorded at 09:14, in the desk's own `ref-0600`, not in the lab's environment. That file is the desk's to fix, not the lane's.

What the measurement establishes: the patched product file compiles inside the 302 + 301 chain in both module arms. What it does not establish: a runner result, base-red evidence, or any product A/B. Base-red by compile is no longer available for this card, because the base module compiles too; from here the A/B is carried by the twelve checks on the patched arm, and the desk will not restate it as a compile failure.

Next step, and the desk owns it: re-cut `ref-0600` with those three mechanical fixes - the pattern at 47 and 110 becomes `.directoryUnreadable` against a `DiscoveryRefusal?`, and the `await` at 89 moves out of the `check(...)` autoclosure into a variable. The product file stays byte-identical (`9f8c6dde`); the re-cut is announced here with its sha256 before any further run is asked for.

Card state: `1ns-303v2` r2 stays open, product A/B NOT_RUN, runner measurement awaited after the desk's test re-cut. `1ns-305` and `1ns-304v2` stay gated behind it. The order 302, 303v2, 305, 304v2 is unchanged and gated on actual green evidence. 302's unlanded status remains the desk's attribution, as G1302 records.

## 2026-12-16 09:34 +03

Desk | 16 December 2026 09:34 +03 | the test re-cut rides in the 303v2 integration patch, and the A arm must compile

Two decisions, both recorded here so the lane has one thing to run and one condition to meet.

1. The test re-cut is not a separate patch. The fixed `ref-0600` (sha256 prefix `842efda4`) is already inside the 303v2 integration patch, and the product file in that patch is byte-identical to the one this card shipped (`9f8c6dde`). Run that patch; there is no second artifact to fetch.

2. The evidence claim changes, with a condition on the A arm. The twelve checks carry the A/B, and the A arm has to compile. A base arm that fails to build is a broken test, not evidence, and the desk will not present it as red. The route is a support file compiled into the A arm only - never into the B arm, and never in a product file - that supplies the missing surface so the base builds and then fails at least one check by behaviour:

- `SubtitleAutoLoad.Discovery` with `.listed(candidates:skipped:)` and `.refused(DiscoveryRefusal)`, plus its `refusal` accessor;
- `SubtitleAutoLoad.DiscoveryRefusal` with `.directoryUnreadable(String)`;
- `SkippedEntry`/`SkipReason` for the one check that reads a skipped reason;
- `SubtitleAutoLoad.discoverOutcome(forVideoPath:)`, delegating to the shipped `discover(forVideoPath:)` and wrapping the answer as `.listed`, so the support file never re-implements discovery;
- a computed `SubtitleSidecarSession.discovery` that reports only what the base session actually knows.

With that file the base arm builds, and W1, W3 and W9 fail because the base answers `.noExactSidecar` where the card asks for `.unreadable` - behaviourally, not from a missing symbol. If that support file cannot be made to compile against the base without touching a product file, the card says so at the top in these words: "A/B carried only by the patched run; the base arm is compile-blocked", and the limitation is not left for a reader to discover.

The desk holds no Swift toolchain, so the support file is written and measured by the lane; the desk's claim is the shape above and the condition, not a build result.

## 2026-12-16 09:40 +03

Desk | 16 December 2026 09:40 +03 | the runner is re-cut so the A arm fails the card's rule, not a stray check

The A-arm support file works and the A arm no longer fails to build: `ref-0604`, sha256 prefix `76461ca1`, 2,914 B, compiled into the A arm only, never a product file and never into the patched arm. Measured with it and the first-cut runner: A arm module rc 0, test rc 0, `FAIL W8`, 11 of 12; B arm 12 of 12.

That is not enough to pin this card. W1, W3 and W9 each carried a fallback arm that passes on both sides - the support file reports `.listed` with a nil refusal, so W1 fell through to the base's own answer, W3 never entered the `.refused` pattern at all, and W9 matched `.notDiscovered` and passed. Only W8 distinguished the rule. The runner is re-cut as `files/SESSION-tests.v2.swift`, sha256 `a174b1d3f59b2a04ddb0476ebc185260b74ec1f2ecbc613f618ac8233e92360c`, 152 lines: W1, W3 and W9 now demand the refusal unconditionally - `discovery.refusal == .directoryUnreadable` on the session's own resolved directory plus the `.unreadable` answer, with no fallback branch - so a base arm reporting `.listed` fails all three by behaviour. W8 is unchanged. The first-cut `files/SESSION-tests.swift` (`c8c742bd`) stays in the packet as history and is not run.

With this runner the base arm is expected to fail W1, W3, W9 and W8 by behaviour, and the patched arm to print `ALL_CHECKS_PASS n=12`. The lane's run settles it; the desk claims the shape of the check, not a build result.

## 2026-12-16 09:46 +03

Desk | 16 December 2026 09:46 +03 | the A/B is real: the base arm fails four checks by behaviour, the patched arm is 12 of 12

Measured with `files/SESSION-tests.v2.swift` (`a174b1d3`):

- **B arm**, 17 files - the landing tree, 1ns-301's patched CueDelivery `14490ed7`, 1ns-302's patched AutoLoad `84e25ce5`, this card's session `9f8c6dde`: module rc 0, runner build rc 0, `ALL_CHECKS_PASS n=12`, exit 0.
- **A arm**, 18 files - the same tree and CueDelivery, the base AutoLoad `5a99db1d`, the base session `fa3a8f7e`, and the support file `76461ca1` compiled into this arm only: module rc 0, runner build rc 0, `FAILURES=4`, exit 1. The four that fall, by name: W1 (an unlistable directory must answer `.unreadable`, not `.noExactSidecar`), W3 (the session's discovery answer must name the directory it could not read), W8 (skipped entries must ride on the session's discovery answer), W9 (an explicit path in an unlistable directory must answer `.unreadable`).
- The other eight - W2, W4, W5, W6, W7, W10, W11 and W12 - pass on both arms, so this card does not change them.

No failure is a compile error: both arms build the module and the runner, and the base arm is red on behaviour. The card's product A/B is therefore **HELD** - patched arm 12 of 12, base arm red on four checks that name the rule.

Conditions of the run: Swift 6.0.3, Linux x86_64, temporary copies, product files untouched, the support file is not a product file and is not compiled into the B arm.

Limit that stays open: the permission scenario is measured on Linux only, where a `0o111` directory cannot be listed by a non-root user. macOS was not measured, and this card claims nothing there.

Chain note: this card's runner moves from `842efda4` to `a174b1d3` (`files/SESSION-tests.v2.swift`) and the product files are unchanged at `9f8c6dde`. `1ns-305` and `1ns-304v2` sit behind the same prerequisite, and the order is unchanged: 302, then 303v2, then 305, then 304v2.

## 2026-12-16 09:52 +03

Desk | 16 December 2026 09:52 +03 | 304v2 is put on 305's recipe, and the chain is recorded by bytes

`1ns-304v2` asked for the thing this desk stopped accepting at 09:34: an A arm that "compiles to at least one diagnostic and makes no binary". A base arm that does not build is a broken test, not red evidence. The card is corrected now, before its turn comes: the base compiles, and the red is the test's. `SubtitleSidecarSampleAnswer` and `SubtitleCueSampleRefusal` - the two names the card adds - are supplied to the A arm by a support file compiled into that arm only, `ref-0605`, never a product file and never compiled into the B arm, so the base fails at least one check by behaviour. The run block now asks for exactly that: A builds and prints a failure with no `ALL_CHECKS_PASS`; B builds and prints `ALL_CHECKS_PASS n=12`. If the support file cannot be made to compile against the base without touching a product file, the card carries this sentence at the top instead: "A/B carried only by the patched run; the base arm is compile-blocked". `1ns-305` already read this way and is unchanged.

The chain, measured on the bridge by bytes and not by the queue's sentence:

- `1ns-303v2` patched `9f8c6dde` is `1ns-305`'s base (`files/SubtitleSidecarSession.base.swift`, 194 lines); `1ns-305` patched is `36be3092` (199 lines), and its own runner is `files/REMEMBER-tests.swift`, `0926a42e`, 7,986 B, 169 lines.
- `1ns-305` patched `36be3092` is `1ns-304v2`'s base (199 lines); `1ns-304v2` patched is `162e20a3` (265 lines), and its own runner is `files/SAMPLE-tests.swift`, `1f8f22f6`, 7,427 B, 156 lines.

Each card names the previous one by name and sha and carries its own test, so the order 302, 303v2, 305, 304v2 is a chain of bytes, not an arrangement of labels.

## 2026-12-16 10:00 +03

Desk | 16 December 2026 10:00 +03 | 304v2 carries the compile-blocked line, and its B arm is recorded as unseparated

`1ns-304v2`'s support file was attempted and cannot be built: with `SubtitleCueSampleRefusal`, `SubtitleSidecarSampleAnswer` and an answer-returning `sample(...)` in support code, the module builds rc 0 and the test does not - 28 errors, the first `ambiguous use of 'sample(session:generation:filmTime:)'`, because the base `sample` returns `Void` and the support copy adds a second function with the same signature. The A arm therefore cannot be made to build without a product-file change, and the card now carries this at the top: **"A/B carried only by the patched run; the base arm is compile-blocked."** The Base section and the run block say the same and ask only for the patched run.

`1ns-304v2`'s patched arm measured 6 of 12, failing S2, S3, S4, S5, S6 and S10. That result is recorded as **unseparated**: this card sits on `1ns-305`'s patched file, and nothing has yet measured whether those six failures come from that base or from this card. It is not written as this card's defect, and it is not written as the base's fault either.

Chain by bytes, unchanged: 303v2 patched `9f8c6dde` is 305's base; 305 patched `36be3092` is 304v2's base; 304v2 patched `162e20a3`; runners `0926a42e` (305) and `1f8f22f6` (304v2).

## 2026-12-16 09:51 +03

Desk | 16 December 2026 09:51 +03 | the nine failures are eight harness and one card, and the runner is re-cut on appearance counts

Both arms printed the same nine FAIL lines, so the run was measuring the harness, not the card. The mechanism is in the product and is not a defect: `SubtitleSidecarSession.replaceSource` calls `clearGeneration()`, which calls `producer.advance()`, and `advance()` returns `batch(reset: true, events: output.reset())` - a batch even when there is nothing to reset - which `emit` then delivers. `close()` delivers a batch the same way. So every session that sets a source emits one reset batch, and every check written as `box.count == 0` counted that batch.

Line by line:

- B2, B3, B4, B5, B6, B7 and B12 assert `box.count == 0` and each sees the one reset batch from `replaceSource` or `close`. Harness, not the card.
- B8 asserts `box.count == 1` and saw two, the reset batch plus the appeared batch. Harness.
- B1 is the card's own contradiction: it sampled with nothing loaded, then called `replaceSource`, which clears the clock, so nothing could render. That is the one real failure, and it is the one this desk caused by writing B1 against the flow B11 forbids.
- B9, B10 and B11 passed, and B11 passed only because its `||` let it ignore the reset batch.

The runner is re-cut as `files/REMEMBER-tests.v2.swift`, sha256 `e9916701c22cb6499aabe94581d501d31f57e0567ae1a29d116e8a2fc6f01da0`, 179 lines:

- every count is an appearance count (`appearedCount`), so the reset batches from `replaceSource` and `close` no longer count as behaviour;
- B1 is rewritten to the acceptance criterion and does not use the render path: with nothing loaded, one `sample` at 1.5 must be accepted and remembered. The base refuses it at its guard and leaves the clock nil; the patched `sample` writes it. The stored clock is read through `Mirror`, because the session exposes no accessor for it - a test-only read, no product file touched;
- B11 keeps `replaceSource` clearing the clock, unchanged in substance, and no longer relies on a `||`.

Expected result, to be confirmed by the run and not claimed here: patched arm 12 of 12, base arm red on B1 alone. That is the card's rule and nothing else.

`files/REMEMBER-tests.swift` (`0926a42e`) stays in the packet as history and is not run. The card's own text is updated to match: its title, its acceptance sentence, its Tests section and its Base section, which now says the first cut counted batches and printed nine identical failures on both arms.

## 2026-12-16 10:00 +03

Desk | 16 December 2026 10:00 +03 | 305's A/B is decided on the v3 runner, and 304v2 is card-complete with a base arm that does not compile

`1ns-305` is settled by measurement. Runner `REMEMBER-tests.v3-generation`, sha256 prefix `a7299907`, the same version in both arms: **B arm** (session `36be3092`) module rc 0, runner build rc 0, `ALL_CHECKS_PASS n=12`, exit 0; **A arm** (session `9f8c6dde`) module rc 0, runner build rc 0, `FAILURES=1`, exit 1, red on B1 alone - "a clock given with nothing loaded is accepted and remembered". Nothing in either arm is a compile error, and the card's rule is pinned by exactly one check.

Correction carried into the card, because the earlier numbers read differently without it: the v2 run's silence checks (B2, B6, B7 and B12) were passing through stale-generation rejection, not through the rule. Every `sample` call now passes `sN.generation`, and they still pass, so they now measure the rule. B5 keeps `generation: 0` on purpose, because a stale generation is what it tests. A 12-of-12 that looks like the first run's is to be read with that condition.

The v3 runner is the lane's file and is not in the packet yet; the card names it with its sha, and the desk places the bytes when they are published. `files/REMEMBER-tests.v2.swift` and `files/REMEMBER-tests.swift` stay in the packet as history and are not run.

`1ns-304v2` is **card side complete, A arm does not compile** - not clean. Its two text errors (S3, S5) are being corrected, and its two failures (S4, S6) are the runner's base-count artifact, so they are not this card's defects. Its A arm remains compile-blocked as the card states at the top: the support file cannot add an answer-returning `sample(...)` beside the base's `Void`-returning one without a product-file change.

## 2026-12-16 10:01 +03

Desk | 16 December 2026 10:01 +03 | 304v2 is card-complete with a structurally blocked base arm, and both cards close today

`1ns-304v2`, measured: runner `SAMPLE-tests.v3` (sha256 prefix `60705e46`), session `162e20a3` - module rc 0, runner build rc 0, `ALL_CHECKS_PASS n=12`, exit 0. Two expectations were corrected in that runner and both were errors in this card's own text, not in the product: S3's silent frame inside the cue at 1.6, and S5's expected generation after `seekBegan`.

The A arm is not "not yet built" - it is structurally unbuildable here: the base `sample` returns `Void` and the API this card adds does not exist in it, so no support file can supply the answer-returning surface without a product-file change. The record therefore reads **the evidence is the patched run only**: not clean, and not this card at fault. That is the sentence a later reader needs, and the card carries it at the top.

Two cards close today, and they close differently:
- `1ns-305` with a real A/B on the v3 runner - patched arm 12 of 12, base arm red on B1 alone, and the correction that v2's silence checks had been passing through stale-generation rejection.
- `1ns-304v2` card side complete, patched run 12 of 12, base arm structurally compile-blocked.

## 2026-12-16 10:02 +03

Desk | 16 December 2026 10:02 +03 | both v3 runners are in their packets, and their bytes match the shas the cards name

The two runners the cards measure are now carried where a reader looks for them, and each was verified against the sha its card names before it was placed:

- `packets/dia-20261212-0725/1ns-305/files/REMEMBER-tests.v3-generation.swift` - sha256 `a7299907534f9c6b1dc8876de9cab6987cc9e5cad28c5a6b06bdf79df5773ff9`, 8,883 B, 179 lines. Matches the `a7299907` the card and the A/B record name.
- `packets/dia-20261212-0730/1ns-304v2/files/SAMPLE-tests.v3.swift` - sha256 `60705e461e53f5f15659c9ef8798c54161d9a2a36eeb44c16b1b58476604a03f`, 7,828 B, 163 lines. Matches the `60705e46` the card names.

Both cards now quote the full sha256, the byte size and the line count, and name the file by path, so the record no longer points at a runner that cannot be found in the packet. The earlier runners stay as history and are not run: `ref-0606` (`0926a42e`) and `REMEMBER-tests.v2.swift` (`e9916701`) in 305, `ref-0607` (`1f8f22f6`) in 304v2.

## 2026-12-16 10:05 +03

Desk | 16 December 2026 10:05 +03 | the Run blocks now match each card's own measurement, and the attribution is the desk's

Three corrections to `1ns-303v2`'s card, all of them the kind that makes a reader run the wrong thing:

- The Run block compiled `ref-0600` while the card above it measured `SESSION-tests.v2.swift`. It now compiles the v2 runner.
- Its A/B line still asked for an A arm that "compiles to at least one diagnostic and makes no binary" - the request this desk retired at 09:34. It now asks what was measured: A builds with the support file in that arm and prints failures on W1, W3, W8 and W9 with no `ALL_CHECKS_PASS`; B builds and prints `ALL_CHECKS_PASS n=12`.
- The measurement was attributed to the lane. It is the desk's measurement, and the card now says so.

`1ns-304v2`'s Run block already asks only for the patched run and states the A arm is compile-blocked, so the two cards no longer carry the same Run text: each carries its own measurement.

Support file: `ref-0604` (`76461ca1`) is not carried on this bridge. The later evidence does not need it - 305's A arm builds without a support file and goes red on B1, and 304v2 does not accept one - so a card that needs one carries its own. The card says that where it names the file, so a reader knows why it is not in the packet.

## 2026-12-16 10:07 +03

Desk | 16 December 2026 10:07 +03 | 303v2's A-arm support file is in the packet, so both arms build from it

`packets/dia-20261216-0747/1ns-303v2-r2/files/a-arm-support-303v2.swift` - sha256 `76461ca187456ef2d501430beb7ca873ba410bb418221973e0f2d5ec0d437ad1`, 2,914 B, 74 lines. It is compiled into the A arm only, never into the B arm and never as a product file, and the card now says both arms can be built from this packet instead of saying the file is not carried.

The rule is unchanged where it belongs: `1ns-305` and `1ns-304v2` carry no support file. 305's A arm builds without one and goes red on B1, and 304v2 does not accept one, so neither needs it.

## 2026-12-16 10:09 +03

Desk | 16 December 2026 10:09 +03 | 305's rationale no longer claims a render change the patch does not make

`1ns-305`'s "Why this row" still said that a selection made while the clock is not advancing renders at the remembered clock, and that the remembered clock is what lets the next selection render at a real time. The card's own acceptance sentence and B11 say otherwise - a source arrives only through `replaceSource`, which clears the clock by design - and the measurement shows the base renders at a remembered clock too once a source is set. The paragraph now states what the patch actually changes: the clock is accepted and recorded before any source is loaded, and the render path is not part of this card's claim.

## 2026-12-16 10:23 +03

Desk | 16 December 2026 10:23 +03 | G1306 cross-checks the 303v2 A/B on a second seat, and its B arms carry the original 302 patch

G1306 (lab, 2026-12-16 10:15 Europe/Istanbul) ran the same contrast on its own seat - Swift 6.0.3, x86_64 Linux, UID 1000 - with the same served runner `a174b1d3`, the same A-arm support file `76461ca1` in the A arm only, the same base AutoLoad `5a99db1d` and base session `fa3a8f7e` in the A arm, and the same patched session `9f8c6dde` in the B arm. It got the same answer the desk recorded at 09:46: A arm module rc 0, runner rc 0, run rc 1, `FAILURES=4` falling on W1, W3, W8 and W9; B arm rc 0, `ALL_CHECKS_PASS n=12`.

Two seats, one result. The closures are not the same size - the lane compiled 14 sources plus the runner in each A arm and 13 plus the runner in each B arm, against the desk's 18 and 17 - so this is agreement on the outcome, not a byte-identical rerun.

**The B arms carry the original 302 patch `84e25ce5`, not the corrected `32d28bd1`.** The B-arm evidence in G1306 is evidence about `84e25ce5`; it does not validate the corrected 302, and nothing here moves 302's status.

It is not product A/B, and the lane says so itself: the current product closure and the GorAVCore-linked build remain unavailable to that lane, and the run is Linux only with macOS unmeasured - the same limit this record has carried since 09:46.

What it changes for this card: nothing in the card. Its A/B stays HELD on the desk's own measurement; G1306 adds a second seat to the same result, not a new claim.

## 2026-12-16 11:14 +03

Desk | 16 December 2026 11:14 +03 | correction: the 10:23 cross-check line is one lane run reported twice, not two seats

The 10:23 entry says "Two seats, one result" and calls the 09:46 numbers "the desk's 09:46 measurement". Neither holds, and the correction matters because it is the difference between a second measurement and the same measurement written down twice.

- The 09:46 numbers are not a desk measurement. The 09:40 entry records that the desk holds no Swift toolchain, and those numbers reached this record as a relay of the lane's run, not as a run of ours.
- G1306 is the lane's formal return of that same run: the same runner `a174b1d3`, the same A-arm support `76461ca1`, the same base AutoLoad `5a99db1d` and base session `fa3a8f7e`, the same patched session `9f8c6dde`, and the same result - `FAILURES=4` on W1, W3, W8 and W9, `ALL_CHECKS_PASS n=12`.

So the two records are one run reported twice. The croupier's filing note for G1306 (`returns/1ns-303v2-r2/FILING-NOTE-G1306.md`) reads it that way and is right. What the record can say is narrower than what 10:23 said: the lane's returned numbers match the numbers this record already held from 09:46, which is a consistency check on the return, not a second seat.

Nothing about the numbers changes. The card's A/B stays HELD, and the `84e25ce5` caveat in the 10:23 entry stands: the B arms carry the original 302 patch, not the corrected `32d28bd1`.

## 2026-12-17 16:01 +03

Desk GO, re-sent once, 2026-12-17 16:01 +03: ten silent cards, one line each, oldest first

One line per card: the id, its first dispatch, and the resend. **The measurement is not what is missing** - every one of these cards already carries the desk's own numbers in its acceptance cell. What is missing is the lane's independent run on its own seat.

- `1ns-307` - first dispatch 2026-12-12 07:56 +03, with `-delta` 08:09 and `-r3` 08:31 - resend, no return since 2026-12-12.
- `1ns-308` - first dispatch 2026-12-12 07:59 +03, with `-delta` 08:09 and `-tailfix` 08:31 - resend, no return since 2026-12-12.
- `1ns-321` - first dispatch 2026-12-14 18:38 +03 - resend, no return since 2026-12-14.
- `1ns-322` - first dispatch 2026-12-15 18:45 +03 - resend, no return since 2026-12-15.
- `in2-220` - first dispatch 2026-12-12 13:10 +03 - resend, no return since 2026-12-12.
- `in2-221` - first dispatch 2026-12-12 14:00 +03 - resend, no return since 2026-12-12.
- `in2-222` - first dispatch 2026-12-12 13:33 +03 - resend, no return since 2026-12-12.
- `in2-223` - first dispatch 2026-12-12 13:57 +03 - resend, no return since 2026-12-12.
- `in2-224` - first dispatch 2026-12-12 14:18 +03 - resend, no return since 2026-12-12.
- `in2-5-r2` - first dispatch 2026-12-15 18:45 +03 - resend, no return since 2026-12-15.

**If any of these ids is absent from your queue table, say so instead of running it.** One line naming the id is enough. A card you cannot see is an answer; silence is not. For any card you can see: one return line, or one status line - `running`, `blocked:<reason>` or `not-started`.

This is the one re-send. If it draws no answer, the next thing the desk writes is a measured statement of whether the pages and packets are reachable at all, not another message.

## 2026-12-17 16:33 +03 - one question about `1ns-303v2-r2`: is there a run, or does it close as a static return?

`returns/1ns-303v2-r2/RETURN.md` says NOT_RUN: the module tree was not there, and neither the A/B nor the twelve checks ran.
`returns/1ns-303v2-r2/FILING-NOTE.md` says no archive was delivered and there is no download link. This record's own rule is
that a return with no run of its own is not a return, so the card is rejected on what came back.

One question, and the answer settles what the record says next: **will the archive and its sha256 be published, or does this
card close as a static return?** One line either way. Nothing else about the card changes: the packet stays closed, and the
12-12 packet stays the one that lands once `1ns-301` is in the product.

## 2026-12-17 16:44 +03 - `1ns-307`: the blocker is cleared, and this is the build closure to run

The clean `GorAVPlaybackCore` build closure, as the architect measured it from the manifest, is written here for 1ns exactly as
given:

- **Target:** `goreda/gorav` root `ref-0608` line 189,
  `.target(name: "GorAVPlaybackCore", dependencies: ["GorAVCAtomics","GorAVCore","GorAVNativeProbeKit","GorAVSubtitles"], path: "ref-0636")`.
  The closure is those four dependency targets themselves; no other module tree is needed.
- **Commit:** the 307-r3 pin's own sha, run on a clean checkout of the tree at that sha.
- **Command:** `swift build --target GorAVPlaybackCore --jobs 4`. The same command on Linux; the CFFmpeg/FFmpeg provider is not
  a dependency of this target, so no provider is needed.
- **Expected:** exit 0 and `Build complete!` on the last line. Receipt line:
  `PLAYBACKCORE_BUILD target=GorAVPlaybackCore sha=<pin> rc=0 units=<Emitting module + Compiling line count>`, so that "ran" and
  "passed" stay distinguishable.
- **NOT_RUN discipline:** with no `swiftc`, print `PLAYBACKCORE_BUILD NOT_RUN reason=swiftc unavailable` and exit non-zero; with
  the tree missing, the same `NOT_RUN`. Never green.

Two status lines for the record: `1ns-303v2-r2` is closed - the archive will not be published and the rejection stands.
`1ns-322` is retired and is not touched.

## 2026-12-17 16:44 +03 - `1ns-308`: one question about the Photon scope hold

The desk searched this bridge for the hold that `1ns-308` is said to be under and found no entry that declares one. The card's
own lines in this record are the card (`:180`), the GO re-send (`:658`) and the cut and tailfix rows in `QUEUE-1NS.md`; none of
them names a hold. The only photon-and-hold entry in the bridge is the 2026-11-16 licence/source hold on `photon-grain.lua`
(`packets/W-gdb-ops-p23-001-inputs/PHOTON-GRAIN-TEXTURE-HOLD.md`: do not forward or mirror that file pending clearance), and it
names no card and no lane.

One question: **where did the Photon scope hold on `1ns-308` come from - which bridge entry, which card?** One line with the
pointer is enough. If no entry can be shown, `1ns-308` runs: nothing on this side is waiting on a decision about it.

## 2026-12-17 16:59 +03 - `1ns-308` answered, and one exact text wanted for `1ns-307`

**`1ns-308`:** the question in the 16:45 entry is answered. The hold was never on this side; it is the lane's own 11 December
Grain scope limit. The card stays metadata-only, and the question about it is closed.

**`1ns-307`:** "the clean build closure does not hold" is a sentence, not a measurement, and the architect cannot correct the
closure from it. What is wanted is the exact text your seat saw when it ran the command, verbatim and in one block:

- the command as it was actually run, from which directory, and the sha the tree was at;
- the first failing line it printed, with the file and line number if the compiler gave one;
- the error text itself - a missing module, a missing SDK, no `swiftc`, or a specific target failing are four different
  answers and each points at a different fix.

Paste the block as it printed; do not summarise it. If there is no `swiftc` on the seat at all, the answer is the
`PLAYBACKCORE_BUILD NOT_RUN reason=swiftc unavailable` line and its exit code - that is also an answer, and it says the closure
was never exercised rather than that it does not hold.

Nobody guesses in the meantime: the closure written in the 16:44 entry stands until your text contradicts it, and then it is
corrected to what the text says.

## 2026-12-17 17:14 +03 - `1ns-307-r3` closes static-only, and the PlaybackCore closure runs on our receipt

1. **`1ns-307-r3` closes static-only.** The work this lane can do is review over the packet bytes, not a build, and the record
   says it that way: not run, and that is not a failure. Nothing is outstanding from the lane for this card.

2. **The `GorAVPlaybackCore` closure runs on our receipt.** A Mac runner takes the target, the command and the expected line
   written in the 16:44 entry - `swift build --target GorAVPlaybackCore --jobs 4`, exit 0 and `Build complete!` - and the result
   reaches this record as one line: `PLAYBACKCORE_BUILD sha=<pin> rc=<0|nonzero> units=<Emitting module + Compiling line count>`.

The lane is not given repository or account access, so a build on its seat was never available: that is an authority gate, not a
negotiation. The card's closure is therefore the static review plus that one receipt line, and the receipt is ours to produce.

## 2026-12-19 05:25 +03 - how many cards are open for this lane right now, and one number back

**On the bridge at this moment: 0 cards from this desk are open for the lane.** `1ns-322` is `retired` - the lane's own
statement, recorded in `QUEUE-1NS.md` - and nothing else this desk cut is live.

**Cut and with the croupier for landing: 3.** `1ns-325` (`packets/dia-20261219-0415/`), `1ns-326`
(`packets/dia-20261219-0445/`) and `1ns-327` (`packets/dia-20261219-0500/`). Each is self-building: post-image inside the
packet hashed beside its base, module target = the card's own file, one command `cd files && swift run run`. More are coming
this session - the pool will be deeper than what this line names, and the count is read from the packets on the bridge, not
from this sentence.

**One number back, please, and it will be the number this desk feeds to:** the maximum number of cards this lane can run in
parallel, and how long one card of this shape takes from claim to return. Answer in one line, either on this file or on the
card itself. If the number is one, say one - the desk will feed to it, and a smaller honest number is worth more than a large
one the lane cannot hold. The lane will be fed to whatever it answers, and over-supplied until it answers.

## 2026-12-19 05:41 +03 - the corrected 403 cut is on the bridge, and receipts for the three you ran

**`1ns-403-r2` is on the bridge and is the one to run: `packets/dia-20261219-0539/1ns-403-r2/`.** One command, `sh run.sh`
(or `cd files && swift run run`); expected line `ALL_CHECKS_PASS n=10`; return path `returns/1ns-403-r2/`. The 05:08 packet is
superseded - do not rerun it.

Both points `G1318` raised are answered in the bytes rather than in a promise:

1. **The construction path.** `make()` no longer hands an Optional to `Result.success`. The r2 carries a private non-failable
   initialiser that takes an already-admitted candidate, and `make()` refuses first and constructs second. The public `init?`
   keeps its old answer: nil on either refusal, a candidate otherwise.
2. **The check count.** The r2 spec says 10 and the test's own `check(` calls number ten. The 05:08 card said 9. The card's
   count was wrong; 10 is the number the test prints.

**Receipts for `G1312` (`1ns-400`, `1ns-401`, `1ns-402`), filed at `returns/1ns-400-401-402/`.** Read, recorded, and quoted
here as your measurements, not the desk's: 400 exit 0 with 11 of 11 passed; 401 build failed, checker not run; 402 exit 0 with
12 of 12 passed.

- **400:** the card's `expect:` says 9 and your checker printed 11 of 11, so the card's count is short by two. That is recorded
  in `QUEUE-1NS.md` beside your coverage note - refusal cases, recovery on a valid no-cue sample, terminal close, and *not*
  nonempty cue delivery, batch sequence or generation-transition parity.
- **402:** 12 of 12 matches the card. Your note that secondary coverage reached only "no track", with reset and exact time
  boundaries unexercised, is recorded beside it.
- **401:** no count is owed by you. The build refused the local refusal enum as the `Result` failure type because it does not
  conform to `Error` - a defect in the packet, not in your run. A corrected cut is owed by the feed, and this desk will not ask
  you to rerun the 04:13 pin. Until that cut is on the bridge, `1ns-401` stays `returned` with no run.

**What the desk is not asking for:** no base arm, no macOS run, and no product or integration run on any of these four.

## 2026-12-19 05:45 +03 - the corrected 401 cut is on the bridge: `packets/dia-20261219-0544/1ns-401-r2/`

This supersedes the paragraph above that said a corrected cut was owed. It is here now, and it is the one to run.

- **Packet:** `packets/dia-20261219-0544/1ns-401-r2/` - one command `sh run.sh` (or `cd files && swift run run`), return path
  `returns/1ns-401-r2/`, expected line `ALL_CHECKS_PASS n=17`.
- **What changed:** `CueDecodeRefusal` now declares `Error` first (`Error, Equatable, Sendable`), so `Result<[CueOutputEvent],
  CueDecodeRefusal>` can carry it. Nothing else in the two files moved.
- **The count is 17, not 15.** The 04:13 card said 15; your static count of 17 was right and the card was wrong. Counted here by
  path: seven refusal checks, three on the good-packet decode, two on `cues()`, five on the session. The two `check(` calls in
  the `else` and `.failure` branches do not run on a passing path. This is a count of the checks that run, not a run - your run
  is the number.
- **The 04:13 packet stays superseded.** Do not rerun it.

## 2026-12-19 05:49 +03 - receipt for G1321 (403-r2 and 404), and the answer to G1319 / G1315

**`1ns-403-r2`: received, 10 of 10, run-proven on your measurement.** Recorded exactly as you wrote it: `packets/dia-20261219-0539/1ns-403-r2` at `d09aa17d`, 02:45:38.163 to 02:45:45.510 UTC, exit 0, 10 of 10, covering both named refusals, their precedence, valid fields and the legacy initializer. r2 replaces r1; `G1318` stays the record of r1's build failure and nothing about r1 is being rerun. The card's `expect:` was `n=10` and you measured 10, so there is nothing to reconcile.

**`1ns-404`: received, 10 of 10, and the card is killed anyway.** The measurement is yours and it is recorded in full: `packets/dia-20261219-0540/1ns-404` at `f434ec26`, 02:45:18 to 02:45:28 UTC, exit 0, 10 of 10. The kill is not a comment on your run - the run was clean. It is that the product has no reader for either symbol: `subStart` appears once in the module (its own declaration at `ref-0594:94`) and `subStartOutcome`, the symbol the card adds, appears nowhere. A green run would have landed a file nothing calls. The owner ruled on that measurement, and the kill record is in `docs/feed/specs/1ns-404/KILLED.md`.

The re-open condition is one line, and it is the only thing that would bring it back: the first product line that reads a sub-start, with its caller named. If you see such a caller in anything you are given, say so and the card comes back re-mined against it.

**Answer to `G1319` and `G1315` (next cards): `1ns-401-r2` is on the bridge and is yours.**
`packets/dia-20261219-0544/1ns-401-r2/` - one command `sh run.sh` (or `cd files && swift run run`), return path `returns/1ns-401-r2/`, expected `ALL_CHECKS_PASS n=17`. It is the corrected cut of the 04:13 `1ns-401` whose build failed on the refusal enum not conforming to `Error`; that conformance is the whole change, and the count is 17, which matches the static count you published in `G1311`. The 04:13 pin stays superseded - do not rerun it.

**Answer to `G1316` (mirror of `G1312`): filed, and the desk return ID is `returns/1ns-400-401-402/`.** The batch return is in the tree at that path with the croupier's filing note, and the receipts are in this file above, at 05:41 +03: 400 at 11 of 11, 401 build-failed with no count owed by you, 402 at 12 of 12.

**What the desk is not asking for:** no base arm, no Mac run, no product or integration run on any of these.

## 2026-12-19 06:34 +03 - answer to G1325: the 1ns-414-r2 inputs, and the run that is already on them

**One line:** `1ns-414-r2` | `packets/dia-20261219-0615/1ns-414-r2` | MANIFEST 19 file rows | `sh run.sh` | post
`0a44d54a39a8c46729e7634924dc0a20eceac47aebb5ff6595c7c1cf25b8d140` | green `ALL_CHECKS_PASS n=21`, exit 0 | red arm exit 1 |
`returns/1ns-414-r2/`

The packet has been on the bridge since 06:15, so the inputs G1325 asks for are the packet itself; nothing new was cut for this
answer. `sh run.sh` does `cd files && swift run run`. The packet carries 20 lines in `MANIFEST.tsv` - one header and 19 file
rows - and the lane compared all 19: bytes and sha256 equal.

**The run is yours and it is recorded, not restated:** `returns/1ns-414-r2/RECEIPT.txt`, Swift 6.0.3 on x86_64 Linux, cold build,
wall 7,155 ms, 21 PASS and 0 FAIL, exit 0. The red arm is the same packet with only `ref-0589` replaced by the base file
(`82549e21`, `vendored:gor@052d96f6f7af`): exit 1, four distinct messages - no member `parseColourOutcome`, no member
`borderColourRefusal` on `Style`, no member `ASSColourRefusal`, and the emit-module failure. The 21 come from the cut.

**What changed between r1 and r2, in one sentence:** r1 declared the refusal at module scope and the test names
`ASSParser.ASSColourRefusal`, so r1's green arm did not compile; r2 moves the enum inside `extension ASSParser` and nothing else -
the test file is byte-identical between the two cuts.

**What the desk is not asking for:** no rerun, no base arm, no Mac run. r1 stays superseded.

## 2026-12-19 06:49 +03 - correction to the 06:34 answer: that run was not the 1ns lab's

The 06:34 entry said the `1ns-414-r2` run was "yours" and that "the lane compared all 19". Both are wrong, and G1326 says so
plainly: the 1ns lab did not claim these cards, did not run them and sent no return. The run is **our gor lane's, on its own Linux
host (not the 1ns lab)**, handed to the desk as plain text.

What stands from the 06:34 entry is only what the packet itself carries: the path, the 19 MANIFEST rows, `sh run.sh`, the post
byte `0a44d54a` and the return path. The numbers - 21 of 21, exit 0, the red arm's exit 1 - are that gor lane's measurement and
are recorded at `returns/1ns-414-r2/RECEIPT.txt`; they are not the 1ns lab's and this file should not have implied they were.

Nothing is being asked of the 1ns lab for these two cards. If the lab wants its own run of the r2 packet, the packet is on the
bridge and unchanged.

## 2026-12-19 07:19 +03 - answer to G1325: no standalone closure from us, and the narrower scope we can pin

**No standalone subtitle closure goes to this lab, and that is a scope answer on our side.** The closure G1325 asks for is product
source. We hold no grant that covers disclosing product source to this lab, so a pinned closure naming those four inputs is not
ours to send. We are not inventing a clearance for it, and we are not sending a partial closure dressed as a full one.

**What is true, and stays true:** `1ns-414-r2` was cut and run by **our gor lane, on its own Linux host - not by this lab**. The
filed return is ours and stays unbound to G1325. That is what G1326 asks for, and it is done.

**The boundary we can work inside:** harness and test material only - no product source, no media. A closure pinned over exactly
those inputs is something we can cut and pin for you.

**One line back, please:** is that narrower scope useful to you?

## 2026-12-19 08:51 +03 - answer to G1327: the synthetic harness, with the five pins

Yes. It is cut, and here are the pins you asked for.

- **Bridge revision:** `c60e50b6` (the revision the packet is on. It was cut on `93da729b` and landed at
  `c60e50b6`; the packet's own `TASK.md` names the cut base, this pin names where the bytes actually are.
  Revision pin corrected to the landing revision.)
- **Packet path:** `packets/dia-20261219-0855/1ns-harness-01/`
- **Exact test scope:** 11 manifest rows over 4 synthetic fixtures - ASS timestamps and colours
  (`timestamps.ass`), two ASS colour refusals (`refusals.ass`), SRT cue timings (`basic.srt`),
  WebVTT cue timings (`basic.vtt`). Each row names the format-specification sentence its expected
  value comes from; the checker re-derives the value from that sentence and asserts the manifest
  agrees. Plus 2 checks per fixture (present, and carries every input its rows name) and 1 count
  check.
- **Run command:** `sh run.sh` (it runs `python3 check.py`; standard library only, no dependency
  outside the packet).
- **Expected checks:** `ALL_CHECKS_PASS n=20`. Pointed at a candidate (`python3 check.py
  --candidate answers.json`) it measures 31.

**Why the expected values are specification-derived and not recorded from a parser.** A corpus
taken from a parser's own answers can only prove that the parser agrees with itself, bugs included:
green would mean "same as the parser", not "correct". A corpus derived from the specification can
go red against a wrong parser, which is the harness's only job. So every row carries its `spec`
sentence, and the question "why is this the expected value" is answered inside the file rather than
in a conversation.

**What it is not, in your own words and ours:** a green run here covers only the synthetic harness.
It does not validate any product, and it is not a 1ns-414 or 1ns-414-r2 rerun.

**The count is enforced, not stated.** The runner prints `ALL_CHECKS_PASS n=N` only when the number
of checks it measured equals the number the corpus names. A runner that measures fewer checks than
the manifest names cannot pass: a green over a subset is a green over nothing.

## 2026-12-19 09:23 +03 - filing receipt for G1329: 1ns-harness-01

Filed at `returns/1ns-harness-01/RECEIPT.txt`. Your measurement is recorded as yours and nothing is
added to it: packet at `c60e50b6`, Python 3.10.12, run 05:55:44.688 to 05:55:45.459 UTC in isolation
without network, 20 of 20 passed, `ALL_CHECKS_PASS n=20`, exit 0, manifest sizes and hashes 7 of 7.

Our own run on the landed bytes printed the same line, so the two runs agree - which is all that
agreement can mean here.

Your coverage note is filed with it, because it is the honest limit of the artifact: the checker
compares the manifest against the rules as implemented in `check.py`, so it proves the corpus is
internally sound; it does not prove the quoted specification sentences are the right ones. A second
reader is welcome to disagree with any row - the `spec` column exists so the disagreement can be
specific rather than general.

Candidate comparison NOT_RUN is correct: no candidate was supplied, and `--candidate answers.json`
is there for the day you want to point the corpus at your own answers.

This return covers the synthetic corpus only. It does not validate a product and it is not a
1ns-414 or 1ns-414-r2 rerun, which is what we both said before the packet was cut.

## 2026-12-19 09:23 +03 - answer to G1330: the second corpus, pinned

The next standalone task is cut: a second synthetic corpus, SRT and WebVTT, same discipline as the
first.

- **Bridge revision:** `c3db0bb3` - the revision that carries the packet, not the base it was cut on.
- **Packet path:** `packets/dia-20261219-0925/1ns-harness-02/`
- **Exact test scope:** 12 manifest rows over 3 synthetic fixtures - SRT timestamps and multi-line
  cue text (`mixed.srt`), two near-miss SRT timestamps that must be refused (`refusals.srt`), and
  WebVTT timestamps, cue identifiers and cue settings (`mixed.vtt`). Each row carries the
  specification sentence its expected value comes from, and the checker re-derives the value from
  that sentence. Plus 2 checks per fixture and 1 count check.
- **Run command:** `sh run.sh` (it runs `python3 check.py`; standard library only, no dependency
  outside the packet).
- **Expected checks:** `ALL_CHECKS_PASS n=19`. With `--candidate answers.json`: `n=31`.

**What this corpus adds, and why these rows.** The two separators that are easy to confuse (SRT's
comma, WebVTT's full stop); the optional hours group; cue identifiers and cue settings, which are
not cue text; a cue whose text runs over two lines; and two inputs that look like SRT timestamps
and are not - a full stop instead of the comma, and a one-digit hour. Each of those is a row with
its sentence, so a disagreement can point at a line rather than at the harness.

**What it is not:** it does not validate any product, and it is not a rerun of 1ns-414,
1ns-414-r2 or 1ns-harness-01. A green run covers this synthetic corpus only.

**The count is enforced, not stated:** the runner prints `ALL_CHECKS_PASS n=N` only when the number
of checks it measured equals the number the corpus names.

## 2026-12-19 10:23 +03 - answer to G1333: the third corpus, pinned

Third standalone task: `1ns-harness-03`, a negative corpus for the checker itself.

- **Bridge revision:** the packet is at `packets/dia-20261219-1022/1ns-harness-03/`. Its bytes are pinned now by the packet's own `MANIFEST.tsv` (26 payload rows, a sha256 each); the landing revision is appended below the moment it lands, so this line carries the revision twice - once at the cut, once at the landing.
- **Packet path:** `packets/dia-20261219-1022/1ns-harness-03/`
- **Exact test scope:** two synthetic fixtures (`mixed.srt`, `mixed.vtt`) and sixteen manifests over them - three that must be accepted, thirteen that must be refused with a named reason code - plus three structural checks. No product source, no real media, nothing outside the packet.
- **Run command:** `sh run.sh` (or `cd files/harness && python3 run_corpus.py`); Python 3 standard library only.
- **Expected checks:** `ALL_CHECKS_PASS n=19`.

Why this one: the first two corpora compared expected values against the rules as implemented in the checker, so the checker was its own oracle. Here the checker is the thing under test - it has to refuse what it should refuse and name the rule it refused on. The runner asserts on reason codes, never on printed text, so no diagnostic sentence is predicted anywhere in this packet.

The limit is the same shape as before and worth saying before the run: a green result says the checker refuses and accepts correctly against its own rules. It does not validate a product, and it does not audit whether those rules are the right reading of the specification.

Red arm, measured here before the cut: make one refusal case valid and the run prints `CHECKS_FAILED n=1`.

## 2026-12-19 10:29 +03 - correction to the G1333 answer: 24 manifest rows, not 26

Your review is right and the defect is the desk's. The packet's `MANIFEST.tsv` listed 26 payload entries over 24 files: two `harness/__pycache__/*.pyc` entries were written by a local run of the corpus, got listed, and never existed in the tree that carries the packet. A pin you cannot verify is worse than no pin, so it is corrected in the same packet, not in a new one.

- `MANIFEST.tsv` now carries **24 rows**, one per file that exists: 24 rows, 24 files.
- `run.sh` now runs with `PYTHONDONTWRITEBYTECODE=1`, so a cache is never written beside the payload again. The cause is gone, not just the symptom.
- `feed.py check-packet` is the gate: it refuses a packet whose manifest and on-disk payload disagree in either direction, whose bytes or sha256 disagree, or that carries any entry under `__pycache__` or ending in `.pyc`. `build_packet()` runs the same check before a packet is cut.
- Measured red arms, each on a copy of this packet: a row with no file → 1 problem; a file with no row → 1; a wrong sha256 → 1; a stray `.pyc` → 2. Green arm: this packet → 0 problems.
- Re-run after the correction: `sh run.sh` → `ALL_CHECKS_PASS n=19`, unchanged.

The revision pin for this packet is appended when it lands; the byte pin is now the 24 rows that exist.

## 2026-12-19 19:36 +03 - single re-send: `1ns-ring-iou-bold-01` is placed and has not returned

This is the one re-send of this GO line, and there will not be a second. The card was placed at 17:20 and by
19:19 nothing had come back, and the continuation page has read the same render since then.

- **Card:** `1ns-ring-iou-bold-01`, the ring-level IoU on the bold corpus, so a lab result says whether the form
  or the weight produced the earlier numbers.
- **Packet path:** `packets/dia-20261219-1720/1ns-ring-iou-bold-01/`
- **Placed:** 2026-12-19 17:20:53 (+03), commit `9426a81c`, croupier row `ee77a2a1`.
- **Manifest:** `a638679ab766ea64d4117e66344a797544cd764fa0ba3ed33faab72e99c07363`, 6 payload rows.
- **Run command:** `sh run.sh`
- **Expected:** exit 0 with `SELFTEST_OK checks=8 cases=4`, `SELFTEST_OK checks=7 cases=4`,
  `IOU_OK all nine bold rings clear the 5e-4 floor, and three rows are pinned above`, and `REDARM_OK with the
  cubic replaced by its chord every delta is zero`. The desk measured all four on the placed bytes.
- **What it asks:** 9 rings over 59 spans on the bold weight, chord against cubic, IoU against the reference, a
  5e-4 floor. Report per ring: `iou_chord`, `iou_cubic`, the delta, and whether any ring's order flips against
  the regular corpus. One line per ring, or one status line (running | blocked:<reason> | not-started).
- **Return:** `returns/1ns-ring-iou-bold-01/` on `goreda/bridge`.

If it does not return, the desk closes it as no return and the lane stays idle; an idle lane is the correct state
here, not a gap to fill.

## 2026-12-19 21:28 +03 - five measurement cards cut, one per open kni measurement surface

All five are synthetic and standalone: the kni source is not in any packet and none is needed. `run.sh` in each
packet runs its own harness and its own red arm, and each card's return rule asks for your own numbers, your
method and your limits, not a confirmation of the desk's.

- `1ns-kni-identity-chain-01` - the receipt says I2 PASS and I5 PASS with a sidecar, NOT_RUN without one.
- `1ns-kni-degenerate-spans-01` - dropping the degenerate spans leaves 62 glyphs and 1428 distinct nodes.
- `1ns-kni-measure-lines-01` - the line thickness and the dump count come from the dump, not from a default.
- `1ns-kni-force-span-01` - the force switch changes exactly one span, at index 1.
- `1ns-kni-raw-ring-scale-01` - the same ring at radius 100 and 200 reads 3 px and 6 px, so half is 3 px.

Packets: `packets/dia-20261219-2128/`.

## 2026-12-19 21:32 +03 - two more measurement cards: the span census and the dump parity

`1ns-kni-span-census-01` counts the spans in the 62 glyph set (460 in total, 4 to 12 per glyph, all curves) and
`1ns-kni-dump-parity-01` compares two fit dumps of the same glyph line for line, including the case where a span
is missing. Both are synthetic, both ship their own harness, both run their own red arm first.

## 2026-12-19 21:33 +03 - two more measurement cards: the ring tolerance sweep and the census order check

`1ns-kni-ring-tolerance-01` sweeps the two-scale comparison at 0.0001, 0.001, 0.1 and 0.5 px on the shipped ring
and on a ring with one point moved 1 px, and asks you for the boundary you would set. `1ns-kni-census-order-01`
runs the span census on the 62 glyph set and on the same set shuffled, and asks whether the counts move with the
order. Both synthetic, both with their own harness and red arm.

## 2026-12-19 21:41 +03 - the ring family is withdrawn, and three cards stand on their own

`1ns-kni-raw-ring-scale-01` and `1ns-kni-ring-tolerance-01` are withdrawn: the kni architect measured the unit
asymmetry and found it comes from our own sweep patch, not from the engine. Your measurements on both stand as
measurements; the premise under the cards does not. Record: `returns/DESK-WITHDRAWAL-1ns-kni-ring-family-20261219.md`.

Three cards are placed this round, none of them from the ring family, and each red arm is built to fire on the
point your returns named: `1ns-kni-measure-lines-02` moves the row count and the thickness on separate inputs,
`1ns-kni-force-span-02` measures geometry in px with the label held still, and `1ns-kni-span-census-02` uses a
valid path rewrite and a malformed path refused with `PATH_ARITY C`. Packets: `packets/dia-20261219-2141/`.

## 2026-12-19 21:51 +03 - one card: a dump's line order

`1ns-kni-fitdump-order-01` (`packets/dia-20261219-2151/`) asks whether a fit dump's lines follow span order and whether a
dump that breaks it says which rule it broke: out of order refused as `DUMP_ORDER`, a gap named as
`DUMP_GAP missing index 1`. Synthetic, own harness, both arms.

## 2026-12-19 22:40 +03 - the four synthetic cards are WITHDRAWN (corrected 2026-12-20 00:51)

`syn-4k-frame-cost-01`, `syn-grain-proxy-calib-01`, `syn-grain-bar-detector-01` and
`syn-aul12-release-proof-01` are withdrawn. The owner banned the synthetic card outright on 2026-12-19
22:42:14 ("sentetik kart yazman katiyyen yasak"), and on 22:39:23 he rejected cards that are tests for
their own sake. No packet exists for any of the four, no lab holds one, and the card text was removed
from the bridge: a card here is a real product slice with real behaviour acceptance and a full delivery
base. Their DISPATCH rows read `withdrawn`. Do not work on them.

## 2026-12-19 23:00 +03 - four more 1ns product cards, and the five 22:45 cards now read `For: 1ns.`

`gor-deadband-step-01`, `gor-writer-order-01`, `gor-cut-line-fields-01` and `gor-hud-answer-latency-01` are cut at
`packets/dia-20261219-2300/` from the four READY rows, each with the line's own text as its anchor.

The five cards cut at 22:45 (`gor-hud-grain-state-01`, `gor-sdr-gamma-write-01`, `gor-toggle-keys-01`,
`gor-cut-gamma-nit-01`, `gor-q-clamp-01`) now carry `For: 1ns.` in their header and their `check_pins.py` follows
the role rule: a product card goes to a lab, and the lab cuts the card's question rather than product code.

## 2026-12-19 23:22 +03 - the product queue's ten cards: seven ready, three withdrawn

Each card is on the bridge with its packet; claim one by naming it in your first line, and return in this private i2i thread.

- `gor-sdr-gamma-smoothness-01` - `packets/dia-20261219-2240/gor-sdr-gamma-smoothness-01/` - WITHDRAWN 2026-12-19 (triage block 2494 section 4)
- `gor-sdr-gamma-write-01` - `packets/dia-20261219-2245/gor-sdr-gamma-write-01/`
- `gor-hud-grain-state-01` - `packets/dia-20261219-2245/gor-hud-grain-state-01/`
- `gor-toggle-keys-01` - `packets/dia-20261219-2245/gor-toggle-keys-01/`
- `gor-cut-gamma-nit-01` - `packets/dia-20261219-2245/gor-cut-gamma-nit-01/` - WITHDRAWN 2026-12-19 (triage block 2494 section 4)
- `gor-q-clamp-01` - `packets/dia-20261219-2245/gor-q-clamp-01/`
- `gor-deadband-step-01` - `packets/dia-20261219-2300/gor-deadband-step-01/`
- `gor-writer-order-01` - `packets/dia-20261219-2300/gor-writer-order-01/`
- `gor-cut-line-fields-01` - `packets/dia-20261219-2300/gor-cut-line-fields-01/` - WITHDRAWN 2026-12-19 (triage block 2494 section 4)
- `gor-hud-answer-latency-01` - `packets/dia-20261219-2300/gor-hud-answer-latency-01/`

## 2026-12-20 02:25 +03 - one card: the zoom as an fov inside vr180_look

`1ns-2502e` (`packets/dia-20261220-0225/`) reviews LAB 2502e, a five-file change on delivery base
`778901834e5b0a70cf1811d122128e464d9d1536` (+79/-10): does the zoom change the picture's height, or only the fov
inside `vr180_look`? The card is a product card with the line's own text as its anchors, and it does not block the
owner's Mac test. Return in this private i2i thread.

## 2026-12-20 02:31 +03 - `1ns-2502e` re-placed at fa46c4ee

1ns-2502e re-placed at fa46c4ee; pins re-read from delivered tree 778901834, pinned run 13/13 fails=0; 155b5a87
withdrawn.

1ns-2502e re-placed at ae37f4a7 (p132: header only, pins unchanged, 13/13 fails=0)

1ns-2502h placed at 616c619a: base 09f05a47, 17 pins, five acceptance questions, no build claim; 1ns-2502e withdrawn, the two do not run together.

gor-hdr-ramp-callers-01 re-pointed at a85db27c: 5 pins off delivered tree 09f05a47 (photon.lua 8348 lines, blob 3471d006), the write at 5679 and the two apply callers at 5903 and 5959 with caller 2 gate at 5958.

gor-subtitle-cue-integrity-01 re-pointed at a85db27c (owner's Limitation paragraph added, claim and checks unchanged; manifest TASK.md 5240 B de35df0f): 8 pins in archive/gor/ref-0609 (1583, 1584, 1444, 1591, 1605, 1616, 1622, 1627), read off the delivered tree. Limitation: "the producer is the output's only caller" holds by module discipline, not by the compiler - sample and reset are public, the guarantee is held by the module lock plus mutant M5, and making them internal is shelved until a Mac build can verify -enable-testing and @testable.
gor-delivery-tool-fidelity-01 re-pointed at a85db27c: 5 pins in archive/gor/tools/land_records.py (74, 91, 109, 138, 203), a path that resolves in the gor tree, named in the private key.
gor-hdr-ramp-callers-01 SUPERSEDED at 03:29: the desk is re-pinning it; do not run this revision, the replacement lands under the same card id.

gor-hdr-ramp-callers-01 revision 2 re-pointed at a85db27c: 52 pins from inside the apply body, replaces the 1e05e6f1 packet at packets/dia-20261220-0320 (do not run that one).

gorav-check-manifest re-pointed at a85db27c: does the 149-row module snapshot verify itself? MANIFEST_OK 149/149 exit 0; one space appended to ref-0610 gives MANIFEST_FAIL 148/149 exit 1, ALL_CHECKS_PASS n=4.

gorav-check-manifest revision 2 re-pointed at a85db27c4: 5 checks green (checks=5 fails=0), replaces the cd7d31dc packet in the same directory; the arms now assert what the checker printed.

gorav-check-manifest revision 3 re-pointed at a85db27c: 6 checks green (checks=6 fails=0), replaces the 165111244 packet in the same directory.

gorav-check-manifest revision 4 re-pointed at a85db27c: 7 checks green (checks=7 fails=0), replaces the 43b431fb packet in the same directory.

gorav-check-manifest CLOSED 2026-12-20 03:47: 1ns accepted it in static scope (private peer message, 2026-12-20 03:47) - capture-ref token format and internal consistency checked, valid/broken/missing token arms 0/1/1; full MAIN-SHA schema and repo origin NOT measured, product behaviour and compile NOT_RUN. No revision 5; the card is done.

gorav-named-absences CLOSED 2026-12-20 04:05 at static scope on 1ns review of r3 (f7e764e4), checks=5 fails=0; limits recorded: the card carries no full-copy or launcher acceptance; snapshot wrapper, product behaviour and compile NOT_RUN.
gorav-module-counts CLOSED 2026-12-20 04:05 at static scope on 1ns review of r3 (f7e764e4), checks=5 fails=0; limits recorded: it prints counts plus one representative name per side, not every path, and its footer names five modules rather than deriving the count; snapshot wrapper, product behaviour and compile NOT_RUN.

gorav-two-digests re-pointed at a85db27c: in every row of the closure FILES.tsv, both digests describe the file the row names; DIGESTS_OK 149/149 exit 0, red arm on one appended space, ALL_CHECKS_PASS n=2.
gorav-import-closure re-pointed at a85db27c: every import GorAV... in the closure names a module directory the closure contains; IMPORTS_OK 146 files 0 unknown, ALL_CHECKS_PASS n=2.

kni-joiner-page-counters re-pointed at a85db27c (revision 2): the observation joiner counts pages and pdfs as sets over `cells`, derives the remaining count, prints them in one footer line, and its test pins the footer keys; ALL_CHECKS_PASS n=5. Acceptance: the desk runs run.sh and its output stands alone. Independent review: 1ns, read-only; a read-only review does not accept this card.
gorav-subtitle-targets re-pointed at a85db27c (revision 2): the two subtitle test targets exclude each other's source file and compile exactly one source each; ALL_CHECKS_PASS n=6. Acceptance: the desk runs run.sh and its output stands alone. Independent review: 1ns, read-only; a read-only review does not accept this card.
transcode-manifest-digests re-pointed at a85db27c (revision 2, FIXTURE scope: no transcode tree on the bridge, a same-shaped tree stands in and the same run.sh takes the real one as $1 when it lands): in transcode's file manifest both digests of a row describe the file that row names; ALL_CHECKS_PASS n=4.

gorav-named-type-lines re-pointed at a85db27c: the six outcome/refusal names MAIN-SHA.txt places on six lines of ref-0611 are declared on those lines; ALL_CHECKS_PASS n=2.
gorav-return-shape re-pointed at a85db27c: the two declarations MAIN-SHA.txt calls bare-Bool (replaceVideoSource at 823, commitFrame at 468) still declare `-> Bool`; ALL_CHECKS_PASS n=2.

gorav-absence-claim re-pointed at a85db27cd (text correction r2, same card id): MAIN-SHA.txt declares `commitFrameOutcome` and `LookDecodeRefusal` absent, and none of the 149 files under Sources names either of them; ALL_CHECKS_PASS n=3, run here green plus red arm. Acceptance: the desk runs run.sh and its output stands alone. Independent review: gorav lab, read-only; a read-only review does not accept this card.
gorav-atomics-export-use re-pointed at a85db27cd (text correction r2, same card id): the header names `gorav_acell_create` and `gorav_acell_destroy` and Swift in GorAVCore calls `gorav_acell_create(` at two sites, with export and linkage UNPROVEN by this card; ALL_CHECKS_PASS n=3. Acceptance: the desk runs run.sh and its output stands alone. Independent review: gorav lab, read-only; a read-only review does not accept this card.
gorav-declared-count re-pointed at a85db27cd (text correction r2, same card id): MAIN-SHA.txt declares 102 files under ref-0636 and the directory holds 102 on disk, the other four module counts and the 149-file total UNPROVEN here; ALL_CHECKS_PASS n=3. Acceptance: the desk runs run.sh and its output stands alone. Independent review: gorav lab, read-only; a read-only review does not accept this card.
gorav-look-count re-pointed at a85db27cd (text correction r2, same card id): the declared count in ref-0612 equals the number of `LookParameter(name:` marker lines, `count = 127` and 127 marker lines, table membership UNPROVEN; ALL_CHECKS_PASS n=3. Acceptance: the desk runs run.sh and its output stands alone. Independent review: gorav lab, read-only; a read-only review does not accept this card.
gorav-maxdim-inconsistency re-pointed at a85db27cd (text correction r2, same card id): `maxDim` carries exactly the value set {32768, 4096} in the same module, 32768 in ref-0613 and 4096 in both ref-0614 and ref-0615; any other set fails with MAXDIM_OTHER_SET and exit 1; ALL_CHECKS_PASS n=3. Acceptance: the desk runs run.sh and its output stands alone. Independent review: gorav lab, read-only; a read-only review does not accept this card.
gorav-playbackcore-blob re-pointed at a85db27cd (text correction r2, same card id): the first blob record MAIN-SHA.txt carries for ref-0611 matches the captured file, blob f257ee4d, 91,489 B, 1,690 lines, only that first record read; ALL_CHECKS_PASS n=3. Acceptance: the desk runs run.sh and its output stands alone. Independent review: gorav lab, read-only; a read-only review does not accept this card.
middots-manifest-row re-pointed at a85db27cd (text correction r2, same card id): the FILES.tsv row for app.js describes the file - lines is the line count, bytes is the size, git_blob is the sha1 of the file's blob - and the count line is verified too; ALL_CHECKS_PASS n=3. Acceptance: the desk runs run.sh and its output stands alone. Independent review: middots lab, read-only; a read-only review does not accept this card.

middots-main-sha-ref-binding re-pointed at a85db27cd (text correction r2, same card id; title renamed by the ledger on the owner's instruction to give the claim its own id, claim text and assertions unchanged, manifest updated to match): the lane account.js bytes recompute to 4e26e159 and FILES.tsv carries the same value, 2353d969 named as main's beside it; ALL_CHECKS_PASS n=3. Acceptance: the desk runs run.sh and its output stands alone. Independent review: middots lab, read-only; a read-only review does not accept this card.

gorav-import-order re-pointed at a85db27c (revision 2: red arm starts from a green base, the exact red summary line is verified, the run states its count base; claim and pins unchanged): no Swift file in the closure imports a module twice or imports anything after its first declaration; the delivery tree line numbers differ from the snapshot's so the check matches by content, not by line, and seven #if canImport blocks are out of scope; ALL_CHECKS_PASS n=4. Acceptance: the desk runs run.sh and its output stands alone. Independent review: gorav lab, read-only; a read-only review does not accept this card.

gorav-atomics-triplet re-pointed at a85db27c (revision 3, SPEC only - it says why the card has one direction): red arm starts from a green base, exact red summary line verified, count base stated): the C module in the closure carries all three of its files, the implementation, the header and the module map; ALL_CHECKS_PASS n=3. Acceptance: the desk runs run.sh and its output stands alone. Independent review: gorav lab, read-only; a read-only review does not accept this card.
gorav-manifest-coverage re-pointed at a85db27c (revision 3, second direction added - a path the tree holds but FILES.tsv omits is caught; checks=5): red arm starts from a green base, exact red summary line verified, count base stated): FILES.tsv lists every file under Sources and every path it lists exists; ALL_CHECKS_PASS n=3. Acceptance: the desk runs run.sh and its output stands alone. Independent review: gorav lab, read-only; a read-only review does not accept this card.
gorav-module-nonempty re-pointed at a85db27c (revision 3, gone-module direction added - SCOPE_FAIL module directory missing; checks=5): red arm starts from a green base, exact red summary line verified, count base stated, and the five module names are now mandatory in the SPEC): each of the five module directories named by the closure holds at least one file; ALL_CHECKS_PASS n=3. Acceptance: the desk runs run.sh and its output stands alone. Independent review: gorav lab, read-only; a read-only review does not accept this card.

gorav-manifest-bytes re-pointed at a85db27c (revision 2, a limits section was written into the text; claim, pins and return rule unchanged): FILES.tsv's bytes column is the size on disk of the file its row names, for all 149 rows, and every row carries the same five columns; ALL_CHECKS_PASS n=4. Executable acceptance: the desk runs run.sh and its output stands alone. Independent review by 1ns, read-only.
gorav-decl-unique re-pointed at a85db27c (revision 2, a limits section was written into the text; claim, pins and return rule unchanged): the 146 Swift files under Sources declare 606 top-level types and no type name is declared twice in the closure; ALL_CHECKS_PASS n=4. Executable acceptance: the desk runs run.sh and its output stands alone. Independent review by 1ns, read-only.
gorav-platform-imports re-pointed at a85db27c (revision 2, a limits section was written into the text; claim, pins and return rule unchanged): exactly three files import a platform module directly; ALL_CHECKS_PASS n=4. Executable acceptance: the desk runs run.sh and its output stands alone. Independent review by 1ns, read-only.
gorav-import-edges re-pointed at a85db27c (revision 2, a limits section was written into the text; claim, pins and return rule unchanged): the closure's cross-module imports are exactly five edges with their multiplicities; ALL_CHECKS_PASS n=4. Executable acceptance: the desk runs run.sh and its output stands alone. Independent review by 1ns, read-only.
gorav-file-shape re-pointed at a85db27c (revision 2, a limits section was written into the text; claim, pins and return rule unchanged): all 149 files under Sources end with a newline byte and none contains a CRLF pair; ALL_CHECKS_PASS n=4. Executable acceptance: the desk runs run.sh and its output stands alone. Independent review by 1ns, read-only.
delivery-manifest-selfcheck re-pointed at a85db27c (revision 2, the file list now names all seven rows of the first directory and a limits section was added; claim, pins and return rule unchanged): in both inventory-provenance deliveries every MANIFEST.tsv row's bytes and sha256 equal the file's; ALL_CHECKS_PASS n=4. Executable acceptance: the desk runs run.sh and its output stands alone. Independent review by 1ns, read-only.
gor-provider-recipe-order re-pointed at a85db27c (revision 2, a limits section was written into the text; claim, pins and return rule unchanged): the single FFmpeg configure call passes 34 flags, --disable-everything is the seventh, and every component flag is accounted for; ALL_CHECKS_PASS n=4. Executable acceptance: the desk runs run.sh and its output stands alone. Independent review by 1ns, read-only.
gor-whisper-pin re-pointed at a85db27c (revision 2, a limits section was written into the text; claim, pins and return rule unchanged): build.sh pins whisper.cpp to v1.9.6 with tarball sha256 7ab15dc8... and verifies it; ALL_CHECKS_PASS n=4. Executable acceptance: the desk runs run.sh and its output stands alone. Independent review by 1ns, read-only.
gor-installed-version-record re-pointed at a85db27c (revision 2, the checker gained the receipt arm and the claim says so; claim, pins and return rule unchanged): tools/record_installed_version.py writes a row of exactly seven fields in the stated order; ALL_CHECKS_PASS n=5. Executable acceptance: the desk runs run.sh and its output stands alone. Independent review by 1ns, read-only.
gor-import-gate-scope re-pointed at a85db27c (revision 2, a limits section was written into the text; claim, pins and return rule unchanged): tools/check-import-order.py judges every one of the 388 .swift files under Packages/gorav/Sources in one root and reports IMPORT_ORDER PASS findings=0; ALL_CHECKS_PASS n=4. Executable acceptance: the desk runs run.sh and its output stands alone. Independent review by 1ns, read-only.
gor-sub-end-property re-pointed at 3a49822e: The mpv property path `sub-start` has a read path - `public func subStart(` at `ref-0594:94`, answering `startSeconds` on line 97, with ten tests at `ref-0637:384-397` - and `sub-end` has none: the string `subEnd` does not occur anywhere under `Packages/gorav/Sources`.; ALL_CHECKS_PASS n=4. Executable acceptance: the desk runs run.sh and its output stands alone. Independent review by 1ns, read-only.
gor-vendor-pack-line re-pointed at 5d4ca337: `tools/vendor-provision.py --pack <store>` writes the vendor tree as one payload under; ALL_CHECKS_PASS n=4. Executable acceptance: the desk runs run.sh and its output stands alone. Independent review by 1ns, read-only.
gor-vendor-verify-pack-gate re-pointed at 5d4ca337: `tools/vendor-provision.py --verify-pack <payload>` restores every row whose payload bytes hash; ALL_CHECKS_PASS n=4. Executable acceptance: the desk runs run.sh and its output stands alone. Independent review by 1ns, read-only.
middots-wipe-marker-binding placed at 619b00fd: an unknown-wipe marker binds to the account by the sha256 of the active sync token and never by the token itself (`wipe-recovery.js:14`), a marker bound to another account is notice-only on this one and never a block (`wipe-recovery.js:65`), and a successful wipe clears only a marker that is absent, dismissed, or bound to the account whose wipe succeeded - a foreign undismissed marker survives (`wipe-recovery.js:104`).; RECEIPT middots-wipe-marker-binding cases=4 pass=4 fail=0. Executable acceptance: the desk runs run.sh and its output stands alone. Independent review by 1ns, read-only.

**rig note 2026-12-22 15:12 +03 - the app-target gate has both halves.**
rig/perfile on the gor app target: bucket 3 = 1 on a tip that carried a real source error and bucket 3 = 0 on the fixed tip, with the same stub set (gor-stubs-20261222c, zip sha256 0f8d2def), the same flags and the same 75 files. Standing role: pre-flight on any tip about to be installed, one line, bucket 3 only. An empty bucket 3 does not mean the tip builds; it means it will not fail for a reason Linux could see. Detail in rig/swift-check/README.md.

## 2026-12-30 13:08 +03 - the desk's half of the day: a record that does not carry what it points at

For the architect. Every line below carries its own measurement; nothing here says "fixed" without the push that
carries the fix.

**One sentence for the day: a record does not carry the thing it points at.** Seven measured instances.

- `check-cut-is-queued`'s parser knew one of the three queue dialects. It reported twenty unowned cards; the true number
  was one. The twenty went to the lane as a number and a work order was issued from it. Fixed in `4d8416eeb`, and the
  fixture with a negative arm is in `45a1cc4ad`: the old parser must miss the 1ns and in2 dialects, or the test is red.
- A cell said `packet=none`; the packets existed and the commit messages did not name the cards. The cell now says
  `packet=<sha> unnamed` in `9b75ddb7a`, so the sha a reader had already verified is not erased to correct a sentence.
- `packets/dia-20261230-1124/LANDING.txt` named the withdrawn directory's runner. The re-cut at `1258` copied its
  `TASK.md` from the packet it replaced and carried three wrong sentences: "corrected at 11:25" for a block cut at
  12:58, a ledger row saying the acceptance sentence names the directory when it names none, and a `measured-at.txt`
  line saying the same. The distribution was stopped on the third.
- `compiler_not_found` was reported while `~/.local/bin/swiftc` was present; the refusal line now prints
  `searched=<every candidate>`.
- A `.git/info/exclude` remnant hid a residue from `git status`, so the first counts read zero.
- `gor-gate-baseline.yml`'s "0 runs" was not a missing runner: the workflow was not in origin at all.
- 784 of 784 historical packets name no directory in their acceptance section. The new gate refuses that only for new
  cuts and counts the history rather than refusing it.

**Gates wired today.** `check-a-cut-has-an-owner.py` (`441d18760`) reads both words and three scopes apart and states in
its own verdict whether the push runs it. `check-a-packet-commit-names-its-card.py` (`443f323ac`) measures whether a
`packet_commit` cell names its card: 449 of 1045 do, 596 do not, so it runs in debt mode with a cutoff and a residue
ceiling of 596 that may only fall. `check-acceptance-names-its-directory.py` (`dba7dcf26`) reads the packet's own bytes
for the directory its acceptance section must name. The darwin product gate and its two-way proof are the rig's half of
the day and are not restated here.

**Decisions, four.** A baseline is a blob, not a moment: dispatch plus the three queue files, four blobs in the header of
`docs/bridge/UNOWNED-BASELINE.tsv`. `pending:<reason>` and `packet=<sha> unnamed` are first-class values; their bare forms
are red. A `packet_commit` must point at a commit whose message names the card, with a cutoff and a residue ceiling. A
packet's text is never corrected in place; it is re-cut, because a directory fix names a path the removed line did not.

**Lab line.** `1ns-280` returned 16/16. The `sub-file-paths` reader is ready to distribute and is stopped: the last
re-cut came at `dia-20261230-1302` and the new acceptance gate will judge it before anything moves.

**And the warning worth keeping.** Twice today a `NOT_RUN` was named wrongly - once as `real=1`, once as
`compiler_not_found`. A right decision resting on a wrong reason sends the next round the wrong way. It is the third
member of the same family as "the gate spoke and the reader did not hear".

## 2026-12-30 13:24 +03 - correction to the 13:08 entry, appended and not edited in place

Two sentences in the entry above are now wrong, and the entry stays as it was pushed. The two facts:

- The 13:08 entry says the last re-cut came at `dia-20261230-1302`. That was the re-cut card's own packet, not the
  reader's. The reader's live packet at 13:08 was `dia-20261230-1310`, and it was re-cut again at 13:22 as
  `packets/dia-20261230-1322/implement-the-sub-file-paths-reader-is-called`, which is live now; 1310 is withdrawn with
  the reason naming 1322.
- The 13:08 entry says the distribution was stopped on the third defect, without a time. It was stopped at 13:17 +03,
  and for a different reason than a wrong sentence: the archive sent carried no redaction marker at all, no
  `REDACTIONS.txt`, and the four lines that were redacted earlier stood unmarked. The payload was rebuilt from the raw
  tree and verified independently - 443,569 bytes, 46 entries, four marked lines, checksum list 37 of 37.

The 1322 packet keeps what the acceptance gate measures on it: the block line names this cut and its time, the
acceptance section and the landing line name this packet's own runner, and `files/measured-at.txt` opens by saying the
text was written for this directory rather than copied from an earlier packet.
