# psgcheck.py new old: what was written to the chip, against the tune file (through mkmus.fit) and the old build's engine
import sys,re
sys.path.insert(0,'.')
from mkmus import fit;from ymread import ym
def ev(d):
    o=[];
    for l in open(d+'/h.log',errors='replace'):
        m=re.search(r'data reg=0x(\w+) val=0x(\w+)',l)
        if m:o.append((int(m[1],16),int(m[2],16)));continue
        m=re.search(r"commands from 'm_(\w+)\.ini",l)
        if m:o.append((m[1],0))
    return o
n=ev(sys.argv[1]);TU={k:(ym(f),)+fit(ym(f))[:3] for k,f in(('MUSST','music/stage1.ym'),('SPSEE','music/pursuit.ym'))};y,A,B,N=TU['MUSST'];R=[0]*16;fr=-1;on=False;bad=0;ticks=0;seen=None;after=0;log=[];q=[];gap=0
for i,(r,v) in enumerate(n):
    if isinstance(r,str):
        if r in TU:log.append((r,'at',ticks));y,A,B,N=TU[r];fr=0;on=True
        if r=='L10f8':log.append(('cars stopped at',ticks));on=False
        if r=='L1166':log.append(('last hit at',ticks))
        if r=='L031e':log.append(('next stage at',ticks));on=False
        continue
    R[r]=v
    if r==7 and i and n[i-1][0]==6:
        # one VBL's writes done. was it a tune frame? (register 9 just before)
        if on and n[i-2][0]==9 and R[8]|R[9]:
            a,b=A[fr],B[fr];m=v
            ok=(R[0]+256*R[1],R[8],not m&1,not m&8)==a and (R[2]+256*R[3],R[9],not m&2,not m&16)==b and (R[6]==N[fr] or not m&32)
            bad+=not ok;ticks+=1;fr=fr+1 if fr+1<y['n'] else y['loop']
        elif not on and (R[8] or R[9] or m_&0x1b!=0x1b if (m_:=v) is not None else 0):after+=1
print('tune frames played',ticks,'wrong',bad,'| sound on A or B while no tune is due',after,log)
def eng(e):
    o=[];R=[0]*16
    for r,v in e:
        if isinstance(r,str):continue
        R[r]=v
        if r==7 or r==10:
            s=(R[4],R[5],R[10],R[7]&0x24,R[6] if not R[7]&32 else None)
            if not o or o[-1]!=s:o.append(s)
    return o
def pitch(e):
    o=[];R=[0]*16
    for r,v in e:
        if isinstance(r,str):continue
        R[r]=v
        if r==5:
            s=R[4]+256*R[5]
            if not o or o[-1]!=s:o.append(s)
    return o
a,b=pitch(n),pitch(ev(sys.argv[2]));k=min(len(a),len(b))
import difflib
print('engine pitches in a row: new',len(a),'old',len(b),'the same',round(difflib.SequenceMatcher(None,a[:3000],b[:3000],False).ratio()*100,1),'%')
