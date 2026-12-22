import re,bisect,sys
F=float(sys.argv[1])
A=sorted((int(l.split()[0],16),l.split()[2]) for l in open('sp/t.sym') if len(l.split())==3);K=[a for a,_ in A];S={};E={}
bnd=sorted(int(x,16) for x in open('entries.txt').read().split())
for l in open('sp/prof.txt'):
    m=re.match(r'^([0-9a-f]{8}) .*% \((\d+), (\d+),',l)
    if m:
        a=int(m[1],16);k=bisect.bisect_right(K,a)-1;n=A[k][1]
        if A[k][0]==a:E[n]=int(m[2])
        while k>0 and n[0] in 'XVJE' :k-=1;n=A[k][1]
        if re.match('L[0-9a-f]{4}$',n):n='%04x'%bnd[max(0,bisect.bisect_right(bnd,int(n[1:],16))-1)]
        S[n]=S.get(n,0)+int(m[3])
print('cycles/frame',int(sum(S.values())/F))
for n,v in sorted(S.items(),key=lambda x:-x[1])[:int(sys.argv[2])]:print('%s %d (%.1f)'%(n,v/F,E.get(n,E.get('L'+n,0))/F),end='; ')
print()
