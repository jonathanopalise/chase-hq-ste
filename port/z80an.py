import re,glob,sys
R8=['B','C','D','E','H','L','M','A']; RP=['BC','DE','HL','SP']; CC=['NZ','Z','NC','C','PO','PE','P','M']
ALU=['add','adc','sub','sbc','and','xor','or','cp']; ROT=['rlc','rrc','rl','rr','sla','sra','sll','srl']
def s8(x):return x-256 if x>127 else x
class Ins:
    __slots__=('a','n','op','args','b')
    def __init__(s,a,n,op,*args):s.a=a;s.n=n;s.op=op;s.args=args
    def __repr__(s):return '%04x %s %s'%(s.a,s.op,s.args)
def decode(m,a):
    """m: callable addr->byte. operands: ('r',R) ('i8',val,addr) ('i16',val,addr) ('m',RR) ('x',IX,d,addr) ('a',val,addr)"""
    g=lambda k:m((a+k)&0xffff)
    def r(i):return ('m','HL') if i==6 else ('r',R8[i])
    b=g(0);x=b>>6;y=b>>3&7;z=b&7;I=lambda n,op,*ar:Ins(a,n,op,*ar)
    w=lambda k:g(k)|g(k+1)<<8
    if b in(0xdd,0xfd):
        ix='IX' if b==0xdd else 'IY';b1=g(1)
        if b1==0xcb:
            d=('x',ix,s8(g(2)),a+2);b3=g(3);x,y,z=b3>>6,b3>>3&7,b3&7
            assert z==6 or x==1
            return I(4,ROT[y],d) if x==0 else I(4,('','bit','res','set')[x],y,d)
        x=b1>>6;y=b1>>3&7;z=b1&7
        H=lambda i:('r',ix[1]+('H' if i==4 else 'L')) if i in(4,5) else r(i)
        d=('x',ix,s8(g(2)),a+2)
        if b1==0x21:return I(4,'ld16',('r',ix),('i16',w(2),a+2))
        if b1==0x22:return I(4,'ld16',('a',w(2),a+2),('r',ix))
        if b1==0x2a:return I(4,'ld16',('r',ix),('a',w(2),a+2))
        if b1 in(0x23,0x2b):return I(2,'inc16' if b1==0x23 else 'dec16',ix)
        if b1&0xcf==9:return I(2,'add16',ix,(['BC','DE',ix,'SP'])[b1>>4&3])
        if b1==0xe5:return I(2,'push',ix)
        if b1==0xe1:return I(2,'pop',ix)
        if b1==0xe9:return I(2,'jpr',ix)
        if b1==0xf9:return I(2,'ldsp',ix)
        if b1==0xe3:return I(2,'exsp',ix)
        if x==0 and z in(4,5):return I(3,'inc8' if z==4 else 'dec8',d) if y==6 else I(2,'inc8' if z==4 else 'dec8',H(y))
        if x==0 and z==6:return I(4,'ld8',d,('i8',g(3),a+3)) if y==6 else I(3,'ld8',H(y),('i8',g(2),a+2))
        if x==1:
            if y==6:return I(3,'ld8',d,r(z))
            if z==6:return I(3,'ld8',r(y),d)
            return I(2,'ld8',H(y),H(z))
        if x==2:return I(3,'alu',ALU[y],d) if z==6 else I(2,'alu',ALU[y],H(z))
        return I(1,'bad',b1)
    if b==0xcb:
        b1=g(1);x,y,z=b1>>6,b1>>3&7,b1&7
        return I(2,ROT[y],r(z)) if x==0 else I(2,('','bit','res','set')[x],y,r(z))
    if b==0xed:
        b1=g(1);x,y,z=b1>>6,b1>>3&7,b1&7
        if x==1:
            if z==0:return I(2,'in',r(y))
            if z==1:return I(2,'out',r(y))
            if z==2:return I(2,'adc16' if y&1 else 'sbc16','HL',RP[y>>1])
            if z==3:
                if y&1:
                    return I(4,'ld16',('r',RP[y>>1]),('a',w(2),a+2))
                return I(4,'ld16',('a',w(2),a+2),('r',RP[y>>1]))
            if b1==0x44:return I(2,'neg')
        q={0xa0:'ldi',0xb0:'ldir',0xa8:'ldd',0xb8:'lddr',0xb1:'cpir',0xa1:'cpi'}
        if b1 in q:return I(2,q[b1])
        return I(2,'bad',b,b1)
    if x==0:
        if z==0:
            if y==0:return I(1,'nop')
            if y==1:return I(1,'exaf')
            t=(a+2+s8(g(1)))&0xffff
            if y==2:return I(2,'djnz',t,a+1)
            if y==3:return I(2,'jp',None,t,a+1,'jr')
            return I(2,'jp',CC[y-4],t,a+1,'jr')
        if z==1:return I(1,'add16','HL',RP[y>>1]) if y&1 else I(3,'ld16',('r',RP[y>>1]),('i16',w(1),a+1))
        if z==2:
            if y<4:
                p=('m',['BC','DE'][y>>1]);return I(1,'ld8',('r','A'),p) if y&1 else I(1,'ld8',p,('r','A'))
            p=('a',w(1),a+1)
            return [I(3,'ld16',p,('r','HL')),I(3,'ld16',('r','HL'),p),I(3,'ld8',p,('r','A')),I(3,'ld8',('r','A'),p)][y-4]
        if z==3:return I(1,'dec16' if y&1 else 'inc16',RP[y>>1])
        if z==4:return I(1,'inc8',r(y))
        if z==5:return I(1,'dec8',r(y))
        if z==6:return I(2,'ld8',r(y),('i8',g(1),a+1))
        return I(1,['rlca','rrca','rla','rra','daa','cpl','scf','ccf'][y])
    if x==1:
        if b==0x76:return I(1,'halt')
        return I(1,'ld8',r(y),r(z))
    if x==2:return I(1,'alu',ALU[y],r(z))
    if z==0:return I(1,'ret',CC[y])
    if z==1:
        if not y&1:return I(1,'pop',['BC','DE','HL','AF'][y>>1])
        return [I(1,'ret',None),I(1,'exx'),I(1,'jpr','HL'),I(1,'ldsp','HL')][y>>1]
    if z==2:return I(3,'jp',CC[y],w(1),a+1,'jp')
    if z==3:
        if y==0:return I(3,'jp',None,w(1),a+1,'jp')
        if y==2:return I(2,'outn',g(1))
        if y==3:return I(2,'inn',g(1))
        return [None,None,None,None,I(1,'exsp','HL'),I(1,'exde'),I(1,'di'),I(1,'ei')][y]
    if z==4:return I(3,'call',CC[y],w(1),a+1)
    if z==5:
        if not y&1:return I(1,'push',['BC','DE','HL','AF'][y>>1])
        return I(3,'call',None,w(1),a+1) if y==1 else I(1,'bad',b)
    if z==6:return I(2,'alu',ALU[y],('i8',g(1),a+1))
    return I(1,'call',None,y*8,None)
def load_traces(pat='t/*.tr'):
    T={}
    for f in sorted(glob.glob(pat)):
        for l in open(f):
            m=re.match(r'(\w+) n(\d+) c(\d+) par(\d) af(\d) sd(\d) odd(\d) pr(\d) or(\d) le(\d) op(.*?) tg(.*)$',l)
            if not m:continue
            a=int(m[1],16);t=T.setdefault(a,dict(n=0,c=0,sd=0,odd=0,pr=0,orr=0,le=0,op=[],tg=set()))
            t['n']+=int(m[2]);t['c']+=int(m[3])
            for k,i in(('sd',6),('odd',7),('pr',8),('orr',9),('le',10)):t[k]|=int(m[i])
            for o in m[11][1:].split(','):
                o=bytes.fromhex(o)
                if o not in t['op']:t['op'].append(o)
            t['tg']|=set(int(x,16) for x in m[12].lstrip(':').split(',') if x)
    return T
