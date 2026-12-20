import sys,os
root=sys.argv[1] if len(sys.argv)>1 else "."
bad=0;n=0
for row in open(os.path.join(os.path.dirname(__file__),"PINS.tsv"),encoding='utf-8').read().split('\n')[1:]:
    if not row.strip(): continue
    c=row.split('\t'); n+=1
    p=os.path.join(root,c[1],c[2])
    try: line=open(p,encoding='utf-8').read().split('\n')[int(c[3])-1]
    except Exception as e: print("READ_FAIL",c[0],e); bad+=1; continue
    if line!=c[5].replace('\\t','\t'): print("MISMATCH",c[0]); bad+=1
print("PINS_LITERAL_OK %d/%d"%(n-bad,n))
sys.exit(0 if bad==0 else 1)
