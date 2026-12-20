"""Reads the split ThreeD station files (arch-199s, 199u model).
historical_text(root) rebuilds the former single-file Sources/gor/gor/ThreeD.swift byte-exactly (sha256 pinned in the manifest) from the
pinned pre-edit station fixtures under Tests/Structure/threed-split-historical (BEGIN/END sections, each section hash pinned).
text(root) is the CURRENT view: the live station files Sources/gor/ThreeD/{Source,Depth,Prepare,Render,Control}.swift concatenated in manifest
station order. 199u removed the BEGIN/END markers from the live tree, so the live view carries one pin per station file (current_sha256),
not per-section pins and not a whole-text pin. path(root) writes the current text to a cache file and returns its Path, so callers keep
using read_text(). station_text(root,relative) returns the exact bytes of one live station file.
Manifest: stations[S].file is the live station path; historical_fixture/historical_sha256 pin the pre-edit fixture; current_sha256 pins the
live station bytes (refresh it with the station edit). Falls back to the plain former path when the manifest is absent (an older tree)."""
import json,pathlib,hashlib,tempfile,re

def station_text(root,relative):
    """Exact bytes of one live station file (header, imports and body), read as text. Accepts the manifest path or the bare file name."""
    root=pathlib.Path(root);rel=pathlib.Path(relative)
    f=root/rel if (root/rel).is_file() else root/'Sources/gor/ThreeD'/rel.name
    assert f.is_file() and not f.is_symlink(),('station file missing',str(relative))
    return f.read_text()
DECL=re.compile(r'^\s*(?:@\w+(?:\([^)]*\))? )*(?:(?:public|internal|private|fileprivate|final|open|static|indirect|@MainActor) )*(class|struct|enum|protocol|extension|actor|typealias|func|var|let|case) +([A-Za-z_][A-Za-z0-9_.]*)')
def _anchor(lines,stem):
    """First line of the unit's own declaration, pulled back over its leading comment block."""
    pat=re.compile(r'^\s*(?:@\w+(?:\([^)]*\))?\s*)*(?:(?:public|internal|private|fileprivate|final|open|static|indirect)\s+)*(?:class|struct|enum|actor|protocol|extension|typealias)\s+'+re.escape(stem)+r'\b')
    hit=[i for i,l in enumerate(lines) if pat.match(l)]
    if not hit: return None
    i=hit[0]
    while i>0 and (lines[i-1].strip().startswith('//') or not lines[i-1].strip()): i-=1
    return i

def section_text(root,name):
    """Exact bytes of ONE former unit inside its live station file.

    A station holds several former units and no markers, so a pin that must not see its neighbours
    (a negative pin, or one that asserts what a unit does NOT contain) cannot read the whole station:
    reading the station made Tests/SphericalTag/spherical_tag_test.py:93 red on Source.swift:1297,
    where a different unit in the same station uses IPCClient. Slice by the manifest's
    header_lines + pre_blank_lines + lines offsets; raise when the unit is not in the manifest rather
    than guessing a boundary."""
    import json as _json
    root=pathlib.Path(root)
    man=_json.loads((root/'Tests/Structure/threed-split-manifest.json').read_text())
    for st in man['stations'].values():
        off=st['header_lines']
        for sec in st.get('sections',[]):
            off+=sec.get('pre_blank_lines',0)
            if sec['name']==name:
                lines=station_text(root,st['file']).splitlines(True)
                return ''.join(lines[off:off+sec['lines']])
            off+=sec['lines']
    raise KeyError('section not in the manifest: '+str(name))

def pin_text(root,name):
    """Pin window for ONE former unit inside its live station file, bounded by the TREE.

    The manifest's line counts were right once and drifted as the tree moved (2026-12-14: 41 of 68
    slices started mid-code, so a negative pin could pass on a window that had shrunk past the code
    it was supposed to see). Boundaries come from the tree instead: a section starts at its own
    declaration, pulled back over its leading comments, and ends at the next section's start.
    A unit with no declaration of its own gets the gap between its neighbours, which is a SUPERSET:
    a negative pin on such a unit can go red, never falsely green. Raise when the unit is not in the
    manifest at all rather than guessing a boundary."""
    import json as _json
    root=pathlib.Path(root)
    man=_json.loads((root/'Tests/Structure/threed-split-manifest.json').read_text())
    for st in man['stations'].values():
        secs=st['sections']
        if not any(s['name']==name for s in secs): continue
        lines=station_text(root,st['file']).splitlines(True)
        anchors=[_anchor(lines,s['name'][:-6]) for s in secs]
        nxt=[None]*len(secs); last=None
        for i in range(len(secs)-1,-1,-1):
            nxt[i]=last
            if anchors[i] is not None: last=anchors[i]
        last_anchor=st['header_lines']
        for i,s in enumerate(secs):
            start=anchors[i] if anchors[i] is not None else last_anchor
            end=nxt[i] if nxt[i] is not None else len(lines)
            if anchors[i] is not None:
                # A top-level declaration ends at its closing brace in column 0; that bounds the unit
                # tightly even when the next section has no declaration of its own.
                close=next((j+1 for j in range(anchors[i],len(lines)) if lines[j].rstrip('\n')=='}'), None)
                if close is not None: end=min(end,close)
            if s['name']==name:
                if start>=end: raise KeyError('no window for section: '+str(name))
                return ''.join(lines[start:end])
            if anchors[i] is not None: last_anchor=anchors[i]
    raise KeyError('section not in the manifest: '+str(name))

