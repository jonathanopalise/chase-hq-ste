# tunes for the sound chip, from .ym files (YM6, not packed, 50 Hz, 2 MHz). The engine has channel C to itself, so three voices have to fit
# on two: A (bass, kick) and B (melody) stay as they are. Of C the quiet chords go; snares and toms take the place of A for a moment, as
# the kick does in the tune itself, or of B where that only holds a fading note. Where
# the melody rests, C is heard on B. -> st/music.s: per frame three bytes: number in the table
# of voice A, number in that of voice B's pitch, volume of B * 16 + number of the noise pitch
import os,sys
from collections import OrderedDict
from ymread import ym
TUNES=(('MUS1','music/stage1.ym'),('MUS2','music/pursuit.ym'))      # until the target is sighted; from then on
def fit(y):
    R=y['R'];n=y['n'];V=[]
    for f in range(n):
        m=R[7][f];V.append([(R[2*v][f]+256*(R[2*v+1][f]&15),R[8+v][f]&15,not m>>v&1,not m>>(3+v)&1) for v in range(3)])
    A=[v[0] for v in V];B=[v[1] for v in V];st=dict(snare=0,tom=0,accent=0,rest=0)
    for f in range(n):                               # the melody rests: room for the third voice
        if not B[f][1] and V[f][2][1]:B[f]=V[f][2];st['rest']+=1
    f=0
    while f<n:
        p,vol,t,z=V[f][2]
        if t and z and vol==15:                      # a hit: how long is it to be heard?
            g=f+1
            while g<n and g<f+7 and not(V[g][2][1]==15 and V[g][2][3]) and V[g][2][1]<=V[g-1][2][1] and V[g][2][1]>=10:g+=1
            snare=any(V[k][2][3] for k in range(f+1,g))
            if snare:g=min(g,f+4)
            held=all(V[k][1][1]<=11 for k in range(f,g))
            for k in range(f,g):
                if held:B[k]=V[k][2]
                elif not(V[k][0][3] and V[k][0][1]==15):A[k]=V[k][2]   # (never over a kick)
            st['snare' if snare else 'tom']+=1;f=g;continue
        if t and z and vol>=13 and not A[f][3]:       # cymbal on a chord: its noise goes with the bass
            A[f]=A[f][:3]+(True,);st['accent']+=1
        f+=1
    return A,B,[R[6][f]&31 for f in range(n)],st
def enc(L):
    d=OrderedDict();o=[d.setdefault(x,len(d)) for x in L];assert len(d)<=256,len(d);return list(d),o
def main():
    o=['| made by mkmus.py from the .ym files (not in the repository). N.. = 0: not there']
    T=[t for t in TUNES if os.path.exists(t[1])]
    o+=['N%s = %d'%(t[0],t in T) for t in TUNES]
    for name,file in T:
        y=ym(file);assert y['hz']==50 and y['clock']==2000000,(y['hz'],y['clock']);A,B,N,st=fit(y)
        # voice: period high, low, volume, mixer bits (0 = on) at their place for A or B
        a=[(p>>8,p&255,v,(0 if t else 1)|(0 if z else 8)) for p,v,t,z in A];b=[(p>>8,p&255,(0 if t else 2)|(0 if z else 16),0) for p,v,t,z in B]
        ta,ia=enc(a);tb,ib=enc(b);tn,iN=enc(N);assert len(tn)<=16
        o+=['	.balign 2','%s:	.dc.w %d,%d'%(name,y['n'],y['loop']),'	.dc.l %sA,%sB,%sN,%sF'%((name,)*4)]
        for l,t in(('A',ta),('B',tb)):o+=['	.balign 2',name+l+':']+['	.byte %d,%d,%d,%d'%x for x in t]
        o.append(name+'N:	.byte '+','.join(map(str,tn)));o.append(name+'F:')
        for f in range(y['n']):o.append('	.byte %d,%d,%d'%(ia[f],ib[f],B[f][1]<<4|iN[f]))
        print(name,y['text'][0],'| %d frames, %d + %d bytes, kept of the third voice: %s'%(y['n'],3*y['n'],4*(len(ta)+len(tb)),st))
    o+=['	.balign 2']
    open('st/music.s','w').write('\n'.join(o)+'\n')
if __name__=='__main__':main()
