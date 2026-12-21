#!/usr/bin/env python3
def gor_src(name):
    """Resolve a product Swift source by content, never by stored path (Step-0 harness rule):
    unique basename, else unique `// MARK: - <name>` fold section, else unique fold header
    comment, else unique principal-type definition. Raises with candidates, never guesses."""
    import pathlib as _p, re as _r
    d = _p.Path(__file__).resolve().parent
    while not (d/'Sources/gor').is_dir():
        assert d != d.parent, 'Sources/gor not found above '+str(__file__)
        d = d.parent
    files = list((d/'Sources/gor').rglob('*.swift'))
    hits = [p for p in files if p.name == name]
    if len(hits) != 1:
        texts = {p: p.read_text(errors='ignore') for p in files}
        pats = [lambda t: ('// MARK: - '+name) in t,
                lambda t: _r.search(r'(?m)^//\s*'+_r.escape(name)+r'\s', t),
                lambda t: _r.search(r'\b(class|struct|enum|actor)\s+'+_r.escape(name[:-6])+r'[\w]*\b', t)]
        for pat in pats:
            hits = [p for p, t in texts.items() if pat(t)]
            if len(hits) == 1: break
    assert len(hits) == 1, 'gor_src '+name+' candidates: '+(', '.join(str(p) for p in hits) or 'none')
    return hits[0]


"""Exact source initializer-access regression. Not a Swift compiler substitute."""
import pathlib,re
root=pathlib.Path(__file__).resolve().parents[2]
s=(gor_src('MPVCommand.swift')).read_text()
def valid(text):
 body=text.split('struct IPCResponseCounter {',1)[1].split('// Crop samples',1)[0]
 return 'private var buffer=Data()' in body and re.search(r'^    init\(expected:Int\) \{ self.expected=expected \}$',body,re.M) is not None
assert valid(s)
assert not valid(s.replace('    init(expected:Int) { self.expected=expected }\n',''))
assert not valid(s.replace('    init(expected:Int)', '    private init(expected:Int)'))
assert 'IPCResponseCounter(expected:payload.split(separator:"\\n").count)' in s
print('PASS actual constructor source and missing/private-init negative controls; Swift compile NOT_RUN')

