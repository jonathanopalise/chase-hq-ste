import numpy as np
a=np.memmap('a.raw',np.uint8).reshape(-1,200,320);n=len(a);d=lambda i,j:int((abs(a[i,45:].astype(np.int16)-a[j,45:])>12).any(1).sum())
b=[i for i in range(2,n) if d(i,i-1)>25 and d(i,i-2)<=6];ch=[i for i in range(1,n) if d(i,i-1)>25];g=np.diff(ch)
print('frames',n,'pictures',len(ch),'old picture shown again',len(b),b[:5],'refreshes per picture',{int(k):int((g==k).sum()) for k in sorted(set(g))})
