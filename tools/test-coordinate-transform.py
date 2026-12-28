#!/usr/bin/env python3
"""The golden corpus for tools/coordinate-transform.py: 20 cases, each a REAL line copied from a bridge document.

The claim is one sentence (main, 2026-12-28 14:58):

    transform(line) == line.replace(token, expected)

so the corpus does not describe the rule, it asserts it on text that exists. Each line was copied by PROGRAM from the
document - never retyped - because a retyped line is the one thing that would make a broken transform pass. The token
is the MAXIMAL token, `:line` suffix included, and the expected text carries that suffix through the substitution.

Each case also carries the REASON the token is or is not substituted, because a transform that leaves a token alone
for the wrong reason looks exactly like one that leaves it alone for the right reason.

What the cases cover, and why each shape is in here:
  substituted + dir              a module directory - shape by separator, resolved as a DIRECTORY (no tracked path
                                 equals it, so a file-only index calls the whole class unresolvable)
  substituted + path-ext         a path with a file extension
  substituted + path-line        a path with a :line suffix - the path becomes a reference, the line stays verbatim
  substituted + *+cmd            inside a command or a code span the house form is [ref-NNNN]
  does-not-resolve               a shape that resolves nowhere - substituting it leaves a coordinate pointing at nothing
  glob                           a path prefix of a glob: substituting the prefix leaves a wrong coordinate behind it
  ambiguous                      a name that resolves to more than one path: a record, not a decision
  not-a-coordinate               a plain word, including the words the product trees use as directory names
  bridge-own                     a name THIS repository carries: the document means the bridge's file

A bare extension-only name that resolves uniquely to a product path and is not the bridge's own does NOT occur in the
twelve documents at this tip, so that shape has no case here. The absence is stated rather than filled with a
synthetic line: the corpus asserts what the documents contain.
"""
import importlib.util, os, sys

HERE = os.path.dirname(os.path.abspath(__file__))
spec = importlib.util.spec_from_file_location('coordinate_transform', os.path.join(HERE, 'coordinate-transform.py'))
ct = importlib.util.module_from_spec(spec)
spec.loader.exec_module(ct)

