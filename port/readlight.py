#!/usr/bin/env python3
"""Reads a colour chart (sky band over a ground band over a tarmac band, time running left to right) and prints it as an
entry for art/light.py.   readlight.py chart.png [seconds the space between two white lines stands for, default 8]"""
import sys
import numpy as np
from PIL import Image
def read(fn,secs=8):
    a=np.array(Image.open(fn).convert('RGB')).astype(int);bg=a[-1,0];H,W,_=a.shape
    x0=next(x for x in range(W) if (abs(a[8:50,x]-a[8,x]).sum()==0) and abs(a[8,x]-bg).sum()>60 )
    col=a[:,x0+20];blk=[y for y in range(H) if col[y].sum()==0]                      # black separator lines
    seps=[y for i,y in enumerate(blk) if i==0 or blk[i-1]!=y-1];ends=[y for i,y in enumerate(blk) if i+1==len(blk) or blk[i+1]!=y+1]
    top=next(y for y in range(H) if abs(col[y]-bg).sum()>30)
    band=[(top,seps[0]-1),(ends[0]+1,seps[1]-1),(ends[1]+1,seps[2]-1)]
    white=[x for x in range(x0,W) if (a[band[0][0]+2:band[0][1]-2,x]==255).all() and (a[band[1][0]+2:band[1][1],x]==255).all()]
    white=[x for i,x in enumerate(white) if i==0 or white[i-1]!=x-1]
    per=float(np.median(np.diff(white)));t=lambda x:round((x-x0)/per*secs,1)
    def columns(ys):
        """uniform stretches of a band; ones narrower than a third of a column are blends on the way to the next"""
        r=[];s=end=x0;v=a[ys][:,:]
        for x in range(x0+1,W+1):
            if x==W or (v[:,x]!=v[:,s]).any():
                if x-s>per/3:r.append((end,v[:,(s+x)//2]));end=x
                s=x
        m=[]
        for s,c in r:
            if not m or (m[-1][1]!=c).any():m.append((s,c))
        return m
    y0,y1=band[0];flat=next(y for y in range(y0,y1) if (a[y,x0+20]!=a[y0,x0+20]).any())
    h=(y1+1-flat)/16;ys=[y0]+[int(flat+h*(i+.5)) for i in range(16)]
    two=lambda b:[b[0]+(b[1]-b[0])//4,b[0]+3*(b[1]-b[0])//4]
    out={}
    for n,yy in(('sky',ys),('ground',two(band[1])),('tarmac',two(band[2]))):
        out[n]=[(0.0 if i==0 else t(s),[('%02x%02x%02x'%tuple(c)) for c in cs]) for i,(s,cs) in enumerate(columns(yy))]
    return out
if __name__=='__main__':
    for n,k in read(sys.argv[1],float(sys.argv[2]) if len(sys.argv)>2 else 8).items():
        print("    '%s': ["%n)
        for t,c in k:print('        (%4.1f, %r),'%(t,' '.join(c)))
        print('    ],')
