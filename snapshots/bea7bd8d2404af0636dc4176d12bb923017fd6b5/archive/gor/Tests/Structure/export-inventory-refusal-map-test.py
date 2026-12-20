#!/usr/bin/env python3
"""Source/document protection test (kaynak-pin regresyonu) for the typed stream-inventory refusal map (mimar
ruling 2026-11-26) - NOT a behavior test. Pinned: the adapter protocol's streamInventory is `throws`; App rethrows
the Picture owner's typed measurement refusals (never `try?`-flattened to nil) with its own independently observed
expected identity and primaryVideoIndex nil (primary unknown, never the 0 constant); the preflight maps
sourceChanged / probeUnavailable / deadlineExceeded / cancelled to their OWN ExportRefusal cases plus a typed
general arm, and the nil-only path keeps .streamSizeUnresolved; the five refusal cases carry descriptions.
The preserved distinction (no collapse into one nil) is what every mutant below attacks; each must turn RED.
Runtime mapping on Mac is NOT_RUN (gorTests are Darwin-only)."""
import pathlib, sys

R = pathlib.Path(__file__).resolve().parents[2]
ADAPTER = 'Sources/gor/Export/UI.swift'
PREFLIGHT = 'Sources/gor/Export/UI.swift'
REFUSAL = 'Sources/gor/Export/Job.swift'
APP = 'Sources/gor/Export/UI.swift'

def body_of(src, anchor):
    i = src.index(anchor)
    # merged Export station files: skip protocol requirements (no body on the declaration line) and take the first definition
    while not src[i:].split('\n', 1)[0].rstrip().endswith('{'):
        i = src.index(anchor, i + 1)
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

def check(adapter, pre, refusal, app):
    """Raise AssertionError when the typed refusal map is not intact in the given sources."""
    # The seam is typed: the protocol method throws; the nil answer stays only "no measurement available".
    assert 'func streamInventory(for path: String) throws -> [ExportSourceStream]?' in adapter, 'adapter protocol lost the typed (throws) inventory seam'
    # App: independent expected identity, primary unknown, measurement budget owned by App, typed rethrow.
    body = body_of(app, 'func streamInventory(for path: String) throws')
    assert 'guard let observed = fileIdentity(path), observed.bytes >= 0 else { return nil }' in body, 'App lost its own independent identity observation'
    assert 'SourceIdentity(device: observed.device, inode: observed.inode, size: UInt64(observed.bytes), mtimeNanos: observed.mtimeNs)' in body, 'expected identity is not built from the independent observation'
    assert 'try StreamInventoryProbe.measureForExport(' in body, 'App must rethrow the typed measurement (try), not swallow it'
    assert 'try?' not in body, 'App must never flatten a typed refusal to nil'
    assert 'primaryVideoIndex: nil' in body and 'primaryVideoIndex: 0' not in body, 'primary stays nil (unknown); the 0 constant is never stamped'
    assert 'seconds: 6' in body, 'the measurement/probe budget (6 s) is owned by App'
    # Preflight: every named typed outcome keeps its own refusal; only the nil path stays unresolved.
    assert 'catch let e as InventoryRefusal' in pre, 'preflight lost the typed inventory catch'
    for case, mapped in (('sourceChanged', 'inventorySourceChanged'), ('probeUnavailable', 'inventoryProbeUnavailable'),
                         ('deadlineExceeded', 'inventoryDeadline'), ('cancelled', 'inventoryCancelled')):
        assert 'case .%s: inventoryError = .%s(path)' % (case, mapped) in pre, 'preflight no longer maps .%s to .%s' % (case, mapped)
    assert 'default: inventoryError = .inventoryMeasurementFailed(String(describing: e))' in pre, 'preflight lost the typed general arm'
    assert 'fail(inventoryError ?? .streamSizeUnresolved("inventory"))' in pre, 'the nil-only path must keep .streamSizeUnresolved and typed errors must win'
    # The refusals exist and are describable.
    for c in ('inventorySourceChanged', 'inventoryProbeUnavailable', 'inventoryDeadline', 'inventoryCancelled', 'inventoryMeasurementFailed'):
        assert ('case %s(String)' % c) in refusal, 'ExportRefusal lost case ' + c
        assert ('case .%s(' % c) in refusal, 'ExportRefusal lost the description of ' + c

def red(name, *srcs):
    try:
        check(*srcs)
    except AssertionError:
        print('PASS mutant RED:', name)
        return
    raise AssertionError('mutant accepted: ' + name)

def main(root):
    adapter = (root / ADAPTER).read_text()
    pre = (root / PREFLIGHT).read_text()
    refusal = (root / REFUSAL).read_text()
    app = (root / APP).read_text()
    app = app[app.index('// MARK: - ExportAsSeenAction.swift'):]   # Export station: App origin section of the merged UI.swift
    check(adapter, pre, refusal, app)
    print('PASS typed inventory refusal map: throws seam, App rethrow + independent identity + primary nil, four named mappings + general arm, nil stays unresolved')
    red('typed refusal flattened to nil', adapter, pre, refusal, app.replace('return try StreamInventoryProbe.measureForExport(', 'return try? StreamInventoryProbe.measureForExport('))
    red('primary 0 stamped', adapter, pre, refusal, app.replace('primaryVideoIndex: nil', 'primaryVideoIndex: 0'))
    red('probeUnavailable mapping lost', adapter, pre.replace('case .probeUnavailable: inventoryError = .inventoryProbeUnavailable(path)\n', ''), refusal, app)
    red('all outcomes collapsed to unresolved', adapter, pre.replace('fail(inventoryError ?? .streamSizeUnresolved("inventory"))', 'fail(.streamSizeUnresolved("inventory"))'), refusal, app)
    red('seam lost throws', adapter.replace('func streamInventory(for path: String) throws -> [ExportSourceStream]?', 'func streamInventory(for path: String) -> [ExportSourceStream]?'), pre, refusal, app)
    red('refusal case removed', adapter, pre, refusal.replace('case inventoryDeadline(String)\n', ''), app)
    red('independent observation lost', adapter, pre, refusal, app.replace('guard let observed = fileIdentity(path), observed.bytes >= 0 else { return nil }', 'guard let observed = fileIdentity(path) else { return nil }'))
    print('PASS all 7 mutants RED')

if __name__ == '__main__':
    main(pathlib.Path(sys.argv[1]) if len(sys.argv) > 1 else R)