def section_span(root,name):
    """The WHOLE span a section covers: its own tree-derived start to the NEXT section's start.

    A section can hold more than one unit after its own closing brace (Prepare.swift's FilmPrepareStatus
    section 826..920 also holds `enum DepthCachePaths` at :871). section_text stops at the section's brace,
    which is right for a pin and wrong for a compilation: the driver then fails with "cannot find
    'DepthCachePaths' in scope". Use this for compiling, section_text for pins."""
    import json as _json
    root=pathlib.Path(root)
    man=_json.loads((root/'Tests/Structure/threed-split-manifest.json').read_text())
    for st in man['stations'].values():
        secs=st['sections']
        if not any(s['name']==name for s in secs): continue
        lines=station_text(root,st['file']).splitlines(True)
        anchors=[_anchor(lines,s['name'][:-6]) for s in secs]
        starts=[]; last=st['header_lines']
        for a in anchors:
            if a is not None: last=a
            starts.append(last)
        for k,s in enumerate(secs):
            if s['name']!=name: continue
            if k+1<len(secs): end=starts[k+1]
            else:
                close=next((q+1 for q in range(starts[k],len(lines)) if lines[q].rstrip('\n')=='}'), None)
                end=close if close is not None else len(lines)
            if starts[k]>=end: raise KeyError('no span for section: '+str(name))
            return ''.join(lines[starts[k]:end])
    raise KeyError('section not in the manifest: '+str(name))

def unit_text(root,name):
    """Exact window for a unit that is NOT a manifest section of its own.

    Some former units were folded inside another unit (PrepareWorkerJob lives at Prepare.swift:695, inside
    the PrepareSupport.swift section), so no section boundary describes them. The window here runs from the
    unit's own declaration (pulled back over its leading comments) to its closing brace in column 0, which
    is the unit's real end. The manifest section is only used to find the file. Raise when the unit is not
    in the tree rather than guessing a boundary."""
    import json as _json, re as _re
    root=pathlib.Path(root)
    man=_json.loads((root/'Tests/Structure/threed-split-manifest.json').read_text())
    stem=name[:-6] if name.endswith('.swift') else name
    decl=_re.compile(r'^\s*(?:@\w+(?:\([^)]*\))?\s*)*(?:(?:public|internal|private|fileprivate|final|open|static|indirect|@MainActor)\s+)*(?:class|struct|enum|actor|protocol|extension|func|let|var)\s+'+_re.escape(stem)+r'\b')
    for st in man['stations'].values():
        lines=station_text(root,st['file']).splitlines(True)
        hit=[k for k,l in enumerate(lines) if decl.match(l)]
        if not hit: continue
        start=hit[0]
        while start>0 and (lines[start-1].strip().startswith('//') or not lines[start-1].strip()): start-=1
        close=next((k+1 for k in range(hit[0],len(lines)) if lines[k].rstrip('\n')=='}'), None)
        if close is None: raise KeyError('no closing brace for unit: '+str(name))
        return ''.join(lines[start:close])
    raise KeyError('unit not in the tree: '+str(name))

def declarations(txt):
    return sorted(m.groups() for m in map(DECL.match,txt.split('\n')) if m)
def _m(root):
    return json.loads((pathlib.Path(root)/'Tests/Structure/threed-split-manifest.json').read_text())
def _historical_sections(root,m):
    root=pathlib.Path(root);got={}
    for sname,st in m['stations'].items():
        src=root/st['historical_fixture']
        assert hashlib.sha256(src.read_bytes()).hexdigest()==st['historical_sha256'],('historical fixture',sname)
        L=src.read_text().split('\n')[:-1];p=st['header_lines']
        for s in st['sections']:
            n=s['lines'];blk=L[p:p+n];p+=n
            assert len(blk)==n,(sname,s['name'],'section runs past the station file')
            assert blk[0].startswith('// BEGIN ') and blk[-1].startswith('// END '),(sname,s['name'])
            b='\n'.join(blk)+'\n'
            assert hashlib.sha256(b.encode()).hexdigest()==s['sha256_after'],('section bytes changed',s['name'])
            got[s['name']]=(s,blk)
        assert p==len(L),(sname,'lines outside the recorded sections')
    return got
def historical_text(root):
    m=_m(root);got=_historical_sections(root,m);out=list(m['header'])
    assert sorted(got)==sorted(m['order']),'section set differs'
    for n in m['order']:
        s,blk=got[n];out+=['']*s['pre_blank_lines']+blk
    t='\n'.join(out)+'\n'
    assert hashlib.sha256(t.encode()).hexdigest()==m['original']['sha256'],'rebuilt ThreeD.swift differs from the pinned original'
    return t
def text(root):
    m=_m(root);parts=[]
    for sname,st in m['stations'].items():
        content=station_text(root,st['file'])
        assert hashlib.sha256(content.encode()).hexdigest()==st['current_sha256'],('live station is not the pinned current bytes',sname)
        parts.append(content)
    return ''.join(parts)
def path(root):
    root=pathlib.Path(root)
    if not (root/'Tests/Structure/threed-split-manifest.json').exists():
        return root/'Sources/gor/gor/ThreeD.swift'
    t=text(root)
    d=pathlib.Path(tempfile.gettempdir())/('threed_split_'+hashlib.sha256(t.encode()).hexdigest()[:16])/'Sources/gor/gor'
    d.mkdir(parents=True,exist_ok=True)
    f=d/'ThreeD.swift'
    if not f.exists() or f.read_text()!=t: f.write_text(t)
    return f
