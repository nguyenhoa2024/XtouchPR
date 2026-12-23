# strip.py <in.traineddata> <out.traineddata>: a language file of the 3.x series without the parts for the "cube" engine (11, 12), which is not built here.
import struct,sys
b=open(sys.argv[1],'rb').read(); n=struct.unpack('<i',b[:4])[0]; o=struct.unpack('<%dq'%n,b[4:4+8*n]); ends=sorted([x for x in o if x>=0]+[len(b)])
parts=[b[a:ends[ends.index(a)+1]] if a>=0 and i not in (11,12) else None for i,a in enumerate(o)]
pos=4+8*n; off=[]; out=b''
for p in parts:
    off.append(-1 if p is None else pos+len(out)); out+=p or b''
while off and off[-1]==-1: off.pop(); 
d=(n-len(off))*8; open(sys.argv[2],'wb').write(struct.pack('<i',len(off))+struct.pack('<%dq'%len(off),*[x if x<0 else x-d for x in off])+out)
