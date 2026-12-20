#!/usr/bin/env python3
"""Source/document protection test (kaynak-pin regresyonu) for the typed capability seam (Lane E,
ruling 2026-11-26) - NOT a behavior test. Pinned: the seam declares the three legs (encoder linked, start
provider assigned, frame/seal channel) each present-or-reason (.absent always
carries a reason); startCapable is derived, never a static true; the unbound default reports today's real
absent reasons; the panel shows the absent legs with their reasons in the EXISTING panel style (Lane A amendment: startCapable = all four legs, snapshot/refresh protocol, evidence map on present legs) (standing
order 22:08: "Not ready: name (reason); ..." mirrors "Not available yet: a; b" at ExportPanelModel.swift,
the parenthesized "Export (not ready)" mirrors "Export (no encoder)", the closer sentence is verbatim);
present() reads capability through the controller's typed read, never a probe-derived encoder .ready; the
composition root really assigns the Start provider (fail-closed skeleton: no encoder evidence or no builder
= nil = typed .noProvider). Each mutant below turns the checks RED. Panel/model runtime and the native
capability conformance are NOT_RUN on Linux (XCTest + AppKit + Lane A binding are Mac-side)."""
import re, pathlib, re, sys

R = pathlib.Path(__file__).resolve().parents[2]
SEAM = 'Sources/gor/Export/Encoding.swift'
MODEL = 'Sources/gor/Export/UI.swift'
APP = 'Sources/gor/Export/UI.swift'
DELEGATE = 'Sources/gor/App/AppDelegate.swift'
CTRL = 'Sources/gor/Player/PPController.swift'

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

def check(root):
    """Raise AssertionError when the capability-seam contract is not intact."""
    merged = (root / SEAM).read_text()
    # 199ee: the seam is the ExportCapability.swift block of the merged ExportEncoder.swift; the other merged bodies are not the seam.
    b0 = merged.index('// MARK: - ExportCapability.swift\n') + len('// MARK: - ExportCapability.swift\n')
    e0 = re.search(r'\n// MARK: - \S+\.swift\n', merged[b0:])
    seam = merged[b0:b0 + e0.start() + 1] if e0 else merged[b0:]
    assert seam.startswith('// Picture/ExportCapability.swift\n'), 'Picture file header convention (path line first)'
    assert '// Uses: none\n// Engine: none' in seam, 'Picture file header convention (Uses/Engine lines)'
    assert 'case present([String: String])' in seam, 'a present leg carries the small evidence map (empty allowed)'
    assert 'case absent(String)' in seam, '.absent must always carry the real reason'
    for leg in ('let encoderLinked: ExportCapabilityLeg', 'let startProviderAssigned: ExportCapabilityLeg',
                'let frameSealChannel: ExportCapabilityLeg'):
        assert leg in seam, 'the snapshot lost the leg: ' + leg
    assert 'var cachedSnapshot: ExportCapability { get }' in seam, 'UI reads the cached snapshot only (Lane A amendment: no I/O on UI reads)'
    assert 'func refresh(deliverOnMain: @escaping (ExportCapability) -> Void)' in seam, 'refresh recomputes off-main and replaces the cache'
    assert 'DispatchQueue' not in seam, 'the seam file itself does no queue work: no I/O on reads, off-main compute is the conformer\'s duty'
    cap = body_of(seam, 'public var startCapable: Bool')
    assert 'encoderLinked.isPresent && startProviderAssigned.isPresent && frameSealChannel.isPresent' in cap, 'startCapable requires ALL THREE legs (Lane A amendment; 199el: no leg without a producer)'
    assert 'true' not in cap.replace('isPresent', ''), 'startCapable must never be a static true'
    for reason in re.findall(r'\.absent\("([^"]+)"\)', seam):
        assert reason and reason[0].islower() and not reason.endswith('.'), 'absent reasons are lowercase fragments (panel item style): ' + reason
    model = (root / MODEL).read_text()
    assert 'public init(result: ExportPreflightResult, capability: ExportCapability)' in model, 'the panel takes the typed capability state'
    assert '"Not ready: " + absent.map' in model and 'joined(separator: "; ")' in model, 'the absent legs show in the existing "Not available yet:" list style'
    assert '"Export (not ready)"' in model, 'the disabled title keeps the parenthesized-qualifier convention'
    assert 'startEnabled = result.job != nil && capability.startCapable' in model, 'Start must key on the typed capability, never a probe impression'
    assert 'encoder == .ready' not in model, 'the ready impression is gone from the panel'
    app = (root / APP).read_text()
    present = body_of(app, 'static func present(controller: PPController?)')
    assert 'controller?.exportCapabilitySnapshot()' in present, 'present() must read the cached typed capability snapshot'
    assert 'exportEncoderState' not in present, 'present() must not key the panel on the probe-derived encoder state'
    install = body_of(app, 'static func installStartProvider(')
    assert 'guard snap.startCapable, let build = build else {' in install, 'the provider is fail-closed: not all-three-legs or no builder = nil'
    assert 'controller.exportStartProvider = ' in install, 'the composition root assignment goes to the real cell'
    delegate = (root / DELEGATE).read_text()
    assert 'ExportAsSeenAction.installStartProvider(on: ctrl,' in delegate, 'the root really assigns the Start provider (installExportComposition)'
    # every AppDelegate site that builds the player controller installs the composition (a controller without it answers the unbound default)
    sites = len(re.findall(r'PPController\(frame: [^\n]*ipcPath: (?:self\.)?ipcPath\)', delegate))
    assert delegate.count('installExportComposition(on:') == sites, 'each controller site must call installExportComposition (sites=%d)' % sites
    ctrl = (root / CTRL).read_text()
    assert 'UnboundExportCapability(providerAssigned: exportStartProviderCell.value != nil)' in ctrl, 'the provider leg reflects the real cell'
    assert 'func exportCapabilitySnapshot() -> ExportCapability' in ctrl, 'the controller exposes the I/O-free snapshot read'

