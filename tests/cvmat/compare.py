import sys
# compare.py ours real [arm64 | pc]: worst difference per case. Everything has to be equal, fractions to 0.0001 of the largest value; the cases below may differ by as much as written.
# The original on the phone (OpenCV 3.4.20, ARM) and not this library is followed in two places: HSV back to colours is cut to whole numbers in groups of 16 pixels (one level less),
# and the ends of rows in filled polygons are rounded (one pixel more in `fill`). Both are recorded in tests/compat/observed_cvn.lua.
# With OpenCV 3.4.20 for arm64 nothing of this is needed: every case is equal. clahe and lines_l1 multiply and add in one step there, the PC does not: one level, and another line for few points.
ARM=sys.argv[3:]==['arm64']
LOOSE={} if ARM else {'hsv2rgb':1,'hsv2bgr':1,'clahe':1,'lines_l1':10}
PIXELS={} if ARM else {'fill':1}                                                            # that many values may differ by any amount
def load(p):
    d={}
    for l in open(p):
        f=l.rstrip('\n').split('\t')
        if len(f)==2: assert f[0] not in d,'two cases named '+f[0]; d[f[0]]=[float(x) for x in f[1].split()]
    return d
a,b=load(sys.argv[1]),load(sys.argv[2]); bad=0
for k in a:
    if k not in b: print('ONLY OURS',k); bad+=1
for k in b:
    if k not in a: print('MISSING',k); bad+=1; continue
    x,y=a[k],b[k]
    if len(x)!=len(y): print('LENGTH',k,len(x),len(y)); bad+=1; continue
    w=max([abs(p-q) for p,q in zip(x,y)] or [0]); n=sum(abs(p-q)>1e-3*max(1,abs(q)) for p,q in zip(x,y)); big=max([abs(q) for q in y] or [1]); limit=LOOSE.get(k,1e-4*max(1,big))
    if w>limit and n>PIXELS.get(k,0): bad+=1; print('DIFF %-20s worst %.5g of %.5g, %d of %d values'%(k,w,big,n,len(y)))
print('CVMAT %s: %d cases, %s'%('OK' if not bad else 'FAILED (%d)'%bad,len(b),'OpenCV 3.4.20 for arm64' if ARM else 'OpenCV of the PC')); sys.exit(bad>0)
