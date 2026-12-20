#!/usr/bin/env python3
"""Source/document protection test (kaynak-pin regresyonu) for the export panel's Start wiring (the modal leg) -
NOT a behavior test. Pinned: the Start button (second) drives ONLY the controller's typed seam
(exportStartFromPanel(result:onTerminal:)); the modal choice is captured (never discarded); the decision is
surfaced typed when it is not .started; the terminal outcome is bound to main delivery; a nil controller answers
the typed .noProvider; the stopped/failed terminal arms bind the kept partial path and show it to the user
(mimar note, 2026-11-26: never hide a retained partial); and the App side never touches the raw run stack (owner
queue, wire lines, backend factory, source, runner). Each mutant below turns the checks RED. Mac runtime/modal
behaviour is NOT_RUN (AppKit, Darwin-only)."""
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

def check(app):
    """Raise AssertionError when the Start wiring contract is not intact in the given source."""
    present = body_of(app, 'static func present(controller: PPController?)')
    assert '	choice = alert.runModal()'.lstrip() in present and 'var choice = NSApplication.ModalResponse.alertSecondButtonReturn' in present, 'the modal choice must be captured (a ready plan starts directly: the default choice is Start), never discarded'
    assert 'guard choice == .alertSecondButtonReturn else {' in present, 'Start is the second button: the wiring must key on .alertSecondButtonReturn'
    assert 'exportStartFromPanel(result: result, onTerminal:' in present, 'Start must go through the controller typed seam with the preflight result'
    assert 'DispatchQueue.main.async { ExportAsSeenAction.presentTerminal(terminal, controller: controller) }' in present, 'the terminal outcome must be bound to main delivery'
    assert '?? .noProvider' in present, 'a nil controller must answer the typed .noProvider, never a crash or a fake start'
    assert 'ExportAsSeenAction.presentStartDecision(decision, controller: controller)' in present, 'a non-started decision must be surfaced typed'
    for banned in ('persistentConnection', 'ownerQueue', 'enqueueExportLine', 'dropExportRun', 'makeBackend',
                   'ExportLibavBackend', 'workQueue', 'ExportStartOperation.production', 'ExportControllerLegs'):
        assert banned not in present, 'the App must never see the raw run stack: found ' + banned
    decision = body_of(app, 'private static func presentStartDecision(')
    for case in ('.alreadyRunning', '.tearingDown', '.noPlan', '.noProvider'):
        assert 'case %s:' % case in decision, 'presentStartDecision lost the typed case ' + case
    terminal = body_of(app, 'private static func presentTerminal(')
    for frag in ('case .refused(let r)', 'case .cancelledBeforeRun', 'case .finished(.published(', 'case .finished(.stopped(', 'case .finished(.failed('):
        assert frag in terminal, 'presentTerminal lost the typed arm ' + frag
    assert 'case .finished(.stopped(let reason, let partial, let bytes))' in terminal, 'the stopped arm must bind the partial path, never discard it'
    assert 'case .finished(.failed(let failure, let partial, let bytes))' in terminal, 'the failed arm must bind the partial path, never discard it'
    assert terminal.count('if let partial = partial { text += " Partial file kept at: \\(partial)"; revealPath = partial }') == 2, 'a kept partial path must be shown to the user on both stopped and failed'
    assert 'text +=' not in terminal or 'var text: String' in terminal, 'the terminal formatter appends the partial suffix: its binding must be mutable (var), never let'

def red(name, app):
    try:
        check(app)
    except AssertionError:
        print('PASS mutant RED:', name)
        return
    raise AssertionError('mutant accepted: ' + name)

def main(root):
    app = (root / APP).read_text()
    check(app)
    print('PASS Start wiring source guard: captured modal choice, second-button key, typed seam, main-bound terminal, typed decisions, no raw run stack')
    red('modal choice discarded', app.replace('choice = alert.runModal()', '_ = alert.runModal()'))
    red('wrong button keyed', app.replace('.alertSecondButtonReturn', '.alertFirstButtonReturn'))
    red('terminal delivered off-main', app.replace('DispatchQueue.main.async { ExportAsSeenAction.presentTerminal(terminal, controller: controller) }', 'ExportAsSeenAction.presentTerminal(terminal)'))
    red('decision swallowed', app.replace('ExportAsSeenAction.presentStartDecision(decision, controller: controller)\n', ''))
    red('nil controller fakes a start', app.replace('?? .noProvider', '?? .started'))
    red('raw run stack in App', app.replace('guard choice == .alertSecondButtonReturn else { note("dismissed", "export panel closed without Start", controller: controller); return }', 'guard choice == .alertSecondButtonReturn else { note("dismissed", "export panel closed without Start", controller: controller); return }; _ = persistentConnection.self'))
    red('partial hidden on stop', app.replace('if let partial = partial { text += " Partial file kept at: \\(partial)"; revealPath = partial }', '', 1))
    red('partial binding discarded on failed', app.replace('case .finished(.failed(let failure, let partial, let bytes))', 'case .finished(.failed(let failure, _, let bytes))'))
    red('appending formatter bound with let', app.replace('var text: String', 'let text: String'))
    print('PASS all 9 mutants RED')

if __name__ == '__main__':
    main(pathlib.Path(sys.argv[1]) if len(sys.argv) > 1 else R)
