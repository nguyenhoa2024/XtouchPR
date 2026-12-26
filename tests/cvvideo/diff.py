import sys
a={l.split()[0]:l.split()[1:] for l in open(sys.argv[1])}; b={l.split()[0]:l.split()[1:] for l in open(sys.argv[2])}
for k in b:
    if k not in a: print('MISSING',k, [x for x in a if x.startswith(k[:8])][:2]); continue
    x=[float(v) for v in a[k]]; y=[float(v) for v in b[k]]
    if len(x)!=len(y): print('LEN',k,len(x),len(y)); continue
    d=[abs(p-q) for p,q in zip(x,y)]; m=max(d) if d else 0; nb=sum(1 for v in d if v>1e-4)
    print('%-22s n=%-6d maxdiff=%.3g  over1e-4=%d'%(k,len(x),m,nb) + ('' if m<1e-3 else '   <<<<'))
