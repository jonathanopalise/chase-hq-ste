#!/usr/bin/env python3
# Z80 -> 68000 static recompiler (whole program, liveness driven)
import sys,json
from collections import defaultdict,deque
from z80an import *
FL=('C','Z','S','P')
CLB={'none':'', 'z':'Z','nzvc':'CZSP','all':'CZSPX'}
def clob(l):
    p=l.split(None,1);m=p[0];o=p[1] if len(p)>1 else '';b=m.split('.')[0]
    last=o.rsplit(',',1)[-1].strip() if o else ''
    if b in('movea','lea','jmp','jbra','bra','jbsr','exg','movem','nop','pea','adda','suba','dbf','illegal') or b.endswith(':') or b[0]=='|':return ''
    if b[0]=='s' and b in('scs','scc','seq','sne','smi','spl','st','sf'):return ''
    if b[0]=='j' or b in('bcs','bcc','beq','bne','bmi','bpl','bvs','bvc','bra'):return ''
    if last=='%ccr':return 'CZSPX' if b in('move','andi') else 'CX'
    if o.startswith('%sr,'):return '' if last.startswith('%d') else ''   # move from sr leaves flags alone
    if last.startswith('%a') and not last.endswith(')') and b in('move','addq','subq'):return ''
    if b in('btst','bset','bclr','bchg'):return 'Z'
    if b in('move','moveq','tst','cmp','cmpi','cmpa','and','andi','or','ori','eor','eori','not','swap','ext','clr','mulu','divu','rol','ror','cmpm'):return 'CZSP'
    return 'CZSPX'
