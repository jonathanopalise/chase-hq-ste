import sys
from PIL import Image,ImageDraw,ImageFont
snap=bytearray(open('snap.bin','rb').read()[:65536]);lev=open('levels.bin','rb').read()
P=lambda v:((v>>7&1)|(v>>3&1)<<1|(v>>5&1)<<2|(v>>1&1)<<3,(v>>6&1)|(v>>2&1)<<1|(v>>4&1)<<2|(v&1)<<3)
PAL=[None,(0,0,0),(255,255,255),(136,255,136),(0,0,136),(0,0,255),(255,136,0),(255,255,0),(0,136,0),(136,255,0),(136,0,255),(255,136,136),(0,255,255),(136,136,0),(136,0,0),(136,136,136)]
def ram(L):
    m=bytearray(snap);m[0x59ab:0x79ab]=lev[L*8192:L*8192+8192];return m
def desc(m,d):return m[d],m[d+1]&1,m[d+2],m[d+3]|m[d+4]<<8
def put(px,m,d,x0,y0,right,H=None,skip=False):
    w,f,h,a=desc(m,d)
    if right is not None:x0=right-2*w
    for y in range(H or h):
        for i in range(w):
            for q,p in enumerate(P(m[(a+(y%h)*w+i)&65535])):
                x=x0+(2*i+q if not f else 2*w-1-(2*i+q))
                if p:px[(x,y0+y)]=p
    return H or h
TF={3:lambda t:t+t//2,4:lambda t:t//2,5:lambda t:t+t//8,6:lambda t:t//2-t//8,7:lambda t:t//2+t//4,8:lambda t:t//4,9:lambda t:t,10:lambda t:2*t}
def obj(m,data,hnd,b,junk={}):
    """pixels {(x,y):pen} in CPC pixels, y up from the ground"""
    W=lambda a:m[a]|m[a+1]<<8;px={};k=min(b,10);ds=[];T=m[0xfe00+b]
    def one(ptr,y,H=None):
        xo=m[ptr+2*k];xo-=256*(xo>127);d=W(ptr)+m[ptr+2*k+1]-(2 if hnd in(0x25d9,0x25d4) else 0);ds.append(d);return put(px,m,d,xo//2 if hnd in(0x25d9,0x2723,0x26ba) else 0,y,None if hnd in(0x25d9,0x2723,0x26ba) else -(xo//2),H)
    if hnd in(0x2723,0x26e0):one(data,0)
    elif hnd in(0x26ba,0x26b5):
        if b<16:one(data,T-T//4)
    else:
        hl=data;c=0
        while m[hl]!=1:
            n=m[hl];ptr=W(hl+1);hl+=3
            c+=one(ptr,c,None if n==2 else max(1,TF[n](T)-c))
    return px,tuple(ds)
def img(px,z):
    if not px:return None
    xs=[x for x,_ in px];ys=[y for _,y in px];x0,x1,y0,y1=min(xs),max(xs),min(ys),max(ys)
    im=Image.new('RGBA',((x1-x0+1)*2*z,(y1-y0+1)*z),(0,0,0,0));d=ImageDraw.Draw(im)
    for (x,y),p in px.items():X=(x-x0)*2*z;Y=(y1-y)*z;d.rectangle((X,Y,X+2*z-1,Y+z-1),fill=PAL[p]+(255,))
    return im,(x1-x0+1)*2,y1-y0+1
if __name__=='__main__':
    key={}
    for L in range(5):
        m=ram(L);W=lambda a:m[a]|m[a+1]<<8
        a,e=W(0x5bce),W(0x5bd4)
        for ty in range(1,(e-a)//7+1):
            D,H=W(a+7*ty),W(a+7*ty+2)
            if not H:continue
            px,ds=obj(m,D,H,2);sig=tuple(sorted(px.items()))
            s=[]
            for b in range(1,21):
                r=img(obj(m,D,H,b)[0],1);s.append('%dx%d'%r[1:] if r else '-')
            key.setdefault(hash(sig),[]).append((L+1,ty));print(L+1,ty,hex(D),hex(H),len({obj(m,D,H,b)[1] for b in range(1,11)}),' '.join(s))
    print(key.values())
