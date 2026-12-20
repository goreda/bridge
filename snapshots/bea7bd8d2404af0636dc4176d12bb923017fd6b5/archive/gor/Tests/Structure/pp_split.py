"""Reads the split PPController files. text(root, name) rebuilds the former PPController.swift or
PPController_Features.swift byte-exactly from the per-type files (preamble and per-file header line
counts are stored in pp-split-manifest.json). path(root, name) writes that text to a cache file and returns
its Path, so callers keep using read_text(). Falls back to the plain path when the split files are absent
(an older tree). Verification: sha256 of the rebuilt text must equal the stored sha256 of the original."""
import json,pathlib,hashlib,tempfile,importlib.util,re
PART_IMPORTS='import AppKit\nimport CoreImage\nimport Foundation\nimport IOKit\nimport IOKit.ps\nimport CoreGraphics\nimport Darwin\nimport QuartzCore\n'

def source_sections(root):
    root=pathlib.Path(root)
    spec=importlib.util.spec_from_file_location('pp_station_sections',root/'Tests/Structure/section_source.py')
    module=importlib.util.module_from_spec(spec);spec.loader.exec_module(module)
    return module

def unit_host_and_text(root,name):
    """Resolve the carrier and exact section bytes for a logical unit. A split-off
    sibling can carry the same origin MARK (PPController-Crop.swift declares
    `// MARK: - PPController.swift`): the file named after the section is the
    canonical carrier; every other ambiguity keeps failing closed."""
    ss=source_sections(root)
    try:
        host=ss.section_file(root,name);return host,ss.section_text_exact(root,name)
    except KeyError:
        mark=ss.MARK+name
        selfhost=[p for p in ss._files(root) if p.name==name and any(l.startswith(mark) and l[len(mark):].rstrip()=='' for l in p.read_text().splitlines())]
        if len(selfhost)!=1:raise
        host=selfhost[0]
        lines=host.read_text().split('\n')
        for i,line in enumerate(lines):
            if line.startswith(mark) and line[len(mark):].rstrip()=='':
                out=[]
                for rest in lines[i+1:]:
                    if ss.UNIT_MARK.match(rest):break
                    out.append(rest)
                text='\n'.join(out)
                if text.endswith('\n'):text=text[:-1]
                return host,text+'\n'
        raise KeyError('self-host MARK section vanished: '+name)

def part_host(root,name):
    return unit_host_and_text(root,name)[0]

def part_prefix(root,name):
    """Recorded part header. Edited parts retain their pinned historical header."""
    root=pathlib.Path(root)
    part=next(part for entry in _m(root).values() for part in entry['parts'] if part['file']==name)
    if 'historical_fixture' in part:
        data=(root/part['historical_fixture']).read_bytes()
        assert hashlib.sha256(data).hexdigest()==part['historical_sha256'],('historical fixture',name)
        prefix='\n'.join(data.decode().split('\n')[:part['header_lines']])+'\n'
        if name=='PPController.swift':
            # The pinned CURRENT file added CoreFoundation after the split.
            # header_lines still describes the HISTORICAL fixture, not the
            # current import count. Its whole current SHA remains checked.
            comments=''.join(line for line in prefix.splitlines(keepends=True) if not line.startswith('import '))
            prefix=comments+PART_IMPORTS.replace('import Foundation\n','import Foundation\nimport CoreFoundation\n')
        return prefix

    assert part['header_lines']==len(PART_IMPORTS.splitlines()),('unrecorded part header',name)
    return PART_IMPORTS

# Canonical station header, copied from tools/check-structure.sh (lines 252-262): exactly these 4 lines, topic = host station dir, stem = file stem.
_H1=re.compile(r'^// ([A-Za-z][A-Za-z0-9-]*)/([A-Za-z0-9_.+]+)\.swift\s*$')
_H2=re.compile(r'^// \S.*$')
_H3=re.compile(r'^// Uses: .+$')
_H4=re.compile(r'^// Engine: (mpv|gorav|both|none)\s*$')
def strip_station_header(text,name,host):
    L=text.split('\n')
    if len(L)<4: return text
    m1=_H1.match(L[0])
    if not(m1 and _H2.match(L[1]) and _H3.match(L[2]) and _H4.match(L[3])): return text
    if m1.group(2)+'.swift'!=name or m1.group(1)!=pathlib.Path(host).parent.name: return text
    return '\n'.join(L[4:])
