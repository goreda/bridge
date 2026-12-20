#!/usr/bin/env python3
"""Source/document protection test (kaynak-pin regresyonu) for the ExportAsSeenPreflight.runAsync timeout vs
late-result contract - NOT a behavior test: it pins the contract's source and documentation shape so a later edit
cannot silently drop it. Pinned: exactly one result is delivered; when the work outlasts timeoutSeconds the caller
gets a typed refusal and the late result is dropped; the blocked adapter call itself is never cancelled; the
panel's own timeout is 150 s. NOT_RUN here (mimar ruling 2026-11-26): the 6+5 s budget interplay at runtime, work
cancellation / child-process cleanup, and runtime exactly-once delivery.
Each mutant below turns the checks RED. Source pins are brace-balance bound to runAsync/OnceFlag/present, never
to a fixed character window."""
import pathlib, sys

R = pathlib.Path(__file__).resolve().parents[2]
PREFLIGHT = 'Sources/gor/Export/UI.swift'
APP = 'Sources/gor/Export/UI.swift'

def body_of(src, anchor):
    """The brace-balanced body of the member whose declaration starts at anchor."""
    i = src.index(anchor)
    open_ = src.index('{', i)
    depth, j = 0, open_
    while j < len(src):
        ch = src[j]
        if ch == '{':
            depth += 1
        elif ch == '}':
            depth -= 1
            if depth == 0:
                return src[open_:j + 1]
        j += 1
    raise AssertionError('unbalanced braces after ' + anchor)

def check(pre, app):
    """Raise AssertionError when the timeout/late-drop contract is not intact in the given sources."""
    # The behaviour contract is documented at the seam: exactly one result, late result dropped, no cancellation.
    doc_anchor = pre.index('public static func runAsync(')
    doc = pre[:doc_anchor]
    for phrase in ('delivers exactly one result', 'the late result is dropped', 'NOT cancelled'):
        assert phrase in doc, 'runAsync doc lost its contract phrase: ' + phrase
    body = body_of(pre, 'public static func runAsync(')
    assert 'let once = OnceFlag()' in body, 'runAsync lost its exactly-once flag'
    # Work completion delivers only when it claims the flag first: after a timeout the late result is dropped.
    assert 'deliver.async { if once.claim() { completion(r) } }' in body, 'work result delivery is not once-guarded (late result could double-deliver)'
    # The timeout arm exists, fires after timeoutSeconds on the delivery queue, and is once-guarded too.
    assert 'deliver.asyncAfter(deadline: .now() + timeoutSeconds)' in body, 'timeout arm lost or its deadline no longer tracks timeoutSeconds'
    assert body.count('if once.claim()') == 2, 'exactly two once-guarded delivery paths (work + timeout)'
    # The timeout answer is a typed refusal with nothing started, never a fake result or an untyped failure.
    assert '.incompleteLook(' in body and 'nothing was started' in body and 'job: nil' in body, 'timeout must answer a typed refusal with nothing started'
    # The blocked adapter call is NOT cancelled: no cancellation API may appear in runAsync.
    assert '.cancel(' not in body and 'DispatchWorkItem' not in body, 'the blocked adapter call must never be cancelled'
    # The flag itself is lock-guarded exactly-once, INCLUDING the branch that refuses a repeat claim.
    flag = body_of(pre, 'private final class OnceFlag')
    assert 'NSLock' in flag and 'lock.lock(); defer { lock.unlock() };' in flag, 'OnceFlag is not lock-guarded'
    assert 'if taken { return false }' in flag, 'OnceFlag lost the branch that refuses a repeat claim'
    assert 'taken = true; return true' in flag, 'OnceFlag lost its first-claim grant'
    # The panel's own timeout is 150 s, pinned inside the present() body only (a decoy elsewhere must not satisfy it).
    present = body_of(app, 'static func present(controller: PPController?)')
    assert 'ExportAsSeenPreflight.runAsync(' in present and 'timeoutSeconds: 150' in present, 'present() no longer runs the preflight with timeoutSeconds: 150'

def red(name, pre, app):
    try:
        check(pre, app)
    except AssertionError:
        print('PASS mutant RED:', name)
        return
    raise AssertionError('mutant accepted: ' + name)

def main(root):
    pre = (root / PREFLIGHT).read_text()
    app = (root / APP).read_text()
    check(pre, app)
    print('PASS runAsync timeout/late-drop source guard: once-guarded delivery, typed refusal, late drop, no cancel, repeat-claim refusal, doc pinned, panel timeout 150 s')
    red('late result delivered after timeout', pre.replace('deliver.async { if once.claim() { completion(r) } }', 'deliver.async { completion(r) }'), app)
    red('timeout never fires', pre.replace('deadline: .now() + timeoutSeconds', 'deadline: .distantFuture'), app)
    red('untyped timeout answer', pre.replace('job: nil, refusal: .incompleteLook', 'job: nil, refusal: nil'), app)
    red('blocked call cancelled', pre.replace('deliver.asyncAfter(deadline: .now() + timeoutSeconds) {', 'deliver.asyncAfter(deadline: .now() + timeoutSeconds) { work.cancel()'), app)
    red('unguarded once flag', pre.replace('lock.lock(); defer { lock.unlock() }; ', ''), app)
    red('doc contract lost', pre.replace('the late result is dropped', ''), app)
    red('panel timeout drifted', pre, app.replace('timeoutSeconds: 150', 'timeoutSeconds: 30'))
    red('repeat claim granted', pre.replace('if taken { return false }; ', ''), app)
    print('PASS all 8 mutants RED')

if __name__ == '__main__':
    main(pathlib.Path(sys.argv[1]) if len(sys.argv) > 1 else R)
