#!/usr/bin/env python3
"""Encode menu convention test (source-level; pixel inspection NOT_RUN without macOS).
Pins the owner's 22:15 layout text: lowercase labels, 'encode' title, dimmed 'settings' heading, no archive wording."""
import re, sys, pathlib
root = pathlib.Path(sys.argv[1] if len(sys.argv) > 1 else '.')
menu = (root / 'Sources/gor/Export/UI.swift').read_text()
act = (root / 'Sources/gor/Export/UI.swift').read_text()
fail = []
def need(c, m):
    if not c: fail.append(m)
for name, val in [('menuTitle', 'encode'), ('exportTitle', 'export'), ('settingsHeadingTitle', 'settings')]:
    need(re.search(r'static let %s\s*=\s*"%s"' % (name, val), menu), name + ' must be exactly "%s"' % val)
need('"crf \\(c)"' in menu, 'crf label must be lowercase "crf N"')
need('.lowercased()' in menu, 'resolution labels must be lowercased')
need('case .crf' in menu and '"gor"' in menu, 'gor quality row missing')
code = re.sub(r'(?m)^\s*//.*$', '', menu)
need(not re.search(r'(?i)archive', code), 'no archive wording in ExportMenu.swift code')
for lit in re.findall(r'title:\s*"([^"]+)"', code + act):
    need(lit == lit.lower(), 'menu title literal not lowercase: %r' % lit)
need(not re.search(r'(?i)archive', ''.join(re.findall(r'(?m)^[^/\n]*(?:NSMenuItem|title:)[^\n]*', act))), 'no archive wording in menu install code')
need('Export As Seen' not in ''.join(re.findall(r'(?m)^[^/\n]*NSMenuItem[^\n]*', act)), 'old "Export As Seen" label must not be a menu item')
if fail:
    print('FAIL'); [print(' -', f) for f in fail]; sys.exit(1)
print('PASS encode-menu-convention-test')
