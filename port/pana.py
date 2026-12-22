import re,sys,bisect
D=sys.argv[1] if len(sys.argv)>1 else 'stp'
sy=[l.split() for l in open(D+'/t.sym')];A=[];
for a,_,n in sy:
    A.append((int(a,16),n))
A.sort();K=[a for a,_ in A]
cost={};cnt={}
for l in open(D+'/prof.txt'):
    m=re.match(r'^([0-9a-f]{8}) .*% \((\d+), (\d+),',l)
    if m:
        a=int(m[1],16);c=int(m[3]);k=bisect.bisect_right(K,a)-1
        n=A[k][1]
        while k>0 and not re.match(r'^L[0-9a-f]{4}$',n) and (n[0] in 'XVJE' and not n.startswith('XC')):k-=1;n=A[k][1]
        cost[n]=cost.get(n,0)+c
tot=sum(cost.values());print('total',tot)
# routine boundaries by call targets
import pickle
bnd=sorted(int(x,16) for x in open('entries.txt').read().split())
R={}
for n,c in cost.items():
    if re.match(r'^L[0-9a-f]{4}$',n):
        a=int(n[1:],16);b=bnd[max(0,bisect.bisect_right(bnd,a)-1)];n='%04x'%b
    R[n]=R.get(n,0)+c
for n,c in sorted(R.items(),key=lambda x:-x[1])[:int(sys.argv[2]) if len(sys.argv)>2 else 34]:print(n,'%.2f%%'%(100*c/tot),c//int(sys.argv[3]) if len(sys.argv)>3 else c)
g={}
for n,c in cost.items():
    k='convert' if re.match(r'^(G[MXRHS]\d+|GNEXT|GSKIP|GCONV|GLINE|GROW)$',n) else 'panel' if re.match(r'^(P[QC]\d+|PLINE|PROW)$|^(TGR|TGN|TGS|TLN|TLE|TROW|TSPR|HC|HB|HD|HU|HM|TCLIP|GMASK|TSKY|TBAR|TROWS)',n) else 'strips' if n[0] in 'WSO' and not n.startswith('SB') and not n.startswith('SL') else 'present' if n.startswith('PRES') else 'game'
    g[k]=g.get(k,0)+c
print({k:v//int(sys.argv[3]) for k,v in g.items()})
t={}
for n,c in cost.items():
    m=re.match(r'^G([MXRHS])\d+$',n)
    if m:t[m[1]]=t.get(m[1],0)+c
print({k:v//int(sys.argv[3]) for k,v in t.items()})