CASES = [
    ('QUEUE-IN2TINCT.md', 214, 'Sources/admission-tests', 'Demuxer dependency clarification: real Package target is Sources/admission-tests with GorAVCore+GorAVNativeProbeKit+GorAVFFmpegAdapter. swift run admission-tests is full FFmpeg/network, not pure. Actual AdmissionTable/SourceDescriptor closure remains unavailable pending source-owner export; no fabricated stubs or broad fetch retries.', 'ref-0001', 'substituted'),
    ('QUEUE-IN2TINCT.md', 894, 'Sources/GorAVPlaybackCore', '**Build neutrality measured, not assumed:** `ref-0535:180` names only `path: "Sources/GorAVPlaybackCore"` with **no `sources:` list**, so the directory is the input and the rename needs no manifest edit. The card says so, and says which targets would have needed one.', 'ref-0001', 'substituted'),
    ('QUEUE-IN2TINCT.md', 210, 'plan/QUEUE.md', 'Policy census must include Sources executable targets. MenuCapability/cache parity/Demuxer already have coverage and must not be falsely queued as missing tests. Nov12 plan/QUEUE.md is reconciled historical state, not a current blank/unstarted matrix.', 'ref-0001', 'substituted'),
    ('QUEUE-IN2TINCT.md', 770, 'docs/aul12/AudioUnitSink.swift', "Both copies were read whole at the pin: the product sink `ref-0530` 94,024 B / 1,588 lines / blob `c99229f0`, the docs copy `docs/aul12/AudioUnitSink.swift` 94,689 B / 1,603 lines / blob `b88b34c8`. The product detaches at `:1317` and writes `disposeStatus=0 readersDrained=1` - no release. The copy mints `ProviderReleaseProof.proven(after:)` from four facts and reclaims only with that proof. **The copy is evidence, the product file is the fix site**, which is what the row's own note demands.", 'ref-0001', 'substituted'),
    ('QUEUE-IN2TINCT.md', 1472, 'admission-tests/main.swift', "| `demuxer-guard-branches` | `packets/199by-standing-queues/demuxer-guard-branches` | `459bd3f5` | DROPPED 2026-12-20 (main): the gap the 22 November intake described is not there in today's tree. `admission-tests/main.swift` at `d323efd5` makes 35 `policy.evaluate(` calls and varies the arguments - `otherStreamCount: 1` twice, `videoStreamCount: 0` once, `audioStreamCount: 2` once, containers `avi` and `wav`, codecs `wmv3`, `av1`, `vp9` and `nil` - so the reject branches are exercised in combination. Premise gone, card dropped; the packet stays as the record of the intake and is not servable. Branch-by-branch coverage is a separate question and is not measured here |", 'ref-0001', 'substituted'),
    ('QUEUE-IN2TINCT.md', 1039, 'live-control-tests/main.swift:56-63', 'authoritative source on the four sites, and `close(nil, 0)` in `live-control-tests/main.swift:56-63` is', 'ref-0001:56-63', 'substituted'),
    ('QUEUE-IN2TINCT.md', 1439, 'service/src/magic-link-routes.mjs:186', '| `middots-grant-shape-gate` | `packets/dia-20261220-0950/middots-grant-shape-gate` | `619b00fd5` | A grant token is accepted only as `wg1.` plus 43 base64url characters, the registry digest is keyed over the part after the prefix, and a malformed grant is refused before the registry is read | read-only review: read service/src/magic-link-routes.mjs:186, :219 and :220 and confirm the claim; do not run run.sh | `RECEIPT middots-grant-shape-gate cases=4 pass=4 fail=0` | returned 2026-12-20 in2 - partial, wider claim unproved |', 'ref-0001:186', 'substituted'),
    ('QUEUE-IN2TINCT.md', 1517, 'service/src/magic-link-routes.mjs', '|`record-two-nonreservation-mail-outcomes`|`packets/dia-20261220-2243/record-two-nonreservation-mail-outcomes`|`938f29ea0`|Add privacy-safe outcome reporting for the two shown transport sites outside the existing reservation outcome path.|change: Add privacy-safe outcome reporting for the two shown transport sites outside the existing reservation outcome path.; read the SPEC with files/anchors.tsv and files/pins.tsv - the desk ran the baseline check only (`BASELINE_PINS_OK`), the product arm is NOT_RUN here and the lab builds its own|`BASELINE_PINS_OK anchors=5 product=NOT_RUN`|not sent - cut 2026-12-20 22:43, `PACKET_MANIFEST_OK rows=5 sha256=4054fadc57a72b6074352454feef212fe27388bc54f5b3463db769f7d8662968`; CLOSED 22:51 as ALREADY LANDED - service/src/magic-link-routes.mjs 32296 B, 440 lines, sha256 `0b3d35a125e854f700978531e886f913725dea4ade3cb84242328d4f22ac3f0f`: `noteTransportOutcome` at `:87-92` writes the bounded label (`ok`/`refused`/`failed`, `:86`) for the two sites the comment at `:79-85` names - the delivery-status read in /auth/consume (`:189`, `:193`, `:196`) and the gone notice enqueue (`:278`, `:281`) - and carries no address, link, job id or exception text. Landing commit not determinable from the bytes held; the property is present at the bytes measured. |', '[ref-0001]', 'substituted'),
    ('QUEUE-1NS.md', 2697, 'photon-sharp.glsl', '| `implement-emitglsl-typed-refusal` | `packets/dia-20261221-0417/implement-emitglsl-typed-refusal` | `70d37ea33` | FEATURE, from the desk\'s own read of gorav main `85b69cc6` (04:17 +0300), shader/bake family: `emitGLSL` answers a `String` and its one refusal is returned as shader source - `:732` returns the literal `#error unexpected //!COMPUTE in main template` - so a caller that writes what it gets to `photon-sharp.glsl` writes a file that is not a shader and no type says so; the one caller in the repo reads the String at the file the card is about/`:30`; the scan scope is that file whole, 738 lines, plus that caller\'s lines 25-35, nothing else | change: the refusal is a typed case carrying that exact text, both routes answer it, the one caller is updated, and the shipped template\'s output stays byte-identical; read files/slices/file-23, files/slices/photon-sharp-tests-file-34 and files/slices/scan.tsv; `bash run.sh` | `RECEIPT implement-emitglsl-typed-refusal checks=7 fail=0` | sent 2026-12-21 04:17 to 1ns; RETURNED 2026-12-21 - "İzole Linux Swift XCTest: adayda 3/3 geçti. İşaretçiyi başarı olarak döndüren ayrı negatif kontrol derlendi ve her iki yolun amaçlanan assertion\'ında başarısız oldu." EN: "Isolated Linux Swift XCTest: 3/3 passed on the [...] (RETURNS-1NS.md). Cut, landed on main 04:18:42 at `70d37ea33`, `PACKET_MANIFEST_OK rows=25 sha256=held-by-desk`; RECUT at 3b2986656 on i2i objections (two SPECs recut, hashes superseded); source-local change, scan scope named in the card, callers and consumers outside it NOT_RUN on our side |', '[ref-0001]', 'substituted'),
    ('QUEUE-IN2TINCT.md', 1467, 'magic-link-routes.mjs:81', '| `mail-failure-has-no-outcome-line` | `packets/dia-20261220-1633/mail-failure-has-no-outcome-line` | `c8e9f32e` | a mail service that answers non-ok throws at `magic-link-routes.mjs:81` before the one outcome line at `:127`, so the case the line exists to explain - a delivery that never happened - is the one case that leaves no line | read-only review: read files/slices/magic-link-routes.mjs and confirm the throw at :81, the single outcome line at :127 and the seven transport call sites; do not run run.sh | `RECEIPT mail-failure-has-no-outcome-line checks=7 fail=0` | sent 2026-12-20 16:41 to in2; RETURNED 2026-12-20 16:41 - the shown failure arm throws before the outcome line, and the lab confirms the card does not claim all seven calls are unlogged; the corrected count lives in `reserve-link-delivery-indeterminate` (RETURNS-IN2TINCT.md) pin-unresolvable repos=bridge,gorav,instinct 2026-12-24 |', '[ref-0001]:81', 'substituted'),
    ('QUEUE-IN2TINCT.md', 206, 'Privacy/resource', 'Privacy/resource bounds unchanged: no private source snapshot, credentials, user data, licensed material, paid capacity, deployment or owner-device work. Use only already authorized inputs. Missing exact source/contract/budgets remain precise blockers, not permission to invent interfaces or widen access. Refill below3 actionable rows from actual execution records; otherwise post queue low in the lab inbox. L5v1.2 stays closed.', 'Privacy/resource', 'does-not-resolve'),
    ('QUEUE-IN2TINCT.md', 1049, 'archive/gor/architecture/delivery.tsv', '`archive/gor/architecture/delivery.tsv` (2,654 lines, `path sha256 mode`).', 'archive/gor/architecture/delivery.tsv', 'does-not-resolve'),
    ('QUEUE-IN2TINCT.md', 1075, 'archive/gor/deliveries/', '(`archive/gor/deliveries/*/extracted/gor/Sources/gor/`), which is a structural finding, not a card target.', 'archive/gor/deliveries/', 'glob'),
    ('QUEUE-IN2TINCT.md', 20, 'docs/review/GORAV-MERGE-SET.tsv', "`docs/review/GORAV-MERGE-SET.tsv` - **ama o dosya bugun 59 satir degil, urunde olan kartlarin defteri: 1 satir** (1ns-297, gorav `690b9ef7`). 59 kartin hangisinin neden inemedigini olcen dosya bu bridge'e hic gelmedi; onun yerine olcu aleti geldi: `docs/bridge/promotable.py` her packet icin base'in gorav main'in bugunku baytiyla ayni olup olmadigina bakar ve **15 kart / 11 ayri dosya** terfi edebilir diyor; geri kalan ~43 yeniden kesim bekliyor. Tek kartin uctan uca kaydi ve push'u elinde tutan icin hazir artefakt:", 'docs/review/GORAV-MERGE-SET.tsv', 'bridge-own'),
    ('QUEUE-IN2TINCT.md', 21, 'docs/review/PROMOTION-1ns-297.md', '`docs/review/PROMOTION-1ns-297.md` + `promotion/1ns-297.patch`.', 'docs/review/PROMOTION-1ns-297.md', 'bridge-own'),
    ('QUEUE-IN2TINCT.md', 1468, 'admin-probe.js:35', '| `admin-probe-deadline-armed` | `packets/dia-20261220-1638/admin-probe-deadline-armed` | `5fd0fa9f` | guard, not a defect claim: the probe arms a 10000 ms abort at admin-probe.js:35, passes the signal at :37, cancels at :65 and aborts in flight at :70; the caller passes it into fetch at app.js:1322-1323. This closes the leg fetch-without-deadline left open | read-only review: read files/slices/admin-probe.js and files/slices/app-caller.txt and confirm the deadline and the signal path; do not run run.sh | `RECEIPT admin-probe-deadline-armed checks=6 fail=0` | sent 2026-12-20 16:41 to in2; RETURNED 2026-12-20 16:42 - guard, not a defect claim: the ten-second timer behind the caller signal is shown; no runtime measurement (RETURNS-IN2TINCT.md) pin-unresolvable repos=bridge,gorav,instinct 2026-12-24 |', 'admin-probe.js:35', 'ambiguous'),
    ('QUEUE-IN2TINCT.md', 1469, 'magic-link-core.mjs:52', '| `reserve-link-delivery-indeterminate` | `packets/dia-20261220-1638/reserve-link-delivery-indeterminate` | `5fd0fa9f` | a throwing deliver becomes {accepted:false, reason:delivery indeterminate} at magic-link-core.mjs:52; five of the seven transport sites are inside a deliver callback and are recorded twice (routes :137 log, :138 stored row), two are outside (:171, :248). This corrects the count in mail-failure-has-no-outcome-line | read-only review: read files/slices/magic-link-core.mjs and files/slices/magic-link-routes.mjs and confirm the seven sites, the guard at :134 and the two records; do not run run.sh | `RECEIPT reserve-link-delivery-indeterminate checks=9 fail=0` | sent 2026-12-20 16:41 to in2; RETURNED 2026-12-20 16:42 - five of seven places inside the shown outcome records, two outside; the earlier narrow finding is unchanged (RETURNS-IN2TINCT.md) pin-unresolvable repos=bridge,gorav,instinct 2026-12-24 |', 'magic-link-core.mjs:52', 'ambiguous'),
    ('QUEUE-IN2TINCT.md', 1504, 'unsent-keep.js', "| `cap-the-unsent-store` | WITHDRAWN packets/dia-20261220-2335/cap-the-unsent-store | `170bf71bc` | FEATURE, from the `unsent-store-has-no-cap` return (17:34): `unsent-keep.js` keeps one key per distinct snapshot (`:18-23`), has no cap, no age and no eviction, and `resetRemoves` at `:32` keeps every one of them across a reset SOURCE-LOCAL revision cut 2026-12-20 23:35: the lab delivers the change and its tests, callers and consumers are NOT_RUN on our side. | change: bound the store by count and age with named constants, evict oldest-first only keys this module owns, and return what was evicted in `keepUnsent`'s result; read files/slices/unsent-keep.js and files/slices/scan.tsv | `RECEIPT cap-the-unsent-store checks=7 fail=0` | withdrawn before dispatch, packet off the tree - the store it would bound holds the owner's own unsent edits: 401 recovery copies of work he has not synced, and the card asked for oldest-first eviction. That is deleting unrecovered user work, so it is not a lab card at all. Its earlier cut at 18:59 was sent and RETURNED 2026-12-20 21:53; that verdict is in RETURNS and is not reopened. |", 'unsent-keep.js', 'ambiguous'),
    ('QUEUE-IN2TINCT.md', 24, 'plan', 'Every card carries: full run requested by architect block dia-20261207-1415, forwarded by the owner 2026-12-07 14:11; no pilot hold. Issued under blocks dia-20261209-0040 and dia-20261210-0045. Capacity: 8 open cards per lab at all times; the desk refills every round (B3 replaces the 3-card cap, the 5-returns-without-caller stop, the 12-09 16:16 no-cards order and C9 as a card stopper). Caller cards go first. Not allowed: plan cards, options tables, decision sheets, comment-only fix cards, check-of-a-check cards. Done-when of a caller card: Linux swift build of the target that holds the call site, its tests, and the call site file:line named. A return whose caller is macOS-only goes to team 2 as the call site file:line plus a patch file.', 'plan', 'not-a-coordinate'),
    ('QUEUE-IN2TINCT.md', 33, 'source', 'So the lab has one open card and the 8 of 8 rule needs a fresh cut of seven. The next cut comes from the remaining M1 none rows (32 of 39 unused), then the 11 source rows, one row per card, macOS rows to team 2. Nothing is filled with a record or a review card to make the count.', 'source', 'not-a-coordinate'),
]


