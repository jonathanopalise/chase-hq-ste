from xlat import *
def lab(a):return 'L%04x'%a
CCN={'NZ':('Z','bne'),'Z':('Z','beq'),'NC':('C','bcc'),'C':('C','bcs'),'P':('S','bpl'),'M':('S','bmi'),'PO':('P','bvc'),'PE':('P','bvs')}
INV={'bne':'beq','beq':'bne','bcc':'bcs','bcs':'bcc','bpl':'bmi','bmi':'bpl','bvc':'bvs','bvs':'bvc'}
T0='(%a6)';T1='1(%a6)';FS='2(%a6)';BASE='-4(%a6)';BW='-2(%a6)';BWL='-1(%a6)';ALTA='8(%a6)';ALTF='6(%a6)'
class G(X):
    def generate(s):
        s.out=[];s.stubs=[];s.warn=[];s.stat=defaultdict(int);s.nid=0
        # P (parity/overflow) handling: which nodes need ldi-style P
        s.popaf=any('C' in s.LO[a] or 'Z' in s.LO[a] or 'S' in s.LO[a] for a in s.nodes for i in s.nodes[a] if i.op=='pop' and i.args[0]=='AF')
        order=s.order;s.idx={a:k for k,a in enumerate(order)};k=0;prev=None
        while k<len(order):
            a=order[k]
            fall=prev is not None and prev==a
            start=a in s.leader or not fall
            if start:
                if fall:s.canon()
                s.loc='CCR';s.xv=False;s.cz=None;s.cache={}
            s.out.append(lab(a)+':')
            n,prev=s.node(a,k);k+=n
            if prev is not None and (k>=len(order) or order[k]!=prev):
                s.canon();s.out.append('\tjbra '+lab(prev));prev=None
        for r,t in sorted(s.retstub):s.stubs+=['R%04x:'%t,'\texg %d1,%d5','\texg %d2,%d6','\texg %d3,%d7','\tjbra '+lab(t)]
        return s.out+s.stubs
    def new(s,p='X'):s.nid+=1;return '%s%d'%(p,s.nid)
    # ---- flag location management
    def e(s,*l):
        for x in l:s.out.append('\t'+x)
    def canon(s):
        if s.loc=='MEM':s.e('move.w %s,%%ccr'%FS);s.loc=s.mloc
        if s.loc=='X':s.e('moveq #0,%d4','subx.b %d4,%d4');s.loc='CCR';s.xv=True
    def tomem(s):
        if s.loc!='MEM':s.e('move.w %%sr,%s'%FS);s.mloc=s.loc;s.loc='MEM'
    def emit(s,lines,fdef,fout,after=('CCR',False)):
        """lines define flags fdef (already restricted to live) ; others live flags must survive"""
        th={f for f in fout if f in FL}-set(fdef)
        c=set()
        for l in lines:c|=set(clob(l))
        if not fdef:
            if th and s.loc!='MEM':
                if s.loc=='CCR' and not(c&th):
                    if 'X' in c:s.xv=False
                elif s.loc=='X' and 'X' not in c:pass
                elif s.loc=='CCR' and th=={'C'} and s.xv and 'X' not in c:s.loc='X'
                else:s.tomem()
            s.e(*lines)
            if not th:
                if 'X' in c:s.xv=False
        elif not(c&th) and s.loc=='CCR' or not th:
            s.e(*lines);s.loc,s.xv=after if after[0]!='MEMX' else ('MEM',False)
            if after[0]=='MEMX':s.mloc='CCR'
        else:
            s.tomem();ml=s.mloc;s.stat['mixed']+=1
            m={'C':1,'Z':4,'S':8,'P':2};k=sum(m[f] for f in fdef)
            if after[0]=='CCR':
                s.e(*lines);s.e('move.w %sr,%d4')
            elif after[0]=='X':
                s.e(*lines);s.e('moveq #0,%d4','subx.b %d4,%d4','move.w %sr,%d4')
            else:raise Exception('mixed after MEMX')
            if ml=='X':
                assert th=={'C'};s.e('and.w #%d,%%d4'%k,'btst #4,%d+1(%%a6)'%2);l=s.new();s.e('beq.s '+l,'addq.w #1,%d4');s.out.append(l+':');s.e('move.w %%d4,%s'%FS)
            else:
                s.e('and.w #%d,%%d4'%k,'and.w #%d,%s'%(15-k,FS),'or.w %%d4,%s'%FS)
            s.loc='MEM';s.mloc='CCR';s.xv=False
    def needX(s):
        "make X hold carry"
        if s.loc=='MEM':s.canon() if s.mloc!='X' else (s.e('move.w %s,%%ccr'%FS),setattr(s,'loc','X'))
        if s.loc=='X':return
        if s.xv:return
        s.e('scs %d4','add.b %d4,%d4')
    # ---- operand helpers. return (prelines, ea). reg numbers by gauge label
    def dn(s,pair):
        return '%%d%d'%({'BC':1,'DE':2,'HL':3}[pair]+(4 if s.k else 0))
    def lo(s,r):return {'C':s.dn('BC'),'E':s.dn('DE'),'L':s.dn('HL'),'A':'%d0'}[r]
    def pairof(s,r):return {'B':'BC','C':'BC','D':'DE','E':'DE','H':'HL','L':'HL'}[r]
    def mate(s,r):return {'B':'C','D':'E','H':'L','C':'B','E':'D','L':'H'}[r]
    def isdead(s,r):return r+str(s.k) not in s.lo_
    def ixr(s,p):return '%a2' if p in('IX','X') else '%a3'
    def absn(s,n):
        d=(n&0xffff)-0x8000
        return '(%%a5)'%() if d==0 else '%d(%%a5)'%d
    def ptr(s,pair):
        r='%a1' if pair=='DE' else '%a0';d=s.dn(pair)
        if s.cache.get(r)==d:return [],r
        s.cache[r]=d;return ['movea.l %s,%s'%(d,r)],r
    def kill(s,pair):
        d=s.dn(pair) if pair in('BC','DE','HL') else pair
        for r in list(s.cache):
            if s.cache[r]==d:del s.cache[r]
    def imm8(s,o):
        if s.smcop(o[2],1):return s.absn(o[2])
        return '#%d'%o[1]
    def rd8(s,o,forcereg=None):
        "source operand"
        t=o[0]
        if t=='i8':return [],s.imm8(o)
        if t=='a':return [],s.absn(o[1])
        if t=='m':
            p,r=s.ptr(o[1]);return p,'(%s)'%r
        if t=='x':
            d='%d'%o[2]
            if s.smcop(o[3],1):raise Exception('smc disp')
            return [],('%s(%s)'%(d,s.ixr(o[1])) if o[2] else '(%s)'%s.ixr(o[1]))
        r=o[1]
        if r in('A','C','E','L'):return [],s.lo(r)
        if r in('B','D','H'):return ['move.w %s,%s'%(s.dn(s.pairof(r)),T0)],T0
        return ['move.w %s,%s'%(s.ixr(r[0]),BW)],(BW if r[1]=='H' else BWL)
    def wrhi(s,r,src,pre=()):
        "write byte operand src into high reg"
        d=s.dn(s.pairof(r));dead=s.isdead(s.mate(r));s.kill(s.pairof(r))
        L=list(pre)
        if src.startswith('#') and not L:
            v=int(src[1:])
            if dead:return ['move.w #%d,%s'%(v<<8,d)]
            if v==0:return ['and.w #255,%s'%d]
            if v==255:return ['or.w #-256,%s'%d]
            return ['and.w #255,%s'%d,'or.w #%d,%s'%(v<<8 if v<128 else (v<<8)-65536,d)]
        if src==T0:
            if dead:return L+['move.w %s,%s'%(T0,d)]
            return L+['move.b %s,%s'%(d,T1),'move.w %s,%s'%(T0,d)]
        if dead:return L+['move.b %s,%s'%(src,T0),'move.w %s,%s'%(T0,d)]
        return L+['move.w %s,%s'%(d,T0),'move.b %s,%s'%(src,T0),'move.w %s,%s'%(T0,d)]
    def wr8(s,o,src,pre=()):
        t=o[0]
        if t=='r':
            r=o[1]
            if r in('B','D','H'):return s.wrhi(r,src,pre)
            if r in('A','C','E','L'):
                if r!='A':s.kill(s.pairof(r))
                return list(pre)+(['moveq #%d,%%d0'%s8(int(src[1:]))] if r=='A' and src[0]=='#' else ['move.b %s,%s'%(src,s.lo(r))])
            a=s.ixr(r[0]);return list(pre)+['move.w %s,%s'%(a,BW),'move.b %s,%s'%(src,BW if r[1]=='H' else BWL),'movea.l %s,%s'%(BASE,a)]
        p,ea=s.rd8(o)
        return list(pre)+p+['move.b %s,%s'%(src,ea) if src!='#0' else 'clr.b '+ea]
    def token(s,a):return '#%s-ST'%lab(a) if ('r',a) not in s.retstub else '#R%04x-ST'%a
    # ---- branch with exx mismatch stubs
    def tgt(s,a,t,viaret=False):
        if t not in s.nodes:
            s.warn.append('branch to untranslated %04x from %04x'%(t,a));return s.trap(a,t)
        if s.edgemis(a,t,viaret):
            l=s.new('E');s.stubs+=[l+':','\texg %d1,%d5','\texg %d2,%d6','\texg %d3,%d7','\tjbra '+lab(t)];return l
        return lab(t)
    def trap(s,a,t):
        l=s.new('T');s.stubs+=[l+':','\tmove.l #0x%04x%04x,TRAPINF'%(a,t),'\tjmp TRAP'];return l
    def fallto(s,a,t):
        "emit fallthrough edge"
        if t not in s.nodes:
            s.canon();s.e('jbra '+s.trap(a,t));return None
        if s.edgemis(a,t):s.e('exg %d1,%d5','exg %d2,%d6','exg %d3,%d7');s.cache={}
        return t
    def callto(s,a,ret,targets,smca=None):
        s.flags_sync_for_call(ret)
        return
    @property
    def retstub(s):
        if not hasattr(s,'_rs'):
            s._rs=set()
            for t in s.allrs|{t for a in s.rets if a in s.T for t in s.T[a]['tg']}:
                if (('r',t),('i',t)) in s.mis:s._rs.add(('r',t))
        return s._rs
    # ---- main per-node
    def node(s,a,k):
        s.k=s.L[a];s.lo_=s.LO[a];vs=s.nodes[a];s.a=a
        if a in s.OV:
            ov=s.OV[a]
            if any(f in s.LO[a] for f in FL) and not ov.get('flags') and set(FL)&s.LO[a]-set(ov.get('def',())):s.warn.append('flags live over override %04x %s'%(a,set(FL)&s.LO[a]))
            s.canon();sub=lambda l:l.replace('{BC}',s.dn('BC')).replace('{DE}',s.dn('DE')).replace('{HL}',s.dn('HL')).replace("{BC'}",'%%d%d'%(5-4*s.k)).replace("{DE'}",'%%d%d'%(6-4*s.k)).replace("{HL'}",'%%d%d'%(7-4*s.k))
            import re as _re
            for l in ov['asm'].strip('\n').split('\n'):
                l=sub(l);l=_re.sub(r'\{J:(\w+)\}',lambda m:s.tgt(a,int(m[1],16)),l);l=_re.sub(r'\{TOK:(\w+)\}',lambda m:s.token(int(m[1],16)),l);s.out.append(l)
            s.loc='CCR';s.xv=False;s.cache={}
            if ov['next'] and ov['next'][0]!='ret' and not ov.get('nofall'):
                return 1,s.fallto(a,ov['next'][0])
            if ov['next']==['ret']:s.ret()
            return 1,None
        if len(vs)>1:return 1,s.variants(a,vs)
        # fused groups
        g=s.fuse(a,k)
        if g:return g
        i=vs[0];return 1,s.ins(a,i)
    def variants(s,a,vs):
        s.canon();s.e('cmp.b #%d,%s'%(0,'(%a5)') if 0 else '|variants')
        end=[];nxt=None;need=any(f in s.LI[a] for f in FL)
        st=(s.loc,s.xv)
        for q,i in enumerate(vs):
            op=s.T[a]['op'];b=[o for o in op if decode(lambda x:o[(x-a)&0xffff] if (x-a)&0xffff<4 else 0,a).op==i.op][0]
            l=s.new('V')
            if q<len(vs)-1:
                if need:s.tomem();
                s.e('cmp.b #%d,%s'%(b[0],s.absn(a)),'jbne '+l)
            if need:s.loc='MEM';s.mloc='CCR'
            else:s.loc='CCR'
            s.xv=False;s.cache={}
            n=s.ins(a,i)
            if n is not None:s.canon();s.e('jbra '+s.tgt0(n))
            s.out.append(l+':')
        s.loc='CCR';s.xv=False;s.cache={}
        return None
    def tgt0(s,t):return lab(t)
    def ret(s):s.canon();s.e('movea.w (%sp)+,%a0','jmp (%a6,%a0.w)')
    def ins(s,a,i):
        op=i.op;ar=i.args;L=s.lo_;nx=(a+i.n)&0xffff;fo={f for f in FL if f in L};E=s.emit
        U,D=s.ud1(i,s.k);fd={f for f in fo if f in D and (f!='P' or op=='ldi')};fo=fo-({'P'} if 'P' in D and op!='ldi' else set())
        cz=s.cz
        if fd or D&{'C'}:s.cz=None
        if cz is not None and 'C' not in D:s.cz=cz
        need=[f for f in FL if f in U]
        if op=='nop' or op in('di','ei'):pass
        elif op=='exx':pass
        elif op=='ld8':s.ld8(ar[0],ar[1],fo)
        elif op=='ld16':s.ld16(a,ar[0],ar[1],fo,i)
        elif op in('inc8','dec8'):s.incdec(op,ar[0],fd,fo)
        elif op in('inc16','dec16'):
            r=ar[0];q='addq' if op=='inc16' else 'subq'
            if r=='SP':E(['%s.w #1,%s'%(q,'%a4' if s.T.get(a,{'sd':1})['sd']==2 else '%sp')],(),fo)
            elif r in('IX','IY'):E(['%s.w #1,%s'%(q,s.ixr(r))],(),fo)
            else:s.kill(r);E(['%s.w #1,%s'%(q,s.dn(r))],(),fo)
        elif op=='add16':
            r,q=ar
            if q=='SP':
                m=s.T[a]['sd'];assert m in(1,2);s.kill(r);E(['move.w %s,%%d4'%('%a4' if m==2 else '%sp'),'add.w %%d4,%s'%s.dn(r)],fd,fo,('CCR',True));return s.fallto(a,nx)
            if r in('IX','IY'):
                x=s.ixr(r);src=s.dn(q) if q not in('IX','IY') else '%d4'
                E(['move.w %s,%%d4'%x,'add.w %s,%%d4'%src]+([] if fd else ['move.w %%d4,%s'%BW,'movea.l %s,%s'%(BASE,x)]),fd,fo,('CCR',True))
                if fd:s.emit(['move.w %%d4,%s'%BW,'movea.l %s,%s'%(BASE,x)],(),fo)
            else:s.kill(r);E(['add.w %s,%s'%(s.dn(q),s.dn(r))],fd,fo,('CCR',True))
        elif op in('sbc16','adc16'):
            r,q=ar;s.kill(r);m='sub' if op=='sbc16' else 'add'
            if cz==0:E(['%s.w %s,%s'%(m,s.dn(q),s.dn(r))],fd,fo,('CCR',True))
            else:
                s.needX();pre=[]
                if 'Z' in fd:pre=['move.w %%sr,%s'%T0,'or.w #4,%s'%T0,'move.w %s,%%ccr'%T0]
                s.loc='CCR';E(pre+['%sx.w %s,%s'%(m,s.dn(q),s.dn(r))],fd,fo,('CCR',True))
        elif op=='alu':s.alu(ar[0],ar[1],fd,fo,cz)
        elif op in ROT:s.rot(op,ar[0],fd,fo)
        elif op in('rlca','rrca','rla','rra'):
            if op in('rla','rra'):
                s.needX();s.loc='CCR' if s.loc!='X' or not (fo-fd) else s.loc;E(['rox%s.b #1,%%d0'%('l' if op=='rla' else 'r')],fd,fo,('CCR',True))
            else:E(['ro%s.b #1,%%d0'%('l' if op=='rlca' else 'r')],fd,fo,('CCR',False))
        elif op=='bit':
            n,o=ar
            if 'S' in fd or 'P' in fd:s.warn.append('bit S/P live %04x'%a)
            if o[0]=='r' and o[1] in 'ACELBDH':
                r=o[1];l=['btst #%d,%s'%(n+(8 if r in 'BDH' else 0),s.lo(r) if r in 'ACEL' else s.dn(s.pairof(r)))]
            else:p,ea=s.rd8(o);l=p+['btst #%d,%s'%(n,ea)]
            E(l,fd,fo,('CCR',s.xv))
        elif op in('set','res'):
            n,o=ar;m='bset' if op=='set' else 'bclr'
            if o[0]=='r' and o[1] in 'ACELBDH':
                r=o[1];
                if r!='A':s.kill(s.pairof(r))
                l=['%s #%d,%s'%(m,n+(8 if r in 'BDH' else 0),s.lo(r) if r in 'ACEL' else s.dn(s.pairof(r)))]
            else:p,ea=s.rd8(o);l=p+['%s #%d,%s'%(m,n,ea)]
            E(l,(),fo)
        elif op=='cpl':E(['not.b %d0'],(),fo)
        elif op=='neg':E(['neg.b %d0'],fd,fo,('CCR',True))
        elif op=='daa':s.warn.append('raw daa %04x'%a);s.e('jbra '+s.trap(a,a))
        elif op=='scf':
            if fo-{'C'}:E(['or.b #0x11,%ccr'],fd,fo,('CCR',True)) if fd else None
            elif fd:E(['st %d4','add.b %d4,%d4'],fd,fo,('CCR',True))
            s.cz=1
        elif op=='ccf':
            if fd:
                s.canon();v=s.xv;s.e('eor.b #0x11,%ccr' if v else 'eor.b #1,%ccr');s.loc='CCR';s.xv=v
        elif op=='push':s.push(a,ar[0],fo)
        elif op=='pop':s.pop(a,ar[0],fd,fo)
        elif op=='exde':
            s.cache={};E(['exg %s,%s'%(s.dn('DE'),s.dn('HL'))],(),fo)
        elif op=='exaf':s.exaf(L)
        elif op=='ldsp':
            m=s.spmode_after(a,i)
            src=s.dn('HL') if ar[0]=='HL' else s.ixr(ar[0])
            E(['movea.l %s,%s'%(src,'%a4' if m==2 else '%sp')],(),fo)
        elif op=='exsp':
            d=s.dn('HL');s.kill('HL');E(['move.w (%sp),%d4','move.w %s,(%%sp)'%d,'move.w %%d4,%s'%d],(),fo)
        elif op in('ldi','ldd'):
            p1,r1=s.ptr('HL');p2,r2=s.ptr('DE');q='addq' if op=='ldi' else 'subq'
            l=p1+p2+['move.b (%s),(%s)'%(r1,r2),'%s.w #1,%s'%(q,s.dn('HL')),'%s.w #1,%s'%(q,s.dn('DE'))]
            s.kill('HL');s.kill('DE')
            bcl=not(s.isdead('B') and s.isdead('C'))
            if bcl:l.append('subq.w #1,%s'%s.dn('BC'));s.kill('BC')
            E(l,fd,fo,('CCR',False))
        elif op in('ldir','lddr'):
            if 'P' in fd:s.warn.append('ldir P')
            p1,r1=s.ptr('HL');p2,r2=s.ptr('DE');b=s.dn('BC');h=s.dn('HL');d=s.dn('DE')
            l=['movea.l %s,%%a0'%h,'movea.l %s,%%a1'%d]
            if op=='ldir':l+=['add.w %s,%s'%(b,h),'add.w %s,%s'%(b,d),'move.w %s,%%d4'%b,'jbsr LDIR','clr.w %s'%b]
            else:l+=['sub.w %s,%s'%(b,h),'sub.w %s,%s'%(b,d),'move.w %s,%%d4'%b,'jbsr LDDR','clr.w %s'%b]
            s.cache={}
            if fo-fd:s.tomem()
            E(l,(),fo)
        elif op in('out','in','inn','outn','halt','bad','cpir'):
            s.warn.append('%s at %04x'%(op,a));s.canon();s.e('jbra '+s.trap(a,a));return None
        # ---- control
        elif op=='jp':
            t=i.args[1];ts=s.targets(i)
            if len(ts)==1 and t in ts and not(s.smcop(ar[2],2 if ar[3]=='jp' else 1)):
                if ar[0]:s.bcc(ar[0],s.tgt(a,t))
                else:
                    s.canon()
                    if s.idx.get(t)==s.idx[a]+1 and not s.edgemis(a,t):return t
                    s.e('jbra '+s.tgt(a,t));return None
            else:
                l=None
                if ar[0]:
                    l=s.new();f,b=CCN[ar[0]];s.canon();s.e('j%s %s'%(INV[b],l))
                s.smcjump(a,i,ts)
                if l:s.out.append(l+':');s.loc='CCR'
                else:return None
        elif op=='djnz':
            d=s.dn('BC');s.kill('BC');t=s.tgt(a,ar[0])
            if fo:
                s.tomem();l=s.new();s.e('sub.w #256,%s'%d,'cmp.w #256,%s'%d,'jbcs '+l,'move.w %s,%%ccr'%FS)
                if s.mloc=='X':s.e('moveq #0,%d4','subx.b %d4,%d4')
                s.e('jbra '+t);s.out.append(l+':');s.canon()
            else:s.e('sub.w #256,%s'%d,'cmp.w #256,%s'%d,'jbcc '+t);s.loc='CCR';s.xv=False
        elif op=='jpr':
            ts=sorted(s.T[a]['tg'] if a in s.T else [],key=lambda t:-(s.T[t]['n'] if t in s.T else 0))
            if fo:s.warn.append('flags over jp(r) %04x %s'%(a,fo))
            src=s.dn('HL') if ar[0]=='HL' else '%d4'
            if ar[0]!='HL':s.e('move.w %s,%%d4'%s.ixr(ar[0]))
            for t in ts:s.e('cmp.w #%d,%s'%(t if t<32768 else t-65536,src),'jbeq '+s.tgt(a,t))
            s.e('move.w %s,%%d4'%src) if src!='%d4' else None
            s.e('move.w %d4,TRAPINF+2','move.w #0x%04x,TRAPINF'%a,'jmp TRAP');return None
        elif op=='call':
            l=None
            if ar[0]:
                l=s.new();f,b=CCN[ar[0]];s.canon();s.e('j%s %s'%(INV[b],l));
            sv=(s.loc,s.xv)
            fin=set()
            for t in s.targets(i):fin|={f for f in FL if f in s.LI.get(t,())}
            if fin:s.tomem()
            s.e('move.w %s,-(%%sp)'%s.token(nx))
            if fin:s.canon()
            ts=s.targets(i)
            if s.smcop(ar[2],2) if ar[2] else False:s.smcjump(a,i,ts)
            else:s.e('jbra '+s.tgt(a,ar[1]))
            if l:s.out.append(l+':');s.loc='CCR'
            else:
                return None if nx not in s.nodes else s.aftercall(nx)
        elif op=='ret':
            if ar[0]:
                f,b=CCN[ar[0]];l=s.new();s.canon();s.e('b%s.s %s'%(INV[b][1:],l),'movea.w (%sp)+,%a0','jmp (%a6,%a0.w)');s.out.append(l+':')
            else:s.ret();return None
        else:raise Exception('op '+op)
        return s.fallto(a,nx)
    def aftercall(s,nx):
        return None
    def bcc(s,cc,t):
        f,b=CCN[cc]
        if f=='P':
            fo={x for x in 'CZS' if x in s.lo_};q='bne' if cc=='PE' else 'beq'
            if fo:
                s.tomem();l=s.new();s.e('tst.w '+s.dn('BC'),'j%s %s'%(INV[q],l),'move.w %s,%%ccr'%FS)
                assert s.mloc=='CCR';s.e('jbra '+t);s.out.append(l+':');s.canon()
            else:s.e('tst.w '+s.dn('BC'),'j%s %s'%(q,t));s.loc='CCR';s.xv=False
            return
        s.canon();s.e('j%s %s'%(b,t))
    def smcjump(s,a,i,ts):
        ar=i.args
        if ar[-1]=='jr':
            base=a+2;tb=s.new('J');N=max((t-base)&0xffff for t in ts)+1
            s.e('moveq #0,%d4','move.b %s,%%d4'%s.absn(a+1),'add.w %d4,%d4','move.w %s(%%pc,%%d4.w),%%d4'%tb,'jmp (%a6,%d4.w)')
            s.out.append(tb+':')
            dflt=s.trap(a,0xffff)
            for d in range(max(N,0x60)):
                t=base+d;s.out.append('\t.dc.w %s-ST'%(s.tgt(a,t) if t in ts and t in s.nodes else dflt))
            return
        ad=ar[2]
        if ad&1:s.e('move.b %s,%s'%(s.absn(ad),T1),'move.b %s,%s'%(s.absn(ad+1),T0),'move.w %s,%%d4'%T0)
        else:s.e('move.w %s,%%d4'%s.absn(ad),'rol.w #8,%d4')
        for t in sorted(ts,key=lambda t:-(s.T[t]['n'] if t in s.T else 0)):s.e('cmp.w #%d,%%d4'%(t if t<32768 else t-65536),'jbeq '+s.tgt(a,t))
        s.e('move.w %d4,TRAPINF+2','move.w #0x%04x,TRAPINF'%a,'jmp TRAP')
    # ---- data ops
    def ld8(s,d,o,fo):
        if d==o:return
        if d[0]=='r' and d[1] in 'BDH' and o[0]=='r' and o[1]==s.mate(d[1]) and False:pass
        p,ea=s.rd8(o)
        if d[0]=='r' and d[1][0] in 'XY' and o[0]=='r' and o[1][0] in 'XY':
            p=p+['move.b %s,%%d4'%ea];ea='%d4'
        # memory->memory ok on 68k
        s.emit(s.wr8(d,ea,p),(),fo)
    def ld16(s,a,d,o,fo,i):
        E=s.emit
        if d[0]=='r':
            r=d[1]
            if o[0]=='i16':
                smc=s.smcop(o[2],2);v=o[1]
                if r=='SP':
                    m=s.spmode_after(a,i);reg='%a4' if m==2 else '%sp'
                    if smc:E(['move.b %s,%s'%(s.absn(o[2]),BWL),'move.b %s,%s'%(s.absn(o[2]+1),BW),'movea.l %s,%s'%(BASE,reg)],(),fo)
                    else:E(['lea %s,%s'%(s.absn(v),reg)],(),fo)
                    return
                if r in('IX','IY'):
                    if smc:E(['move.b %s,%s'%(s.absn(o[2]),BWL),'move.b %s,%s'%(s.absn(o[2]+1),BW),'movea.l %s,%s'%(BASE,s.ixr(r))],(),fo)
                    else:E(['lea %s,%s'%(s.absn(v),s.ixr(r))],(),fo)
                    return
                D=s.dn(r);s.kill(r)
                if v in s.TOK:E(['move.w %s,%s'%(s.token(v),D)],(),fo);return
                if smc:E(s.rdw(o[2],D),(),fo)
                elif v==0:E(['clr.w '+D],(),fo)
                else:E(['move.w #%d,%s'%(v if v<32768 else v-65536,D)],(),fo)
            else:
                smc=s.smcop(o[2],2)
                if smc:   # address itself patched
                    E(s.rdw(o[2],'%d4','')+['move.w %%d4,%s'%BW,'movea.l %s,%%a0'%BASE],(),fo);s.cache.pop('%a0',None)
                    D=s.dn(r);s.kill(r);E(['move.b (%%a0),%s'%T1,'move.b 1(%%a0),%s'%T0,'move.w %s,%s'%(T0,D)],(),fo);return
                if r in('IX','IY'):E(['move.b %s,%s'%(s.absn(o[1]),BWL),'move.b %s,%s'%(s.absn(o[1]+1),BW),'movea.l %s,%s'%(BASE,s.ixr(r))],(),fo);return
                if r=='SP':E(['move.b %s,%s'%(s.absn(o[1]),BWL),'move.b %s,%s'%(s.absn(o[1]+1),BW),'movea.l %s,%%sp'%BASE],(),fo);return
                s.kill(r);E(s.rdw(o[1],s.dn(r)),(),fo)
        else:
            r=o[1];smc=s.smcop(d[2],2);v=d[1]
            if r=='SP':src='%sp'
            elif r in('IX','IY'):src=s.ixr(r)
            else:src=s.dn(r)
            if smc:
                E(s.rdw(d[2],'%d4')+['move.w %%d4,%s'%BW,'movea.l %s,%%a0'%BASE,'move.w %s,%s'%(src,T0),'move.b %s,(%%a0)'%T1,'move.b %s,1(%%a0)'%T0],(),fo);s.cache.pop('%a0',None);return
            if src[1]=='d' and not v&1 and all(q+str(s.k) not in s.lo_ for q in r):
                s.kill(r);E(['rol.w #8,%s'%src,'move.w %s,%s'%(src,s.absn(v))],(),fo);return
            if src[1]=='d':E(['move.b %s,%s'%(src,s.absn(v)),'move.w %s,%s'%(src,T0),'move.b %s,%s'%(T0,s.absn(v+1))],(),fo)
            else:E(['move.w %s,%s'%(src,T0),'move.b %s,%s'%(T1,s.absn(v)),'move.b %s,%s'%(T0,s.absn(v+1))],(),fo)
    def rdw(s,ad,D,_=None):
        if ad&1:return ['move.b %s,%s'%(s.absn(ad),T1),'move.b %s,%s'%(s.absn(ad+1),T0),'move.w %s,%s'%(T0,D)]
        return ['move.w %s,%s'%(s.absn(ad),D),'rol.w #8,%s'%D]
    def incdec(s,op,o,fd,fo):
        q='addq' if op=='inc8' else 'subq';E=s.emit
        if o[0]=='r':
            r=o[1]
            if r in 'BDH':
                d=s.dn(s.pairof(r));s.kill(s.pairof(r));l=['%s.w #256,%s'%('add' if op=='inc8' else 'sub',d)]
                if fd:
                    if 'P' in fd:s.warn.append('incdec hi P')
                    E(l+['move.w %s,%s'%(d,T0),'tst.b %s'%T0],fd,fo)
                else:E(l,(),fo)
                return
            if r in 'ACEL':
                if r!='A':s.kill(s.pairof(r))
                E(['%s.b #1,%s'%(q,s.lo(r))],fd,fo,('CCR',False));return
            x=s.ixr(r[0]);ea=BW if r[1]=='H' else BWL
            if fd:E(['move.w %s,%s'%(x,BW),'%s.b #1,%s'%(q,ea),'movea.l %s,%s'%(BASE,x)],fd,fo,('CCR',False));return
            E(['move.w %s,%s'%(x,BW),'%s.b #1,%s'%(q,ea),'movea.l %s,%s'%(BASE,x)],(),fo);return
        p,ea=s.rd8(o);E(p+['%s.b #1,%s'%(q,ea)],fd,fo,('CCR',False))
    def alu(s,op,o,fd,fo,cz):
        E=s.emit;isA=o==('r','A')
        if op=='adc' and cz==0:op='add'
        if op=='sbc' and cz==0:op='sub'
        if op in('and','xor','or') and 'P' in fd:s.warn.append('parity live %04x'%s.a)
        if op in('and','or') and isA:
            if fd and s.peep_tst():s.loc='CCR';s.xv=False;s.cz=0;return
            E(['tst.b %d0'],fd,fo) if fd else None;s.cz=0;return
        if op in('xor','sub') and isA:E(['moveq #0,%d0'],fd,fo);s.cz=0;return
        if op=='cp' and isA:E(['cmp.b %d0,%d0'],fd,fo);s.cz=0;return
        if op in('adc','sbc'):
            if isA and op=='sbc':
                s.needX();s.loc='CCR' if not(fo-fd) else s.loc
                if 'Z' in fd:E(['scs %d0','tst.b %d0'],(),()) ;s.warn.append('sbc a,a Z %04x'%s.a)
                E(['subx.b %d0,%d0'],fd,fo,('CCR',True));return
            s.needX();p,ea=s.rd8(o);pre=p+([] if ea.startswith('%d') else ['move.b %s,%%d4'%ea]);src=ea if ea.startswith('%d') else '%d4'
            if s.loc=='X' and (fo-fd):raise Exception('adc loc')
            s.loc='CCR'
            if 'Z' in fd:pre+=['move.w %%sr,%s'%T0,'or.w #4,%s'%T0,'move.w %s,%%ccr'%T0]
            E(pre+['%sx.b %s,%%d0'%('add' if op=='adc' else 'sub',src)],fd,fo,('CCR',True));return
        p,ea=s.rd8(o)
        if op=='cp':
            if not fd:return
            if ea=='#0':E(['tst.b %d0'],fd,fo);s.cz=0;return
            E(p+['cmp.b %s,%%d0'%ea],fd,fo,('CCR',False));return
        if op in('add','sub'):
            m=op
            if ea.startswith('#') and 1<=int(ea[1:])<=8:m+='q'
            if ea=='#0':
                E(['tst.b %d0'],fd,fo) if fd else None;s.cz=0;return
            E(p+['%s.b %s,%%d0'%(m,ea)],fd,fo,('CCR',True));return
        m={'and':'and','or':'or','xor':'eor'}[op]
        if op=='xor' and not ea.startswith(('#','%d')):p=p+['move.b %s,%%d4'%ea];ea='%d4'
        E(p+['%s.b %s,%%d0'%(m,ea)],fd,fo);s.cz=0
    def peep_tst(s):
        k=len(s.out)-1
        if s.a in s.leader or s.loc!='CCR':return False
        while k>=0 and s.out[k].endswith(':'):k-=1
        l=s.out[k].strip()
        ok=l.startswith(('move.b ','and.b ','or.b ','eor.b ','moveq ')) and l.endswith(',%d0')
        if ok:s.stat['tst removed']+=1
        return ok
    def rot(s,op,o,fd,fo):
        m={'rlc':'rol','rrc':'ror','rl':'roxl','rr':'roxr','sla':'lsl','sra':'asr','srl':'lsr'}[op];xa=op not in('rlc','rrc')
        if m[:3]=='rox':
            s.needX()
            if s.loc=='X' and fo-fd:raise Exception('rox')
            s.loc='CCR'
        if o[0]=='r' and o[1] in 'ACEL':
            if o[1]!='A':s.kill(s.pairof(o[1]))
            if op=='sla':
                s.emit(['add.b %s,%s'%(s.lo(o[1]),)*2 if 0 else 'add.b %s,%s'%(s.lo(o[1]),s.lo(o[1]))],fd,fo,('CCR',True));return
            s.emit(['%s.b #1,%s'%(m,s.lo(o[1]))],fd,fo,('CCR',xa));return
        p,ea=s.rd8(o);l=p+['move.b %s,%%d4'%ea,'%s.b #1,%%d4'%m]
        hi=o[0]=='r' and o[1] in 'BDH'
        if hi:
            d=s.dn(s.pairof(o[1]));s.kill(s.pairof(o[1]));wb=['move.b %%d4,%s'%T0,'move.w %s,%s'%(T0,d)]
        elif o[0]=='r':wb=['move.b %%d4,%s'%ea,'movea.l %s,%s'%(BASE,s.ixr(o[1][0]))]
        else:wb=['move.b %%d4,%s'%ea]
        if not fd:s.emit(l+wb,(),fo);return
        s.emit(l,fd,fo,('CCR',xa));s.emit(wb,(),fo)
    def push(s,a,r,fo):
        t=s.T.get(a);sd=t['sd'] if t else 1
        if r=='AF':
            assert sd==1
            if s.popaf:
                s.canon();s.e('move.w %%sr,%s'%T0,'move.b %d0,-(%sp)','move.b %s,1(%%sp)'%T1)
                if fo:s.e('move.w %s,%%ccr'%T0);s.xv=False
            else:s.emit(['move.b %d0,-(%sp)'],(),fo)
            return
        src=s.ixr(r) if r in('IX','IY') else s.dn(r)
        if sd==2:s.emit(['move.w %s,%s'%(src,T0),'move.b %s,-(%%a4)'%T0,'move.b %s,-(%%a4)'%T1],(),fo)
        else:s.emit(['move.w %s,-(%%sp)'%src],(),fo)
    def pop(s,a,r,fd,fo):
        t=s.T.get(a);sd=t['sd'] if t else 1
        if r=='AF':
            assert sd==1
            if fd:s.e('move.b 1(%%sp),%s'%T1,'move.b (%sp)+,%d0','move.w %s,%%ccr'%T0);s.loc='CCR';s.xv=False
            else:s.emit(['move.b (%sp)+,%d0'],(),fo)
            return
        if r in('IX','IY'):
            if sd==2:s.emit(['move.b (%%a4)+,%s'%BWL,'move.b (%%a4)+,%s'%BW,'movea.l %s,%s'%(BASE,s.ixr(r))],(),fo)
            else:s.emit(['move.w (%%sp)+,%s'%BW,'movea.l %s,%s'%(BASE,s.ixr(r))],(),fo)
            return
        d=s.dn(r);s.kill(r)
        if sd==2:s.emit(['move.b (%%a4)+,%s'%T1,'move.b (%%a4)+,%s'%T0,'move.w %s,%s'%(T0,d)],(),fo)
        else:s.emit(['move.w (%%sp)+,%s'%d],(),fo)
    def exaf(s,L):
        # physical: L = live after. A' live-after means old A needed
        F2=any(f+"'" in L for f in FL);F1=any(f in L for f in FL)
        s.canon()
        if F2:s.e('move.w %%sr,%s'%(T0 if F1 else ALTF))
        if "A'" in L and 'A' in L:s.e('move.b %s,%%d4'%ALTA,'move.b %%d0,%s'%ALTA,'move.b %d4,%d0')
        elif "A'" in L:s.e('move.b %%d0,%s'%ALTA)
        elif 'A' in L:s.e('move.b %s,%%d0'%ALTA)
        if F1:
            if F2:s.e('move.w %s,%%d4'%ALTF,'move.w %s,%s'%(T0,ALTF),'move.w %d4,%ccr')
            else:s.e('move.w %s,%%ccr'%ALTF)
        s.loc='CCR';s.xv=False;s.cz=None
    def spmode_after(s,a,i):
        n=(a+i.n)&0xffff
        if n in s.T and a in s.T:
            m=s.T[n]['sd']
            if m in(1,2):return m
        if i.op=='ldsp':return 2
        return 1
    # ---- fused idioms
    def seq(s,a,k,n):
        r=[];x=a
        for q in range(n):
            if x not in s.nodes or len(s.nodes[x])>1 or x in s.OV or (q and x in s.leader) or s.L[x]!=s.k:return r
            i=s.nodes[x][0];r.append(i);x=(x+i.n)&0xffff
            if q+1<n and k+q+1<len(s.order) and s.order[k+q+1]!=x:return r
        return r
    def fuse(s,a,k):
        q=s.seq(a,k,6);n=len(q)
        if n<2:return None
        R=lambda r:('r',r);op=lambda j:q[j].op
        def fin(m,lines,fd=(),after=('CCR',True)):
            last=q[m-1];s.lo_=s.LO[last.a];fo={f for f in FL if f in s.lo_};s.emit(lines,{f for f in fd if f in fo},fo,after);s.cz=None
            for x in q[1:m]:s.out.append(lab(x.a)+':')
            s.stat['fused']+=1
            return m,s.fallto(last.a,(last.a+last.n)&0xffff)
        def LO(m):return s.LO[q[m-1].a]
        d=lambda p:s.dn(p)
        simple=lambda o:o[0]=='i8' and not s.smcop(o[2],1)
        # daa pairs
        for m in range(1,2):
            if op(0)=='alu' and op(1)=='daa' and q[0].args[0] in('add','adc','sub'):
                p,ea=s.rd8(q[0].args[1])
                if ea=='#0':
                    x,y=s.new(),s.new()
                    s.canon();s.e('move.b %d0,%d4','and.b #15,%d4','cmp.b #10,%d4','bcs.s '+x,'addq.b #6,%d0');s.out.append(x+':');s.e('cmp.b #0xa0,%d0','bcs.s '+y,'add.b #0x60,%d0');s.out.append(y+':');s.loc='CCR';s.xv=False;s.cz=None
                    s.warn.append('add0/daa %04x C live=%s'%(a,'C' in LO(2)))
                    s.out.append(lab(q[1].a)+':');return 2,s.fallto(q[1].a,q[1].a+1)
                if q[0].args[0]=='adc':s.needX();s.loc='CCR';l=p+['move.b %s,%%d4'%ea]
                else:l=p+['move.b %s,%%d4'%ea,'move.w #0,%ccr']
                s.lo_=s.LO[q[1].a]-{'Z','S','P'};s.e(*l);s.e('%sbcd %%d4,%%d0'%('s' if q[0].args[0]=='sub' else 'a'));s.loc='CCR';s.xv=True;s.cz=None;s.out.append(lab(q[1].a)+':');return 2,s.fallto(q[1].a,q[1].a+1)
        # ld a,r ; add/sub n ; ld r,a [; jr nc,+1 ; inc/dec hi]
        if n>=3 and op(0)=='ld8' and q[0].args[0]==R('A') and op(1)=='alu' and q[1].args[0] in('add','sub') and op(2)=='ld8' and q[2].args[1]==R('A') and q[2].args[0]==q[0].args[1] and q[2].args[0][0]=='r':
            r=q[2].args[0][1];src=q[1].args[1]
            if r in('B','C','D','E','H','L') and 'A' not in LO(3) and not set('ZSP')&LO(3) and simple(src):
                P=s.pairof(r);v=src[1]
                if r in 'BDH':
                    s.kill(P);return fin(3,['%s.w #%d,%s'%(q[1].args[0],(v<<8) if v<128 else (v<<8)-65536,d(P))],('C',))
                if n>=5 and op(3)=='jp' and q[3].args[0]=='NC' and q[3].args[1]==q[4].a+1 and op(4)==('inc8' if q[1].args[0]=='add' else 'dec8') and q[4].args[0]==R(s.mate(r)):
                    pass
                s.kill(P);return fin(3,['%s.b #%d,%s'%(q[1].args[0],v if v<128 else v-256,d(P))],('C',))
        # ld hi,hi2 ; ld lo,lo2  -> word move
        if op(0)=='ld8' and op(1)=='ld8':
            (x0,y0),(x1,y1)=q[0].args,q[1].args
            if all(o[0]=='r' and o[1] in 'BCDEHL' for o in(x0,y0,x1,y1)) and s.pairof(x0[1])==s.pairof(x1[1]) and s.pairof(y0[1])==s.pairof(y1[1]) and x0!=x1 and y0!=y1 and s.pairof(x0[1])!=s.pairof(y0[1]) and (x0[1] in 'BDH')==(y0[1] in 'BDH'):
                s.kill(s.pairof(x0[1]));return fin(2,['move.w %s,%s'%(d(s.pairof(y0[1])),d(s.pairof(x0[1])))])
            # ld hi,n ; ld lo,n both immediate
            if x0[0]=='r' and x1[0]=='r' and x0[1] in 'BCDEHL' and x1[1] in 'BCDEHL' and s.pairof(x0[1])==s.pairof(x1[1]) and x0!=x1 and simple(y0) and simple(y1):
                h,l=(y0[1],y1[1]) if x0[1] in 'BDH' else (y1[1],y0[1]);P=s.pairof(x0[1]);s.kill(P);v=h<<8|l
                return fin(2,['move.w #%d,%s'%(v if v<32768 else v-65536,d(P))])
        # ld lo,(hl);inc hl;ld hi,(hl)
        if n>=3 and op(0)=='ld8' and op(1)=='inc16' and op(2)=='ld8' and q[0].args[1]==('m','HL')==q[2].args[1] and q[1].args[0]=='HL' and q[0].args[0][0]=='r'==q[2].args[0][0] and q[0].args[0][1] in 'CE' and q[2].args[0][1]==s.mate(q[0].args[0][1]):
            P=s.pairof(q[0].args[0][1]);p,ar=s.ptr('HL');s.kill('HL');s.kill(P);s.cache.pop(ar,None)
            return fin(3,p+['move.b (%s)+,%s'%(ar,T1),'move.b (%s),%s'%(ar,T0),'move.w %s,%s'%(T0,d(P)),'addq.w #1,%s'%d('HL')])
        # ld a,(hl);inc hl;ld h,(hl);ld l,a
        if n>=4 and op(0)=='ld8' and q[0].args==(R('A'),('m','HL')) and op(1)=='inc16' and q[1].args[0]=='HL' and op(2)=='ld8' and q[2].args==(R('H'),('m','HL')) and op(3)=='ld8' and q[3].args==(R('L'),R('A')):
            p,ar=s.ptr('HL');s.kill('HL');s.cache.pop(ar,None)
            return fin(4,p+['move.b (%s)+,%%d0'%ar,'move.b (%s),%s'%(ar,T0),'move.b %%d0,%s'%T1,'move.w %s,%s'%(T0,d('HL'))])
        # 16-bit shifts
        if op(0) in ROT and op(1) in ROT and q[0].args[0][0]=='r'==q[1].args[0][0]:
            r0,r1=q[0].args[0][1],q[1].args[0][1]
            if r0 in 'BCDEHL' and r1==s.mate(r0) and not set('ZSP')&LO(2):
                m=None
                if r0 in 'BDH' and op(1)=='rr':m={'srl':'lsr','sra':'asr','rr':'roxr'}.get(op(0))
                if r0 in 'CEL' and op(1)=='rl':m={'sla':'lsl','rl':'roxl'}.get(op(0))
                if m:
                    if m[:3]=='rox':s.needX();s.loc='CCR'
                    P=s.pairof(r0);s.kill(P);return fin(2,['%s.w #1,%s'%(m,d(P))],('C',))
        # runs of ldi
        if op(0)=='ldi' and op(1)=='ldi':
            m=2
            while m<n and op(m)=='ldi':m+=1
            if 'P' not in LO(m):
                p1,_=s.ptr('HL');p2,_=s.ptr('DE');s.cache={};l=p1+p2+['move.b (%a0)+,(%a1)+']*m+['addq.w #%d,%s'%(m,d('HL')),'addq.w #%d,%s'%(m,d('DE'))]
                last=q[m-1]
                if 'B'+str(s.k) in LO(m) or 'C'+str(s.k) in LO(m):l.append('subq.w #%d,%s'%(m,d('BC')));
                return fin(m,l)
        return None
