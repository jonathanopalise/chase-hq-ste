# late2.py: how far along the line the late colour changes come, and where on the screen
import numpy as np
from collections import Counter
a=np.memmap('a.raw',np.uint8).reshape(-1,200,320);n=len(a);runs=[];s=0
for i in range(1,n):
    d=abs(a[i].astype(np.int16)-a[i-1])>12
    if d.sum()>8000 or (a[i,:66]!=a[i-1,:66]).any():pass
    full=(d.any(1)&(d.sum(1)<=318)).sum()
    if d.any(1).sum()>25:runs.append((s,i));s=i
W=Counter();Z=Counter();fr=0;mx=0;tot=0;wl=0
for s,e in runs:
    if e-s<3:continue
    m=np.median(a[s:e],0).astype(np.uint8)
    for i in range(s,e):
        fr+=1;b=abs(a[i].astype(np.int16)-m)>12;b[:42]=0;mx=max(mx,int(b.any(1).sum()));r=np.nonzero(b.any(1))[0];wl+=bool(len(r))
        for y in r:
            x=np.nonzero(b[y])[0].max();tot+=1;W[int(x)//40*40]+=1;Z[int(y)//20*20]+=1
print('frames',fr,'biggest wrong area in one frame',mx,'with late',wl,'late changes',tot,'per frame %.2f'%(tot/max(fr,1)));print('reaches x',sorted(W.items()));print('lines',sorted(Z.items()))
