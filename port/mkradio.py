# mkradio.py: art/radio.png (320 x up to 240, 16 colours) -> dist/RADIO.DAT, loaded at the start of a stage (st/radio.s)
# 'RAD1', bytes packed.l, lines.w, 0.w, 16 STE colours, the picture packed as an LZ4 block
import sys,os,struct
import numpy as np
from PIL import Image
def lz4(d):
    """best parse (by bits written), 64K window"""
    n=len(d);H={};prev=[-1]*n
    for i in range(n-3):
        k=d[i:i+4];prev[i]=H.get(k,-1);H[k]=i
    ml=[0]*n;mo=[0]*n
    for i in range(n-12):
        j=prev[i];t=0;best=0
        while j>=0 and i-j<65536 and t<64:
            if d[j+best:j+best+1]==d[i+best:i+best+1]:
                l=4
                while i+l<n-5 and d[j+l]==d[i+l]:l+=1
                if l>best:best=l;mo[i]=i-j
                if l>1000:break
            j=prev[j];t+=1
        ml[i]=best if best>=4 and i+best<=n-5 else 0
    ext=lambda l:0 if l<15 else 1+(l-15)//255
    INF=1<<60;cost=[INF]*(n+1);ch=[None]*(n+1)
    # state: a sequence = literals then a match; cost from the end
    cost[n]=0
    lit=[0]*(n+1)
    # cost[i] = bytes for i.. when a sequence starts here; literals up to 400 tried
    for i in range(n-1,-1,-1):
        b=INF;c=None
        for L in range(0,min(400,n-i)+1):
            j=i+L
            if j==n:v=1+ext(L)+L;m=0
            elif ml[j]:
                v=INF;m=0
                for q in {ml[j],max(4,ml[j]-1),max(4,ml[j]-2),4}:
                    w=1+ext(L)+L+2+ext(q-4)+cost[j+q]
                    if w<v:v=w;m=q
            else:continue
            if v<b:b=v;c=(L,m)
            if L>40 and v>b+8:break
        cost[i]=b;ch[i]=c
    o=bytearray();i=0
    def x(l):
        l-=15
        while l>=255:o.append(255);l-=255
        o.append(l)
    while i<n:
        L,m=ch[i];o.append(min(L,15)<<4|(min(m-4,15) if m else 0))
        if L>=15:x(L)
        o+=d[i:i+L];i+=L
        if m:
            o+=struct.pack('<H',mo[i])
            if m-4>=15:x(m-4)
            i+=m
    return bytes(o)
def unlz4(s,n):
    o=bytearray();p=0
    while 1:
        t=s[p];p+=1;L=t>>4
        if L==15:
            while 1:
                b=s[p];p+=1;L+=b
                if b<255:break
        o+=s[p:p+L];p+=L
        if p>=len(s):return bytes(o)
        f=s[p]|s[p+1]<<8;p+=2;m=t&15
        if m==15:
            while 1:
                b=s[p];p+=1;m+=b
                if b<255:break
        for _ in range(m+4):o.append(o[-f])
def main(out):
    f='art/radio.png'
    if not os.path.exists(f):print('radio: no picture, the game keeps its own briefing');return
    a=np.array(Image.open(f).convert('RGB'));h,w,_=a.shape;assert w==320 and h<=240,(w,h)
    q=np.minimum(15,(a.astype(int)*15+127)//255);k=q[...,0]*256+q[...,1]*16+q[...,2];c=sorted(set(k.flat));assert len(c)<=16,len(c)
    c=[0]+[x for x in c if x];assert len(c)<=16;ix=np.zeros(4096,int);ix[c]=range(len(c));p=ix[k]
    b=np.zeros((h,20,4),np.uint16)
    for pl in range(4):b[:,:,pl]=((p>>pl&1).reshape(h,20,16)<<np.arange(15,-1,-1)).sum(2)
    raw=b.astype('>u2').tobytes();z=lz4(raw);assert unlz4(z,len(raw))==raw;z+=b'\0'*(len(z)&1)
    s=lambda n:(n&1)<<3|n>>1
    pal=[s(x>>8)<<8|s(x>>4&15)<<4|s(x&15) for x in c]+[0]*(16-len(c))
    d=b'RAD1'+struct.pack('>IHH',len(z),h,0)+struct.pack('>16H',*pal)+z
    open(out,'wb').write(d);print('radio: %d lines, %d colours, %d -> %d bytes'%(h,len(c),len(raw),len(d)))
if __name__=='__main__':main((sys.argv+['dist/RADIO.DAT'])[1])
