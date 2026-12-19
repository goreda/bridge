import json, sys
def segments(d):
    toks=d.split(); out=[]; i=0
    while i<len(toks):
        t=toks[i]
        if t=="M": i+=3
        elif t=="L":
            args=toks[i+1:i+3]
            if len(args)!=2:
                raise ValueError("PATH_ARITY L")
            for a in args:
                try: float(a)
                except ValueError: raise ValueError("PATH_ARITY L")
            out.append(("L",)); i+=3
        elif t=="C":
            args=toks[i+1:i+7]
            if len(args)!=6:
                raise ValueError("PATH_ARITY C")
            for a in args:
                try: float(a)
                except ValueError: raise ValueError("PATH_ARITY C")
            out.append(("C",)); i+=7
        elif t=="Z":
            i+=1
        else:
            raise ValueError("PATH_TOKEN %s" % t)
    return out
s=json.load(open(sys.argv[1])); c=l=0
for g in s["glyphs"]:
    try: segs=segments(g["d"])
    except ValueError as e:
        print("REFUSED glyph=%s error=%s" % (g["id"], e)); sys.exit(2)
    c+=sum(1 for x in segs if x[0]=="C"); l+=sum(1 for x in segs if x[0]=="L")
print("glyphs=%d curve_spans=%d line_spans=%d" % (len(s["glyphs"]), c, l))