def red(root, name, path, old, new):
    p = root / path
    src = p.read_text()
    assert old in src, 'mutant anchor missing: ' + name
    (root / (path + '.mut')).parent.mkdir(exist_ok=True)
    import shutil, tempfile
    tmp = pathlib.Path(tempfile.mkdtemp())
    shutil.copytree(root, tmp / 'tree', dirs_exist_ok=True)
    mp = tmp / 'tree' / path
    mp.write_text(src.replace(old, new))
    try:
        check(tmp / 'tree')
    except AssertionError:
        print('PASS mutant RED:', name)
        return
    raise AssertionError('mutant accepted: ' + name)

def main(root):
    check(root)
    print('PASS capability seam source guard: three reason-carrying legs, derived startCapable, real-state panel, fail-closed provider, root assignment')
    red(root, 'static true startCapable', SEAM, 'encoderLinked.isPresent && startProviderAssigned.isPresent && frameSealChannel.isPresent', 'true')
    red(root, 'two legs suffice', SEAM, ' && frameSealChannel.isPresent', '')
    red(root, 'reason-less absent', SEAM, 'case absent(String)', 'case absent')
    red(root, 'provider without guard', APP, 'guard snap.startCapable, let build = build else {', 'guard let build = build else {')
    red(root, 'panel hides the reasons', MODEL, 'if !absent.isEmpty { l.append("Not ready: " + absent.map { "\\($0.name) (\\($0.reason))" }.joined(separator: "; ")) }\n        ', '')
    red(root, 'ready impression back', MODEL, 'startEnabled = result.job != nil && capability.startCapable', 'startEnabled = result.job != nil')
    red(root, 'probe-derived panel state', APP, 'controller?.exportCapabilitySnapshot()', 'controller?.exportCapabilitySnapshot() /* was exportEncoderState */')
    red(root, 'I/O on the UI read', SEAM, 'public var cachedSnapshot: ExportCapability {', 'public var cachedSnapshot: ExportCapability { let q = DispatchQueue.main; _ = q;')
    print('PASS all 8 mutants RED')

if __name__ == '__main__':
    main(pathlib.Path(sys.argv[1]) if len(sys.argv) > 1 else R)
