#!/usr/bin/env python3
"""Source/document protection test (kaynak-pin regresyonu) for the IPTV top bar's live-search wiring - NOT a
behavior test. Pinned (Codemagic build 3 closure, mimar assignment 2026-11-26): IPTVTopBar declares the
onLiveSearch storage the two existing use sites reference (the 231 wiring and the 1633 debounce callback);
the live path is wired with epgEnabled: false (EPG stays Enter-only); typing debounces through a cancelled
0.3s work item; clearing the field is live too (the empty check guards only lastQuery, never the callback);
IME marked text pauses both the live callback and the command keys; a stale debounced callback is rejected by
the liveRevision guard plus a fresh field-text re-check; and Enter commits through commitSearch -> onSearch(q,
epgEnabled), never through the live callback. Each mutant below turns the checks RED. AppKit runtime (real
debounce timing, IME sessions, Enter) is NOT_RUN on Linux; the native compile verdict is Codemagic's."""
import pathlib, sys

R = pathlib.Path(__file__).resolve().parents[2]
IPTV = 'Sources/gor/Media/IPTV.swift'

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

def check(src):
    """Raise AssertionError when the live-search wiring contract is not intact in the given IPTV.swift."""
    topbar = body_of(src, 'final class IPTVTopBar: NSView, NSTextFieldDelegate {')
    assert 'var onLiveSearch: ((String) -> Void)?' in topbar, 'IPTVTopBar must declare the onLiveSearch storage its wiring and debounce callback use'
    assert 'topBar.onLiveSearch = { [weak self] q in self?.applySearch(q, epgEnabled: false) }' in src, 'the live path must be wired with epgEnabled: false: EPG stays Enter-only'
    change = body_of(src, 'func controlTextDidChange(_ notification: Notification)')
    assert 'cancelLiveSearch()' in change, 'typing must cancel the pending debounced work before scheduling anew'
    assert 'DispatchQueue.main.asyncAfter(deadline: .now() + 0.3, execute: work)' in change, 'the live callback must be debounced (0.3s work item)'
    assert 'editor.hasMarkedText() { return }' in change, 'IME marked text must pause the live callback'
    assert 'self.liveRevision == revision' in change, 'a stale debounced callback must be rejected by the liveRevision guard'
    assert 'self.titleField.stringValue.trimmingCharacters(in: .whitespaces) == query' in change, 'a stale debounced callback must be rejected by a fresh field-text re-check'
    assert 'self.onLiveSearch?(query)' in change, 'the debounced work must fire the live callback'
    assert 'guard !query.isEmpty' not in change, 'clearing the field is live too: the empty check may never gate the callback'
    assert 'if !query.isEmpty { self.lastQuery = query }' in change, 'the empty check guards only the lastQuery memory, not the callback'
    cancel = body_of(src, 'private func cancelLiveSearch()')
    assert 'liveRevision &+= 1' in cancel and 'liveWork?.cancel()' in cancel, 'cancelLiveSearch must both bump the revision and cancel the work item'
    commit = body_of(src, '@objc private func commitSearch()')
    assert 'onSearch?(q, epgEnabled)' in commit, 'Enter must commit through onSearch(q, epgEnabled)'
    assert 'onLiveSearch' not in commit, 'Enter must never fire the live callback (EPG commit is the separate onSearch path)'
    command = body_of(src, 'doCommandBy selector: Selector) -> Bool')
    assert '!textView.hasMarkedText()' in command, 'IME marked text must pause the command keys (Enter/Esc)'
    assert '#selector(NSResponder.insertNewline(_:)) { commitSearch(); return true }' in command, 'Enter must route to commitSearch'

def red(name, src):
    try:
        check(src)
    except AssertionError:
        print('PASS mutant RED:', name)
        return
    raise AssertionError('mutant accepted: ' + name)

def main(root):
    src = (root / IPTV).read_text()
    check(src)
    print('PASS IPTV live-search wiring source guard: declared storage, debounce, empty-is-live, IME pause, stale rejection, Enter/EPG split')
    red('storage undeclared', src.replace('    var onLiveSearch: ((String) -> Void)?\n', ''))
    red('live path commits EPG', src.replace('self?.applySearch(q, epgEnabled: false) }', 'self?.applySearch(q, epgEnabled: epgEnabled) }'))
    red('debounce removed', src.replace('DispatchQueue.main.asyncAfter(deadline: .now() + 0.3, execute: work)', 'work.perform()'))
    red('IME pause lost', src.replace('if let editor = field.currentEditor() as? NSTextView, editor.hasMarkedText() { return }', ''))
    red('stale callback accepted', src.replace('guard let self, self.inlineEditing, self.liveRevision == revision,', 'guard let self, self.inlineEditing,'))
    red('empty clearing silenced', src.replace('if !query.isEmpty { self.lastQuery = query }\n            self.onLiveSearch?(query)', 'guard !query.isEmpty else { return }\n            self.lastQuery = query\n            self.onLiveSearch?(query)'))
    red('Enter fires live callback', src.replace('onSearch?(q, epgEnabled)', 'onLiveSearch?(q)'))
    print('PASS all 7 mutants RED')

if __name__ == '__main__':
    main(pathlib.Path(sys.argv[1]) if len(sys.argv) > 1 else R)