class X:
    def __init__(s,T,mem,cfg):
        s.T=T;s.mem=mem;s.OV=cfg.get('ov',{});s.TOK=cfg.get('tok',set());s.entry=cfg['entry'];s.extra=cfg.get('extra',[]);s.cfg=cfg
        s.nodes={};s.ver={};s.jrT={};s.smc=set();s.log=[]
        s.discover();s.cfgraph();s.gauge();s.live()
    # ---- discovery
    def dec(s,a):
        t=s.T.get(a)
        if t:
            v={}
            for o in t['op']:
                i=decode(lambda x:o[(x-a)&0xffff] if (x-a)&0xffff<4 else 0,a);v.setdefault(i.op if i.op not in('call','jp') else i.op,i)
            return v
        i=decode(lambda x:s.mem[x],a);return {i.op:i}
    def discover(s):
        own={}
        for a,t in s.T.items():
            for o in t['op']:
                i=decode(lambda x:o[(x-a)&0xffff] if (x-a)&0xffff<4 else 0,a)
                for k in range(i.n):own.setdefault(a+k,a)
        writers=set()
        for a in s.T:
            for i in s.dec(a).values():
                if i.op in('ld8','ld16') and i.args[0][0]=='a':
                    for k in range(1 if i.op=='ld8' else 2):
                        if i.args[0][1]+k in own:writers.add(i.args[0][1]+k)
        for a,t in s.T.items():
            L=t['op'];ins=[decode(lambda x:o[(x-a)&0xffff] if (x-a)&0xffff<4 else 0,a) for o in L];n=min(i.n for i in ins)
            for k in range(n):
                if len({o[k] for o in L})>1:writers.add(a+k)
        s.smc=writers|set(s.cfg.get('smc',()))
        q=deque([s.entry]+list(s.extra));
        while q:
            a=q.popleft()
            if a in s.nodes:continue
            if a not in s.T and a not in s.OV and s.cfg.get('nostat') and s.cfg['nostat'](a):continue
            if a in s.OV:
                ov=s.OV[a];s.nodes[a]=[Ins(a,1,'ov')];
                for t in ov['next']:
                    if t!='ret':q.append(t)
                for t in ov.get('calls',()):q.append(t)
                continue
            v=list(s.dec(a).values());s.nodes[a]=v
            for t in s.succ0(a):q.append(t)
        s.order=sorted(s.nodes)
    def smcop(s,a,n):return any((a+k) in s.smc for k in range(n))
    def targets(s,i):
        "possible targets of a jump/call instr incl. smc variants"
        ta=i.args[2]
        if ta is not None and (s.smcop(ta,2) if (len(i.args)<4 or i.args[3]!='jr') else s.smcop(ta,1)):
            t=set()
            if len(i.args)>3 and i.args[3]=='jr' or i.op=='djnz':
                if i.a in s.jrT:return s.jrT[i.a]
                base=i.a+2;run=set();x=base
                # targets are positions inside the following run of identical pushes (plus one past it)
                lo=base
                ex=[ (base+s8(o[1]))&0xffff for o in s.T[i.a]['op']] if i.a in s.T else [i.args[1]]
                run|=set(ex)
                for e in ex:
                    y=e
                    while y-base<127 and s.mem[y]==s.mem[e]:run.add(y);y+=1
                    run.add(y)
                    y=e
                    while y>base and s.mem[y-1]==s.mem[e]:y-=1;run.add(y)
                for e in ex:
                    p=s.mem[e:e+2]
                    if s.mem[e+2:e+4]==p and p[0]!=p[1]:
                        y=e
                        while y-base<126 and s.mem[y:y+2]==p:run.add(y);y+=2
                        run.add(y);y=e
                        while y-2>=base and s.mem[y-2:y]==p:y-=2;run.add(y)
                run|={t for t in range(base,base+0x60) if t in s.T and s.T[t]['sd']==2 or t in run}
                s.jrT[i.a]=run;return run
            if i.a in s.T:
                for o in s.T[i.a]['op']:t.add(o[1]|o[2]<<8)
            t|=set(s.cfg.get('smct',{}).get(i.a,()))
            t.add(i.args[1]);return t
        return {i.args[1]}
    def succ0(s,a):
        "all static successors (incl call targets and return sites)"
        r=set()
        for i in s.nodes[a]:
            nx=(a+i.n)&0xffff
            if i.op=='jp':
                r|=s.targets(i)
                if i.args[0]:r.add(nx)
            elif i.op=='djnz':r|={i.args[0],nx}
            elif i.op=='call':r|=s.targets(i);r.add(nx)
            elif i.op=='ret':
                if i.args[0]:r.add(nx)
                if a in s.T:r|=s.T[a]['tg']
            elif i.op=='jpr':r|=s.T[a]['tg'] if a in s.T else set();r|=set(s.cfg.get('jpt',{}).get(a,()))
            elif i.op=='ov':pass
            else:r.add(nx)
        return r
    # ---- interprocedural graph for liveness/gauge
    def cfgraph(s):
        N=s.nodes;s.S=defaultdict(set)   # dataflow successors
        callers=defaultdict(set)          # entry -> return sites
        intra=defaultdict(set)
        s.rets=set()
        for a in N:
            for i in N[a]:
                nx=(a+i.n)&0xffff
                if i.op=='ov':
                    ov=s.OV[a]
                    for t in ov['next']:
                        if t=='ret':s.rets.add(a)
                        else:intra[a].add(t);s.S[a].add(t)
                    continue
                if i.op=='call':
                    for t in s.targets(i):callers[t].add(nx);s.S[a].add(t)
                    intra[a].add(nx)
                    if i.args[0]:s.S[a].add(nx)
                elif i.op=='ret':
                    s.rets.add(a)
                    if i.args[0]:intra[a].add(nx);s.S[a].add(nx)
                    if a in s.T:
                        for t in s.T[a]['tg']:s.S[a].add(t);intra[a].add(t)
                elif i.op=='jp':
                    for t in s.targets(i):intra[a].add(t);s.S[a].add(t)
                    if i.args[0]:intra[a].add(nx);s.S[a].add(nx)
                elif i.op=='djnz':
                    for t in(i.args[0],nx):intra[a].add(t);s.S[a].add(t)
                elif i.op=='jpr':
                    for t in s.succ0(a):intra[a].add(t);s.S[a].add(t)
                else:intra[a].add(nx);s.S[a].add(nx)
        s.intra=intra;s.callers=callers;s.retsucc=defaultdict(set)
        allrs=set().union(*callers.values()) if callers else set()
        for e in callers:
            seen={e};st=[e];pr=False
            while st:
                x=st.pop()
                if x in s.rets:s.retsucc[x]|=callers[e]
                for y in intra[x]:
                    if y not in seen:seen.add(y);st.append(y)
        for a,t in s.T.items():
            if t['pr'] and a in N:
                st=[a];seen={a}
                while st:
                    x=st.pop()
                    if x in s.rets:s.retsucc[x]|=allrs
                    for y in intra[x]:
                        if y not in seen:seen.add(y);st.append(y)
        for r in s.rets:s.S[r]|=s.retsucc[r]
        s.P=defaultdict(set)
        for a in s.S:
            for b in s.S[a]:s.P[b].add(a)
        s.allrs=allrs
        # leaders
        s.leader={s.entry}|allrs|set(callers)|set(s.OV)
        for a in N:
            is_t=any(i.op in('jp','djnz','jpr','ret','call','ov') for i in N[a]) or len(N[a])>1
            if is_t:
                for b in s.succ0(a) if a not in s.OV else [t for t in s.OV[a]['next'] if t!='ret']:s.leader.add(b)
        cnt=defaultdict(int)
        for a in N:
            for b in intra[a]:cnt[b]+=1
        for b,c in cnt.items():
            if c>1:s.leader.add(b)
    # ---- exx gauge: label 0/1 for "which physical set is active on entry"
    def gauge(s):
        par={};
        def find(x):
            p=0;path=[]
            while par.setdefault(x,(x,0))[0]!=x:
                path.append((x,p));q=par[x];p^=q[1];x=q[0]
            for y,pp in path:par[y]=(x,p^pp)
            return x,p
        def union(x,y,rel):
            a,pa=find(x);b,pb=find(y)
            if a==b:return (pa^pb)==rel
            par[a]=(b,pa^pb^rel);return True
        s.bad=[]
        def flip(a):return 1 if any(i.op=='exx' for i in s.nodes[a]) or (a in s.OV and s.OV[a].get('exx')) else 0
        s.flip=flip
        # label at exit of node a = L[a]^flip(a). node keys: ('i',a) entry; ret-site edge key ('r',a)=label delivered at return site
        hard=[]
        for r in s.rets:
            for t in s.retsucc[r]:hard.append((('i',r),('r',t),flip(r)))
            if r in s.T:
                for t in s.T[r]['tg']:hard.append((('i',r),('r',t),flip(r)))
        for h in hard:
            if not union(*h):s.bad.append(h)
        w=lambda a:s.T[a]['n'] if a in s.T else 0
        edges=[]
        for a in s.nodes:
            rs=s.retsucc.get(a,set())|(s.T[a]['tg'] if a in s.T and any(i.op=='ret' for i in s.nodes[a]) else set())
            for b in s.S[a]:
                if b in rs and b not in s.intra[a]:continue
                if b in rs and any(i.op=='ret' for i in s.nodes[a]) and b in s.T.get(a,{'tg':()})['tg']:continue
                edges.append((min(w(a),w(b)),('i',a),('i',b),flip(a)))
        for t in s.allrs|{t for a in s.rets if a in s.T for t in s.T[a]['tg']}:edges.append((w(t),('r',t),('i',t),0))
        s.mis=set();cost=0
        for e in sorted(edges,key=lambda e:-e[0]):
            if not union(e[1],e[2],e[3]):s.mis.add((e[1],e[2]));cost+=e[0]
        s.L={}
        for a in s.nodes:s.L[a]=find(('i',a))[1]
        # component roots may differ: labels relative to root; roots independent => consistent anyway
        s.log.append('gauge: %d hard conflicts, %d soft mismatches weight %d'%(len(s.bad),len(s.mis),cost))
    def edgemis(s,a,b,viaret=False):
        return ((('r',b) if viaret else ('i',a)),('i',b)) in s.mis
    # ---- register use/def on physical names. active set k -> names like 'B0'
    def ud(s,a):
        if a in s.OV:
            ov=s.OV[a];k=s.L[a];M=lambda S:{(x[:-1]+str(1-k) if x.endswith("'") and x[0] in 'BCDEHL' and len(x)==2 else x+str(k) if x in tuple('BCDEHL') else x) for x in S}|({'C'} if 'C' in S else set())
            return M(ov.get('use',())),M(ov.get('def',()))
        U=set();D=None
        for i in s.nodes[a]:
            u,d=s.ud1(i,s.L[a]);U|=u;D=d if D is None else D&d
        if len(s.nodes[a])>1:
            pass
        return U,D or set()
    def ud1(s,i,k):
        u=set();d=set();op=i.op;ar=i.args
        def rn(r):
            if r in 'BCDEHL':return r+str(k)
            return r
        def rr(p):
            if p in('IX','IY'):return {p}
            if p=='SP':return set()
            if p=='AF':return {'A','C','Z','S','P'}
            return {p[0]+str(k),p[1]+str(k)}
        def rd(o):
            if o[0]=='r':
                if o[1] in('BC','DE','HL','IX','IY','SP'):u.update(rr(o[1]))
                elif o[1][0] in 'XY':u.add('I'+o[1][0])
                else:u.add(rn(o[1]))
            elif o[0]=='m':u.update(rr(o[1]))
            elif o[0]=='x':u.add(o[1])
        def wr(o):
            if o[0]=='r':
                if o[1] in('BC','DE','HL','IX','IY','SP'):d.update(rr(o[1]))
                elif o[1][0] in 'XY':u.add('I'+o[1][0]);d.add('I'+o[1][0])
                else:d.add(rn(o[1]))
            else:rd(o)
        A4={'C','Z','S','P'}
        if op in('ld8','ld16'):rd(ar[1]);wr(ar[0])
        elif op in('inc8','dec8'):rd(ar[0]);wr(ar[0]);d|={'Z','S','P'}
        elif op in('inc16','dec16'):u|=rr(ar[0]);d|=rr(ar[0])
        elif op=='add16':u|=rr(ar[0])|rr(ar[1]);d|=rr(ar[0])|{'C'}
        elif op in('adc16','sbc16'):
            u|=rr(ar[0])|rr(ar[1])|{'C'};d|=rr(ar[0])|A4
        elif op=='alu':
            if not(ar[1]==('r','A') and ar[0] in('xor','sub')):u.add('A');rd(ar[1])
            if ar[0] in('adc','sbc'):u.add('C')
            if ar[0]!='cp':d.add('A')
            d|=A4
        elif op in ROT:
            rd(ar[0]);wr(ar[0]);d|=A4
            if op in('rl','rr'):u.add('C')
        elif op in('rlca','rrca'):u.add('A');d|={'A','C'}
        elif op in('rla','rra'):u|={'A','C'};d|={'A','C'}
        elif op=='bit':rd(ar[1]);d|={'Z','S','P'}
        elif op in('set','res'):rd(ar[1]);wr(ar[1])
        elif op=='cpl':u.add('A');d.add('A')
        elif op=='neg':u.add('A');d|={'A'}|A4
        elif op=='daa':u|={'A','C'};d|={'A'}|A4
        elif op=='scf':d.add('C')
        elif op=='ccf':u.add('C');d.add('C')
        elif op=='push':u|=rr(ar[0]);
        elif op=='pop':d|=rr(ar[0])
        elif op=='exde':pass
        elif op=='ldsp':u|=rr(ar[0])
        elif op=='exsp':u|=rr(ar[0]);d|=rr(ar[0])
        elif op=='jpr':u|=rr(ar[0])
        elif op=='djnz':u.add(rn('B'));d.add(rn('B'))
        elif op in('jp','ret','call'):
            c=ar[0]
            if c in('PE','PO'):u|=rr('BC')
            elif c:u.add({'NZ':'Z','Z':'Z','NC':'C','C':'C','PO':'P','PE':'P','P':'S','M':'S'}[c])
        elif op in('ldi','ldd'):u|=rr('BC')|rr('DE')|rr('HL');d|=rr('BC')|rr('DE')|rr('HL')
        elif op in('ldir','lddr'):u|=rr('BC')|rr('DE')|rr('HL');d|=rr('BC')|rr('DE')|rr('HL')|{'P'}
        elif op=='out':u|={rn('B'),rn('C')};rd(ar[0])
        elif op=='in':u|={rn('B'),rn('C')};d|=A4-{'C'};wr(ar[0])
        elif op=='cpir':u|=rr('BC')|rr('HL')|{'A'};d|=rr('BC')|rr('HL')|{'Z','S','P'}
        return u,d
    ALLR={x+k for x in 'BCDEHL' for k in '01'}|{'A','IX','IY',"A'","C'","Z'","S'","P'",'C','Z','S','P'}
    def xfer(s,a,out):
        ins=s.nodes[a]
        if a not in s.OV and ins[0].op=='exaf':
            m={'A':"A'","A'":'A','C':"C'",'Z':"Z'",'S':"S'",'P':"P'","C'":'C',"Z'":'Z',"S'":'S',"P'":'P'}
            return {m.get(x,x) for x in out}
        if a not in s.OV and ins[0].op=='exde':
            k=str(s.L[a]);m={'D'+k:'H'+k,'H'+k:'D'+k,'E'+k:'L'+k,'L'+k:'E'+k};return {m.get(x,x) for x in out}
        u,d=s.UD[a];return u|(out-d)
    def swapset(s,S):return {(x[0]+('1' if x[1]=='0' else '0')) if len(x)==2 and x[1] in '01' else x for x in S}
    def live(s):
        s.UD={a:s.ud(a) for a in s.nodes};LI={a:set() for a in s.nodes}
        wl=deque(sorted(s.nodes,reverse=True));inq=set(s.nodes)
        s.LO={}
        while wl:
            a=wl.popleft();inq.discard(a);o=set()
            for b in s.S[a]:
                if b not in LI:continue
                rs=b in s.retsucc.get(a,()) or (a in s.T and b in s.T[a]['tg'] and any(i.op=='ret' for i in s.nodes[a]))
                v=LI[b]
                if s.edgemis(a,b,rs):v=s.swapset(v)
                o|=v
            s.LO[a]=o;n=s.xfer(a,o)
            if n!=LI[a]:
                LI[a]=n
                for p in s.P[a]:
                    if p not in inq and p in LI:wl.append(p);inq.add(p)
        s.LI=LI