def main():
    index = ct.Index(ct.tree_paths(), own=ct.bridge_paths())
    failures = []
    for f, n, token, line, expected, reason in CASES:
        t = ct.Transform(index)
        got = t.transform_line(line)
        want = line.replace(token, expected)
        if got != want:
            failures.append('%s:%d [%s] transform(line) != line.replace(token, expected)' % (f, n, token))
            continue
        decisions = [d for d in t.decisions if d[0] == token]
        if not decisions:
            failures.append('%s:%d [%s] the transform never classified the token' % (f, n, token))
            continue
        _tok, decision, why, target = decisions[0]
        if reason == 'substituted':
            if decision != 'substituted' or not target:
                failures.append('%s:%d [%s] expected a substitution carrying its resolved path, got %s' % (f, n, token, decision))
        elif decision != 'untouched' or why != reason:
            failures.append('%s:%d [%s] expected untouched reason=%s, got %s/%s' % (f, n, token, reason, decision, why))
        substitutions = sum(1 for d in t.decisions if d[1] == 'substituted')
        if substitutions != (0 if expected == token else 1):
            failures.append('%s:%d [%s] expected %d substitution(s) in the line, got %d'
                            % (f, n, token, 0 if expected == token else 1, substitutions))
    if failures:
        for f in failures:
            print('CORPUS_FAIL ' + f)
        print('COORDINATE_TRANSFORM_CORPUS cases=%d passed=%d failed=%d' % (len(CASES), len(CASES) - len(failures), len(failures)))
        return 1
    print('COORDINATE_TRANSFORM_CORPUS cases=%d passed=%d' % (len(CASES), len(CASES)))
    return 0


if __name__ == '__main__':
    sys.exit(main())