def import_first_tail(text,prefix):
    """Metadata-only reorder: live unit = import lines (a subsequence of the prefix imports) + the prefix non-import lines verbatim + rest.
    Returns rest (the unchanged body) or None. Never edits or drops a body line."""
    pl=prefix.splitlines(keepends=True)
    pimp=[l for l in pl if l.startswith('import ')];banner=[l for l in pl if not l.startswith('import ')]
    lines=text.splitlines(keepends=True);i=0;got=[]
    while i<len(lines) and lines[i].startswith('import '):got.append(lines[i]);i+=1
    if not got:return None
    it=iter(pimp)
    if not all(any(g==x for x in it) for g in got):return None
    for b in banner:
        if i>=len(lines) or lines[i]!=b:return None
        i+=1
    return ''.join(lines[i:])
class PartNotFound(KeyError):
    """A caller asked for something the delivered split does not carry. Never a bare KeyError traceback:
    the message says what was searched, and where the symbol actually lives when it lives anywhere. The
    four brightness/capture harnesses were written against a split model that carried their types as
    parts of PPController.swift; the delivered tree merged those types into Display/Brightness.swift and
    ThreeD/VR.swift, so a filename lookup says 'gone' while the type is right there. Symbol, not filename."""
    pass

def _decl_re(name):
    stem=name[:-3] if name.endswith('.swift') else name
    return re.compile(r'^(?:@\w+\s+)*(?:public |internal |fileprivate |private |final |open )*'
                      r'(?:class|struct|enum|actor|protocol)\s+'+re.escape(stem)+r'\b')

def symbol_home(root,name):
    """(path, line) of the declaration that carries this symbol, or None. Scans Sources/**/*.swift."""
    root=pathlib.Path(root); pat=_decl_re(name)
    for f in sorted((root/'Sources').rglob('*.swift')):
        for i,l in enumerate(f.read_text(errors='replace').splitlines(),1):
            if pat.match(l.strip()):
                return (f.relative_to(root),i)
    return None

def symbol_host(root,name):
    """The delivered file that carries the symbol, as a Path, or None."""
    home=symbol_home(root,name)
    return None if home is None else pathlib.Path(root)/home[0]

def symbol_text(root,name):
    """One type's bytes, sliced by its declaration's balanced braces out of whichever delivered file
    carries it. The rebind for a caller that wants the type, not a filename."""
    root=pathlib.Path(root); home=symbol_home(root,name)
    if home is None:
        # A split-off part can carry no declaration of its own (PPController+Geometry.swift is an
        # extension body), so a symbol scan finds nothing while the delivered file is right there.
        stem=name[:-3] if name.endswith('.swift') else name
        for f in sorted((root/'Sources').rglob(stem+'.swift')):
            return f.read_text()
    if home is None:
        raise PartNotFound('pp_split: %s is neither a part of the delivered split nor a declaration under '
                           'Sources/ (searched Sources/**/*.swift for class/struct/enum/actor/protocol). '
                           'Either the caller is dead and should be deleted, or the type was renamed - '
                           'name the symbol that replaced it.' % name)
    rel,line=home
    lines=(root/rel).read_text().splitlines()
    depth=0; started=False; out=[]
    for l in lines[line-1:]:
        out.append(l)
        depth+=l.count('{')-l.count('}')
        if '{' in l: started=True
        if started and depth<=0: break
    return '\n'.join(out)+'\n'

def part_text(root,name):
    """One part's exact bytes: its range in the delivered file. A name that is not a part raises
    PartNotFound naming where the symbol lives, never a bare KeyError."""
    root=pathlib.Path(root)
    for target,entry in _m(root).items():
        for part in entry['parts']:
            if part['file']==name and 'start' in part:
                return '\n'.join(_slice(root,target,part))+'\n'
    # A file that the split produced later is a part of the controller even though the manifest, which
    # describes the first split into byte ranges, has never heard of it. The module docstring already promises
    # this fallback ("Falls back to the plain path when the split files are absent"); until now the promise was
    # not kept, and a consumer that named such a file died with PartNotFound - measured 2026-12-17:
    # Tests/ZoomChromeGeometry/run.py asked for PPController+Geometry.swift and never produced a number.
    for base in ('Sources/gor/Controller', 'Sources/gor'):
        candidate = root / base / name
        if candidate.is_file():
            return candidate.read_text()
    home=symbol_home(root,name)
    where=('the type %s lives at %s:%d - use symbol_text()' % (name,home[0],home[1])) if home else \
          'no declaration with that name exists under Sources/'
    raise PartNotFound('pp_split: no part named %s in the manifest (targets: %s); %s'
                       % (name,', '.join(_m(root)),where))

def controller_body(root,name):
    spec=importlib.util.spec_from_file_location("section_source",root/"Tests/Structure/section_source.py")
    ss=importlib.util.module_from_spec(spec);spec.loader.exec_module(ss)
    # Post-revert live path: Player->Controller was reverted at 8e87fb43 (199u flip).
    data=ss.pinned_bytes(root,"Sources/gor/Controller/Input.swift#"+name)
    assert hashlib.sha256(data).hexdigest()==CONTROLLER_PINS[name],("Controller section pin",name)
    # Section separator is not a part of the old file body. Preserve every other byte.
    assert data.startswith(b"\n"),("Controller separator",name)
    return data[1:].decode().split("\n")[:-1]

