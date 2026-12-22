from z80an import *
from xlat import *
T=load_traces();snap=bytearray(open('snap.bin','rb').read()[:65536]);lev=open('levels.bin','rb').read()
snap[0x59ab:0x79ab]=lev[5*8192:6*8192]
if __name__=='__main__':
    import time;t=time.time();sys.setrecursionlimit(10000)
    x=X(T,snap,dict(entry=0x300))
    print(len(x.nodes),'nodes',sum(a in T for a in x.nodes),'executed;',time.time()-t,x.log);print('bad',x.bad[:10]);print('mis',sorted(x.mis,key=str)[:60])
    un=[a for a in x.nodes if a not in T];r=[]
    for a in sorted(un):
        if r and a-r[-1][1]<=4:r[-1][1]=a;r[-1][2]+=1
        else:r.append([a,a,1])
    print('unexecuted',len(un),' '.join('%04x-%04x'%(a,b) for a,b,c in r))
    print('notreached',[hex(a) for a in T if a not in x.nodes][:20])
    c=defaultdict(int)
    for a in x.nodes:
        for i in x.nodes[a]:
            if i.op=='bad' or i.op in('halt','inn','outn','cpir','ldd','exsp','adc16','di','ei','daa'):c[i.op,hex(a)]+=1
    print(dict(c)); print('live at entry',x.LI[0x300])
