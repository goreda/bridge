#!/usr/bin/env python3
"""Source/document protection test (kaynak-pin regresyonu) for the v12m consumer latch in
ExportAsSeenAction - NOT a behavior test. Pinned (Codemagic build 4 closure): acceptedLoadAndReceipt()
returns the tuple (identity: PPController.SourceSnapshot, receipt: PhotonProducerReceipt?), so the latch
must read the identity through pair.identity - never bare pair.session/opening/path (the build-4 error
class); and SourceSnapshot members are optionals while ExportAcceptedIdentity takes non-optionals, so the
identity is unwrapped ONCE in the guard (a pending/partial identity means no latch: explicit unknown,
fail-closed - never a force-unwrap, never a default). The receipt mapping (runId / loadGenKnown -> LoadGen
/ loadPath) is carried losslessly. Each mutant below turns the checks RED. Native compile verdict is
Codemagic's; the member-access/optionality class is proven on Linux by the verbatim-block harness."""
import pathlib, sys

R = pathlib.Path(__file__).resolve().parents[2]
APP = 'Sources/gor/Export/UI.swift'

def body_of(src, anchor):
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

def latch_block(src):
    i = src.index('if let pair = c.acceptedLoadAndReceipt()')
    open_ = src.index('{', i)
    depth, j = 0, open_
    while j < len(src):
        ch = src[j]
        if ch == '{':
            depth += 1
        elif ch == '}':
            depth -= 1
            if depth == 0:
                return src[i:j + 1]
        j += 1
    raise AssertionError('unbalanced latch block')

def check(src):
    """Raise AssertionError when the consumer-latch contract is not intact in the given source."""
    block = latch_block(src)
    assert 'let r = pair.receipt' in block, 'the receipt half of the tuple must be unwrapped'
    for bare in ('pair.session', 'pair.opening', 'pair.path'):
        assert bare not in block, 'build-4 class: the tuple has no flat members; read pair.identity.' + bare.split('.')[1] + ' instead'
    assert 'let s = pair.identity.session, let o = pair.identity.opening, let p = pair.identity.path' in block, 'the optional identity members must be unwrapped once in the guard (pending identity = no latch, fail-closed)'
    assert 'pair.identity!' not in block and '!' not in block.split('\n')[0].replace('!=', ''), 'never force-unwrap the identity'
    assert 'PhotonLoadReceipt(runId: r.runId, loadGen: r.loadGenKnown.map(PhotonLoadReceipt.LoadGen.known) ?? .unknown, loadPath: r.loadPath)' in block, 'the receipt mapping must be carried losslessly'
    assert 'HostSourceSnapshot(pending: false, session: s, opening: o, path: p)' in block, 'the latch fence gets the unwrapped identity'
    assert 'acceptedIdentity = ExportAcceptedIdentity(session: s, opening: o, path: p)' in block, 'the accepted identity is published only from the unwrapped triple'
    assert '??' not in block.replace('?? .unknown', ''), 'no default substitution for a missing identity: explicit unknown only'

def red(name, src):
    try:
        check(src)
    except AssertionError:
        print('PASS mutant RED:', name)
        return
    raise AssertionError('mutant accepted: ' + name)

def main(root):
    src = (root / APP).read_text()
    check(src)
    print('PASS consumer-latch source guard: pair.identity access, single guard unwrap, lossless receipt mapping, fail-closed pending identity')
    red('bare tuple member (build 4)', src.replace('let s = pair.identity.session, let o = pair.identity.opening, let p = pair.identity.path', 'let s = pair.session, let o = pair.opening, let p = pair.path'))
    red('unwrap dropped from guard', src.replace('if let pair = c.acceptedLoadAndReceipt(), let r = pair.receipt,\n           let s = pair.identity.session, let o = pair.identity.opening, let p = pair.identity.path {', 'if let pair = c.acceptedLoadAndReceipt(), let r = pair.receipt {'))
    red('force-unwrapped identity', src.replace('let s = pair.identity.session', 'let s = pair.identity.session!'))
    red('defaulted identity', src.replace('let p = pair.identity.path', 'let p = pair.identity.path ?? "unknown"'))
    red('receipt mapping relabelled', src.replace('r.loadGenKnown.map(PhotonLoadReceipt.LoadGen.known) ?? .unknown', '.unknown'))
    print('PASS all 5 mutants RED')

if __name__ == '__main__':
    main(pathlib.Path(sys.argv[1]) if len(sys.argv) > 1 else R)
