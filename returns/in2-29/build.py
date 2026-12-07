import tarfile, hashlib, os, glob, re, sys
B='/tmp/bridge-new'
# sha256 of every file on the bridge (all returns/ and lanes/ and packets are not returns; use returns/ only plus any path)
onbridge={}
for root,_,fs in os.walk(B+'/returns'):
    for f in fs:
        p=os.path.join(root,f); h=hashlib.sha256(open(p,'rb').read()).hexdigest(); onbridge.setdefault(h,[]).append(os.path.relpath(p,B))
rows=[]; summary=[]
for tgz in sorted(glob.glob('/tmp/work/*-return.tar.gz')):
    name=os.path.basename(tgz)[:-len('-return.tar.gz')]
    with tarfile.open(tgz) as t:
        files=[(m.name,t.extractfile(m).read()) for m in t.getmembers() if m.isfile()]
    if not files: continue
    rid=files[0][0].split('/')[0]
    if name.startswith('in2') and name!=rid: rid=name
    logs=[(n,d) for n,d in files if re.search(r'(TEST-LOG|test\.log|ci-test\.log|\.log$)', os.path.basename(n), re.I) or os.path.basename(n).lower().startswith('test-log')]
    # primary log: the first TEST-LOG*.txt or test.log
    prim=[(n,d) for n,d in logs if os.path.basename(n).startswith('TEST-LOG')] or logs
    text=b'\n'.join(d for n,d in prim).decode('utf8','replace') if prim else ''
    executed = bool(prim) and len(text.strip())>0
    nlines=len(text.splitlines()) if prim else 0
    status='EXECUTED' if executed else 'NOT_RUN'
    ok=0
    for n,d in sorted(files):
        h=hashlib.sha256(d).hexdigest()
        rel=n.split('/',1)[1] if '/' in n else n
        if h in onbridge: ok+=1
        rows.append((rid,rel,h,len(d),status,nlines))
    summary.append((rid,len(files),ok,status,tgz,[n.split('/',1)[1] for n,d in sorted(files) if hashlib.sha256(d).hexdigest() not in onbridge]))
with open('returns/in2-29/MANIFEST.tsv','w') as f:
    f.write('return_id\tfile\tsha256\tbytes\texecuted_or_not_run\ttest_log_lines\n')
    for r in rows: f.write('\t'.join(str(x) for x in r)+'\n')
with open('summary.txt','w') as f:
    for rid,n,ok,st,tgz,miss in summary: f.write(f'{rid}\t{n}\t{ok}\t{st}\t'+';'.join(miss)+'\n')
print(len(rows),'files',len(summary),'returns')
