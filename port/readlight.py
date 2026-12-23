#!/usr/bin/env python3
"""Reads a colour chart (bands for sky, ground, tarmac and, if there is one, kerb; time running left to right)
where white lines are the steps and a pair of orange lines fences off another kind of ground, and prints it as an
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
    sky=(top,seps[0]-1);band=[(e+1,q-1) for e,q in zip(ends,seps[1:])]
    white=[x for x in range(x0,W) if (a[sky[0]+2:sky[1]-2,x]==255).all() and (a[band[0][0]+2:band[0][1],x]==255).all()]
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
    y0,y1=sky;flat=next(y for y in range(y0,y1) if (a[y,x0+20]!=a[y0,x0+20]).any())
    h=(y1+1-flat)/16;ys=[y0]+[int(flat+h*(i+.5)) for i in range(16)]
    two=lambda b:[b[0]+(b[1]-b[0])//4,b[0]+3*(b[1]-b[0])//4]
    out={'sky':[(t(s),hx(cs)) for s,cs in columns(ys)]};out['sky'][0]=(0.0,out['sky'][0][1])
    edge=[x0]+[s for s,_ in columns(ys)][1:]+[W];mid=(edge[0]+edge[1])//2
    orange=lambda c:c[0]>220 and 120<c[1]<200 and c[2]<100
    for n,b in zip(('ground','tarmac','kerb'),band):
        b0,b1=b;yy=two(b);keys=[]
        o=[x for x in range(x0,W) if orange(a[(b0+b1)//2,x])];o=[x for i,x in enumerate(o) if i==0 or o[i-1]!=x-1]
        fenced=lambda x:n=='ground' and sum(l<=x for l in o)%2==1
        for i,(l,r) in enumerate(zip(edge,edge[1:])):
            best={}
            for x in range(l+3,r-3):
                c=tuple(hx(a[yy,x]))
                if orange(a[yy[0],x]) or (a[yy[0],x]==255).all() and n!='kerb':continue
                k=(fenced(x),c);best[k]=best.get(k,0)+1
            f=lambda q:max(((m,c) for (z,c),m in best.items() if z==q and m>8),default=(0,None))[1]
            keys.append((0.0 if i==0 else t(l),f(False),f(True)))
        v=[k[1] for k in keys]
        num=lambda c:np.array([[int(h[i:i+2],16) for i in(0,2,4)] for h in c])
        for i,c in enumerate(v):                    # hidden behind the other ground: halfway between the neighbours
            if c is None:v[i]=['%02x%02x%02x'%tuple(p) for p in (num(v[i-1])+num(next(z for z in v[i+1:] if z)))//2]
        out[n]=[(k[0],list(c),k[1] is None) for k,c in zip(keys,v)]
        if any(k[2] for k in keys):out['alt_'+n+' (only what the chart shows)']=[(k[0],list(k[2])) for k in keys if k[2]]
    return out
hx=lambda cs:['%02x%02x%02x'%tuple(c) for c in cs]
if __name__=='__main__':
    for n,k in read(sys.argv[1],float(sys.argv[2]) if len(sys.argv)>2 else 8).items():
        print("    '%s': ["%n)
        for e in k:print('        (%4.1f, %r),%s'%(e[0],' '.join(e[1]),'     # hidden in the chart: estimated' if len(e)>2 and e[2] else ''))
        print('    ],')
