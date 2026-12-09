import re,glob,os,json,sys
S='/tmp/bridge-new/returns/in2-94/stack2'
L='/tmp/bridge-new/snapshots/LATEST/gorav'
enums=[('ASSParser.swift','ParseError'),('SRTParser.swift','ParseError'),('SubtitlePlan.swift','RevisionError'),('SubtitleSidecarPlan.swift','SubtitleSidecarPlanRefusal'),('SubtitleSidecarSession.swift','SubtitleSidecarRefusal'),('SubtitleTrack.swift','LoadError'),('VTTParser.swift','VTTError')]
prod={os.path.basename(f):open(f).read().split('\n') for f in glob.glob(S+'/*.swift')}
tests={}
for f in glob.glob(L+'/Sources/*/*.swift')+glob.glob(L+'/Tests/*/*.swift'):
    if 'GorAVSubtitles/' in f: continue
    if re.search(r'(tests|Tests)',f): tests[f.replace(L+'/','')]=open(f).read().split('\n')
def cases(lines,name):
    st=None
    for i,l in enumerate(lines):
        if re.search(r'enum '+name+r'\b',l): st=i;break
    depth=0;out=[]
    for j in range(st,len(lines)):
        l=lines[j]
        code=re.sub(r'//.*','',l)
        if j>st and depth==1:
            m=re.match(r'\s*case\s+(.*)',code)
            if m:
                body=m.group(1); body=re.sub(r'\([^)]*\)','',body)
                for n in body.split(','):
                    n=n.strip()
                    if n: out.append((n.split('=')[0].strip(),j+1))
        depth+=code.count('{')-code.count('}')
        if depth==0 and j>st: break
    return out
pat_re=lambda n,e: re.compile(r'(case\s+(let\s+)?(\.|%s\.)%s\b|catch\s+.*%s|==\s*\.%s\b|!=\s*\.%s\b|\.%s\)?\s*(:|,)\s*$|if case|XCTAssertEqual)'%(e,n,n,n,n,n))
res=[]
for fn,e in enums:
    for n,ln in cases(prod[fn],e):
        use=re.compile(r'(?<![A-Za-z_])(%s\.)?\.?%s\b'%(e,n)) if False else re.compile(r'(\.%s\b)'%n)
        con=[];pat=[];tcon=[];tpat=[]
        for f,lines in list(prod.items())+list(tests.items()):
            istest=f in tests
            for i,l in enumerate(lines):
                code=re.sub(r'//.*','',l)
                if not use.search(code): continue
                if f==fn and i+1==ln: continue
                is_pat=bool(re.search(r'\bcase\s+(let\s+)?(%s)?\.%s\b|catch .*\.%s\b|==\s*\.%s\b'%(e,n,n,n),code)) or bool(re.search(r'\bcase\s+\.%s\b'%n,code))
                (tpat if istest and is_pat else tcon if istest else pat if is_pat else con).append(f"{f}:{i+1}")
        res.append(dict(file=fn,enum=e,case=n,decl=ln,throw_prod=con,switch_prod=pat,construct_test=tcon,switch_test=tpat))
json.dump(res,open('scan.json','w'),indent=1)
for r in res:
    print(f"{r['file']:28s} {r['enum']:27s} {r['case']:26s} decl:{r['decl']:<4} prodC:{len(r['throw_prod']):<3} prodS:{len(r['switch_prod']):<3} testC:{len(r['construct_test']):<3} testS:{len(r['switch_test'])}")