def _m(root):
    return json.loads((pathlib.Path(root)/'Tests/Structure/pp-split-manifest.json').read_text())['files']
def _delivered(root,name):
    """The delivered file the manifest describes, as its own lines."""
    root=pathlib.Path(root);e=_m(root)[name]
    p=root/'Sources/gor'/e['path']
    if not p.is_file():
        raise KeyError('delivered file missing for %s: Sources/gor/%s' % (name,e['path']))
    return p,e

def _slice(root,name,part):
    """A part is a RANGE of the delivered file (mode: ranges). Slicing the delivered bytes is the
    single source: resolving the part through the station files returned the WHOLE file for the
    part named after the file itself, and every harness that called text() died on
    ('PPController.swift', 3546, 21) (owner 2026-12-17 13:47)."""
    p,e=_delivered(root,name)
    if 'start' not in part or 'body_lines' not in part:
        raise KeyError('part %s carries no range in the manifest' % part.get('file'))
    return p.read_text().split('\n')[part['start']:part['start']+part['body_lines']]

def _derived_header_lines(body):
    """header_lines is derived from the part's own content, never trusted from the manifest: it is
    the leading run of import lines the station header carries."""
    n=0
    for line in body:
        if line.startswith('import '):
            n+=1
        else:
            break
    return n

def check(root,name):
    """The manifest is a claim about the delivered file. Verify it: every part's body_lines is the
    real line count, its header_lines is what its own content says, and the parts concatenated are
    the delivered bytes. Returns (ok, problems)."""
    root=pathlib.Path(root);e=_m(root)[name];problems=[]
    p,e2=_delivered(root,name)
    raw=p.read_bytes()
    if hashlib.sha256(raw).hexdigest()!=e['sha256']:
        problems.append('delivered sha256 %s is not the manifest sha256 %s' % (hashlib.sha256(raw).hexdigest()[:16], e['sha256'][:16]))
    if len(raw)!=e['bytes']:
        problems.append('delivered bytes %d is not the manifest bytes %d' % (len(raw), e['bytes']))
    out=list(e['preamble'])
    for part in e['parts']:
        body=_slice(root,name,part)
        if len(body)!=part['body_lines']:
            problems.append('%s: %d body lines, manifest says %d' % (part['file'], len(body), part['body_lines']))
        if 'header_lines' in part:
            derived=_derived_header_lines(body)
            if derived!=part['header_lines']:
                problems.append('%s: %d header lines in the content, manifest says %d' % (part['file'], derived, part['header_lines']))
        out+=body
    t='\n'.join(out)
    if not t.endswith('\n'): t+='\n'
    if hashlib.sha256(t.encode()).hexdigest()!=e['sha256']:
        problems.append('rebuilt sha256 %s is not the delivered sha256 %s' % (hashlib.sha256(t.encode()).hexdigest()[:16], e['sha256'][:16]))
    return (not problems), problems

def text(root,name):
    root=pathlib.Path(root);e=_m(root)[name]
    out=list(e['preamble'])
    for p in e['parts']:
        out+=_slice(root,name,p)
    t='\n'.join(out)
    if not t.endswith('\n'): t+='\n'
    assert hashlib.sha256(t.encode()).hexdigest()==e['sha256'],('rebuilt text is not the delivered file',name)
    return t
def path(root,name):
    root=pathlib.Path(root)
    if not (root/'Tests/Structure/pp-split-manifest.json').exists():
        # No silent fallback (owner 2026-12-17 10:35): a tree without the manifest used to serve the
        # plain file, so every caller looked green while nothing was measured. Refuse instead;
        # Tests/Structure/pp_split_verify.py reports the same tree as NOT_RUN with this reason.
        raise RuntimeError('pp_split: no Tests/Structure/pp-split-manifest.json in '+str(root)
                           +'; refusing to fall back to the plain file')
    t=text(root,name)
    d=pathlib.Path(tempfile.gettempdir())/('pp_split_'+hashlib.sha256(t.encode()).hexdigest()[:16])/'Sources/gor/gor'
    d.mkdir(parents=True,exist_ok=True)
    f=d/name
    if not f.exists() or f.read_text()!=t: f.write_text(t)
    return f
def dpath(d,name):
    """Same as path(), for callers holding the Sources/gor/gor directory instead of the repo root."""
    d=pathlib.Path(d)
    if d.parts[-3:]==('Sources','gor','gor'):
        return path(d.parents[2],name)
    return d/name
