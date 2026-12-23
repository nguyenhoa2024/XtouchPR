import sys
# warp_nearest: positions half way between two pixels may round the other way (5 values).
# compare.py ours real: worst difference per case. A case fails when it is above the tolerance written here.
LOOSE={'gauss':1,'gauss_s':1,'bilateral':1,'rgb2lab':1,'lab2rgb':3,'rgb2hls':1,'hls2rgb':1,'rgb2hsv':1,'hsv2rgb':1,'rgb2yuv':1,'yuv2rgb':1,'rgb2ycrcb':1,'ycrcb2rgb':1,'rgb2xyz':1,'xyz2rgb':1,'clahe':1,'warp_affine':2,'warp_perspective':1,
 'resize_linear':1,'shrink_linear':1,'resize_cubic':1,'shrink_cubic':1,'sub_pix':1,'pyr_up':1,'pyr_down':1,'weighted':1,'equalize':1,'phase':0.02,'fit_line_huber':0.01,'fit_ellipse_ams':0.2,'fit_ellipse':0.1,'fit_ellipse_direct':0.1,'phase_correlate':0.05}
def load(p):
    d={}
    for l in open(p):
        f=l.rstrip('\n').split('\t')
        if len(f)==2: d[f[0]]=[float(x) for x in f[1].split()]
    return d
a,b=load(sys.argv[1]),load(sys.argv[2]); bad=0
for k in b:
    if k not in a: print('MISSING',k); bad+=1; continue
    x,y=a[k],b[k]
    if len(x)!=len(y): print('LENGTH',k,len(x),len(y)); bad+=1; continue
    w=max([abs(p-q) for p,q in zip(x,y)] or [0]); n=sum(abs(p-q)>1e-3*max(1,abs(q)) for p,q in zip(x,y)); big=max([abs(q) for q in y] or [1]); limit=LOOSE.get(k,1e-4*max(1,big))
    if w>limit and not (k=='warp_nearest' and n<=5): bad+=1; print('DIFF %-20s worst %.5g of %.5g, %d of %d values'%(k,w,big,n,len(y)))
print('CVMAT %s: %d cases'%('OK' if not bad else 'FAILED (%d)'%bad,len(b))); sys.exit(bad>0)
