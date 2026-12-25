import sys,time,pickle
from gen import *
import ovr,hot,os
for x in os.environ.get('HOTOFF','').split():
    if not(x=='9a3'):ovr.OV.pop(int(x,16))
def make(ovs=ovr.OV,quiet=False):
    m=bytearray(ovr.snap);lev=ovr.lev;m2=bytearray(m);m2[0x59ab:0x79ab]=lev[5*8192:6*8192]
    global LASTG
    g=G(ovr.T,m2,dict(entry=0x300,smct={a:list(range(0x4d93,0x4dc0,2)) for a in(0x4d1d,0x4d2c,0x4d30)},ov=ovs,tok=ovr.TOK,nostat=lambda a:not(0x300<=a<0x52f3 or 0x59ab<=a<0x5a04 or 0x5b85<=a<0x5c59 or 0x5cfb<=a<0x5d20)))
    out=g.generate()
    # insert state block in the middle at a safe place
    out=hot.road_writes(out)
    half=len(out)//2
    for k in range(half,len(out)):
        l=out[k-1].strip()
        if l.startswith(('jbra','jmp (%a6')) and out[k].endswith(':') and out[k][0] in 'LE':break
    for a in hot.BANK0:assert g.L[a]==0,hex(a)
    gl=['GL_%04x = %d'%(a,g.L[a]) for a in(0x25d9,0x25d4,0x26ba,0x26b5,0x2723,0x26e0,0x2474,0x363a,0x31ac)]
    out[k:k]=['\t.balign 4','\t.long 0','ST:\t.space 80']+hot.ROADV+gl+['\t.include "wide.s"','\t.balign 2']
    if not quiet:
        print(g.log,'stat',dict(g.stat),'nodes',len(g.nodes));print('WARN',len(g.warn));[print('  ',w) for w in g.warn[:60]]
    return g,out
if __name__=='__main__':
    t=time.time();g,out=make();open('st/z80.s','w').write('\n'.join(out)+'\n');print(len(out),'lines',time.time()-t)
