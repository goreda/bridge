import sys,re,os,shutil,subprocess,json
S='/tmp/bridge-new/returns/in2-94/stack2'
fn,enum,case,decl=sys.argv[1],sys.argv[2],sys.argv[3],int(sys.argv[4])
d=f'/tmp/work/in2-108/in2-108/rm/{fn[:-6]}_{enum}_{case}'
shutil.rmtree(d,ignore_errors=True); shutil.copytree(S,d)
p=f'{d}/{fn}'; lines=open(p).read().split('\n')
l=lines[decl-1]
# remove just this case name from the line (name with optional payload, optional =raw), keep others
m=re.match(r'(\s*case\s+)(.*)$',l)
parts=[]; depth=0; cur=''
for ch in m.group(2):
    if ch=='(' : depth+=1
    if ch==')' : depth-=1
    if ch==',' and depth==0: parts.append(cur); cur=''
    else: cur+=ch
parts.append(cur)
# strip trailing comment from last part
last=parts[-1]; cm=''
if '//' in last: i=last.index('//'); cm=last[i:]; parts[-1]=last[:i]
keep=[x for x in parts if re.match(r'\s*'+case+r'\b',x) is None]
assert len(keep)==len(parts)-1,(l,case)
lines[decl-1]=(m.group(1)+','.join(keep)+' '+cm) if keep else ('    // removed '+case)
open(p,'w').write('\n'.join(lines))
r=subprocess.run(['/tmp/swift603/usr/bin/swiftc','-swift-version','6','-parse-as-library','-typecheck','-module-name','GorAVSubtitles']+[f'{d}/{f}' for f in sorted(os.listdir(d)) if f.endswith('.swift')],capture_output=True,text=True)
errs=[]
for ln in r.stderr.split('\n'):
    mm=re.match(r'.*/([A-Za-z]+\.swift):(\d+):\d+: error: (.*)',ln)
    if mm: errs.append((mm.group(1),int(mm.group(2)),mm.group(3)))
src={f:open(f'{S}/{f}').read().split('\n') for f in os.listdir(S) if f.endswith('.swift')}
out=[]
for f,n,msg in errs:
    ln=n
    # line numbers can shift only if a line was deleted: we never delete lines (comment placeholder), so same numbering
    out.append((f,ln,msg[:90],src[f][ln-1].strip()[:150]))
json.dump(dict(file=fn,enum=enum,case=case,decl=decl,errors=out),open(d+'.json','w'))
shutil.rmtree(d,ignore_errors=True)
print(fn,enum,case,len(out))
