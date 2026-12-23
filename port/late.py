import numpy as np
from collections import Counter
a=np.memmap('a.raw',np.uint8).reshape(-1,200,320);n=len(a)
# frames that belong to one game picture: compare each with the majority of its run
runs=[];s=0
for i in range(1,n):
    if (abs(a[i].astype(np.int16)-a[i-1])>12).sum()>900 or (a[i,:66]!=a[i-1,:66]).any():runs.append((s,i));s=i
bad=0;rows=Counter();fr=0;L=Counter();per=[]
for s,e in runs:
    if e-s<3:continue
    m=np.median(a[s:e],0).astype(np.uint8)
    for i in range(s,e):
        fr+=1;r=np.nonzero((abs(a[i].astype(np.int16)-m)>12).any(1))[0]
        if len(r):bad+=1;L[len(r)]+=1;per.append(i)
        for y in r:rows[y]+=1
print('frames',fr,'with a wrong line',bad,'%.1f%%'%(100*bad/max(fr,1)),'wrong lines per frame',sorted(L.items())[:12])
