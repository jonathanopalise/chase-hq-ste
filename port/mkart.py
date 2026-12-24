#!/usr/bin/env python3
"""Turns art/sheet.png into STE sprites and a palette per stage: writes st/art.s and art/preview.png.
Colours 0-11 are chosen per stage; 12-15 belong to the road and are changed by Timer B."""
import bands
import sys,os
sys.path.insert(0,'art')
import numpy as np
from PIL import Image,ImageDraw
from items import *
import audit,mkcar
from car import WIDTH
LEV=(84,70,58,48,40,33,27,22,17,12)      # sizes, in the units of the game's own perspective table (74 = "nearest size")
SKY=(0,0,255)
FOEW=2.2                                # and the car to be chased
BACKW,BACKHUE=4500,2.2                              # how much a backdrop counts when the stage's colours are chosen
# colour 11 belongs to the damage meter, whose cells all change together: light, moderate, serious damage
METER=11;DAMAGE=((0,221,0),(255,136,0),(238,0,0))
rgb=np.array(Image.open('art/'+SHEET).convert('RGB')).astype(int);bg=rgb[-1,-1];op=(rgb!=bg).any(2)
def cut(b):x0,y0,x1,y1=b;return np.dstack([rgb[y0:y1,x0:x1],op[y0:y1,x0:x1]*255])
def trim(r):
    ys=np.nonzero(r[...,3].any(1))[0];xs=np.nonzero(r[...,3].any(0))[0];return r[ys[0]:ys[-1]+1,xs[0]:xs[-1]+1]
def tower():
    """two halves 4 pixels apart, with a yellow street lamp standing in front of the right one"""
    T=cut((662,20,914,536));r,g,b,a=[T[...,i] for i in range(4)]
    L=(a>0)&(r>b+40)&(g>b+20);L[:258]=False
    ys,xs=np.nonzero(L&(np.arange(T.shape[1])<190));L[ys.min():ys.max()+1,182:189]|=(a[ys.min():ys.max()+1,182:189]>0)     # the pole's highlights and shading
    for y in range(262,279):                                                                   # the lantern
        x=[i for i in range(224,T.shape[1]) if L[y,i] or tuple(T[y,i,:3])==(247,247,247)]
        if x:L[y,min(x):max(x)+1]=a[y,min(x):max(x)+1]>0
    lamp=T.copy();lamp[...,3]=np.where(L,255,0)
    t=T.copy()
    for y,x in zip(*np.nonzero(L)):
        if y<446:
            s=y
            while s>=258:s-=39
            t[y,x]=T[s,x]
        else:t[y,x]=T[y,x-9]
    t=np.hstack([t[:,:120],t[:,124:]]);return trim(t),trim(lamp)
_t=None;FM={}                              # FM: pictures of this stage's cars
def master(n):
    global _t
    if n in FM:return trim(FM[n])
    d=ITEMS[n]
    if 'special' in d:
        _t=_t or tower();return _t[d['special']=='lamp']
    return trim(cut(d['box']))
# ---- the cars you chase, and the traffic: the same cars in other paint
from foes import *
_f=None
def foe(c):
    """picture (with a 4th value: solid) and which pixels are paint"""
    global _f
    if _f is None:_f=np.array(Image.open('art/'+FOES).convert('RGB')).astype(int)
    d=CARS[c];x0,y0,x1,y1=d['box'];r=_f[y0:y1,x0:x1];o=(r!=_f[0,0]).any(2);b=np.zeros(o.shape,bool)
    for q in d['body']:b|=(r==q).all(2)
    for a0,b0,a1,b1 in d.get('keep',()):b[b0:b1,a0:a1]=False
    return np.dstack([r,o*255]),b
def repaint(c,ramp):
    """the paint's light and shade carried over to three other colours, dark to light"""
    r,b=foe(c);r=r.copy();l=lab(r[...,:3])[...,0];lo,hi=np.percentile(l[b],4),np.percentile(l[b],96);t=np.clip((l-lo)/(hi-lo),0,1)*2
    R=np.array(ramp,float);i=np.minimum(t.astype(int),1);f=(t-i)[...,None];v=R[i]*(1-f)+R[i+1]*f;r[b,:3]=np.round(v[b]).astype(int);return r
def paints(pal,use):
    """all sensible sets of three colours in a stage's palette, best first: (score, colours)"""
    L=lab(np.array(pal));r=[];ch=lambda v:np.hypot(v[1],v[2])
    for d in use:
        for m in use:
            for l in use:
                a,b,c=L[d],L[m],L[l]
                if not(b[0]-a[0]>.07 and c[0]-b[0]>.05 and .3<b[0]<.93):continue
                far=lambda p,q:abs((np.arctan2(p[2],p[1])-np.arctan2(q[2],q[1])+np.pi)%(2*np.pi)-np.pi)
                if ch(b)<.05:                             # grey: only with greys
                    if max(ch(a),ch(c))>.05:continue
                    bad=.25
                else:
                    if ch(a)<.05:                         # shadow: near-black, or a darker shade of the same paint
                        if a[0]>.42:continue
                        bad=.12
                    elif far(a,b)>.75:continue
                    else:bad=far(a,b)*.1
                    if ch(c)<.05:bad+=.08                 # highlight: white or cream, or a lighter shade
                    elif far(c,b)>.8:continue
                    else:bad+=far(c,b)*.1
                gap=abs((b[0]-a[0])-.2)+abs((c[0]-b[0])-.15);r.append((min(ch(b),.2)*2-bad-gap*.6,[pal[d],pal[m],pal[l]]))
    return sorted(r,key=lambda q:-q[0])
def scale(r,w,h):
    """area average, edges decided by coverage"""
    import cv2
    a=(r[...,3:4]>0).astype(np.float32);c=r[...,:3].astype(np.float32)*a
    A=cv2.resize(a,(w,h),interpolation=cv2.INTER_AREA).reshape(h,w,1);C=cv2.resize(c,(w,h),interpolation=cv2.INTER_AREA)
    return C/np.maximum(A,1e-3),A[...,0]>=0.42
def scale_thin(r,w,h,PA):
    """for poles and rails: every pixel takes the commonest palette colour under it, so the colour holds at every size"""
    import cv2
    a=r[...,3]>0;q=near(r[...,:3].astype(float),PA)
    B=[cv2.resize((a&(q==i)).astype(np.float32),(w,h),interpolation=cv2.INTER_AREA).reshape(h,w) for i in range(len(PA))]
    return np.argmax(B,0),sum(B)>=0.36
# ---- colour: distances in OKLab
def lab(c):
    c=np.asarray(c,float)/255;c=np.where(c<=.04045,c/12.92,((c+.055)/1.055)**2.4)
    l=np.cbrt(c@np.array([.4122214708,.5363325363,.0514459929]));m=np.cbrt(c@np.array([.2119034982,.6806995451,.1073969566]));s=np.cbrt(c@np.array([.0883024619,.2817188376,.6299787005]))
    return np.stack([.2104542553*l+.793617785*m-.0040720468*s,1.9779984951*l-2.428592205*m+.4505937099*s,.0259040371*l+.7827717662*m-.808675766*s],-1)*np.array([1,1.4,1.4])
ALL=np.array([(r*17,g*17,b*17) for r in range(16) for g in range(16) for b in range(16)]);ALAB=lab(ALL)
CPC=[(0,0,0),(0,0,0)]+[tuple(c) for c in audit.PAL[2:]]
near=lambda c,P:((lab(c)[...,None,:]-lab(P))**2).sum(-1).argmin(-1)
def choose(col,w,fixed,n):
    """weighted k-means over the STE's 4096 colours, some entries fixed"""
    X=lab(col);F=lab(fixed);C=list(F);w=np.asarray(w,float)
    while len(C)<n:                                      # start from whatever is worst served
        d=((X[:,None]-np.array(C))**2).sum(-1).min(1)*w;C.append(X[d.argmax()])
    C=np.array(C)
    for _ in range(60):
        k=((X[:,None]-C)**2).sum(-1).argmin(1)
        for j in range(len(F),n):
            s=w[k==j].sum()
            C[j]=np.average(X[k==j],axis=0,weights=w[k==j]) if s>0 else X[(((X[:,None]-C)**2).sum(-1).min(1)*w).argmax()]
    idx=[int(((ALAB-c)**2).sum(1).argmin()) for c in C[len(F):]]
    return [tuple(f) for f in fixed]+[tuple(int(v) for v in ALL[i]) for i in idx]
def choose2(col,w,cb,wb,fixed,n,m):
    """the same for a stage with a backdrop (cb, wb): n shared colours, plus m that only the backdrop may use. Hue counts for
    more in the backdrop, or its browns and greens would all end up grey. The best of many random starts"""
    H=np.array([1,BACKHUE,BACKHUE]);X=lab(col);w=np.asarray(w,float);wb=np.asarray(wb,float)
    u,k=np.unique(np.round(X*60).astype(int),axis=0,return_inverse=True);k=k.ravel();W=np.bincount(k,w);X=np.stack([np.bincount(k,w*X[:,i])/W for i in range(3)],1)
    Y=lab(cb);F=lab(fixed);f=len(F);rng=np.random.default_rng(1);best=None;al=np.vstack([X,Y]);pr=np.concatenate([W,wb]);pr=pr/pr.sum()
    for _ in range(60):
        A=np.vstack([F,al[rng.choice(len(al),n-f,replace=False,p=pr)],Y[rng.choice(len(Y),m,replace=False,p=wb/wb.sum())]])
        for _ in range(40):
            dx=((X[:,None]-A[:n])**2).sum(-1);k=dx.argmin(1);dy=(((Y[:,None]-A)*H)**2).sum(-1);r=dy.argmin(1)
            for j in range(f,n+m):
                a,b=k==j,r==j;t=W[a].sum()+wb[b].sum()
                if t>0:A[j]=((X[a]*W[a][:,None]).sum(0)+(Y[b]*wb[b][:,None]).sum(0))/t
        e=(dx.min(1)*W).sum()+(dy.min(1)*wb).sum()
        if best is None or e<best[0]:best=e,A
    g=[tuple(int(v) for v in ALL[int(((ALAB-c)**2).sum(1).argmin())]) for c in best[1][f:]]
    return [tuple(c) for c in fixed]+g[:n-f],g[n-f:]
def nearb(c,P):H=np.array([1,BACKHUE,BACKHUE]);return (((lab(c)[...,None,:]-lab(P))*H)**2).sum(-1).argmin(-1)
def backdrop(L):
    """picture as an array, and which pixels are not sky"""
    f='art/'+BACK.get(L,'')
    if L not in BACK or not os.path.exists(f):return None
    a=np.array(Image.open(f).convert('RGB')).astype(int);assert a.shape[1]==768 and a.shape[0]<=48,a.shape
    return a,(a!=SKYC).any(2)
def centre(L,ty,left):
    """middle and inner edge of the CPC's item, relative to the road edge position, by perspective size"""
    m=audit.ram(L-1);W=lambda a:m[a]|m[a+1]<<8;t=W(0x5bd4 if left else 0x5bce)+7*ty;D,H=W(t),W(t+2);o=[]
    for b in range(1,21):
        px,_=audit.obj(m,D,H,b)
        xs=[x for x,_ in px];o.append((m[0xfe00+b],xs and (min(xs)+max(xs)+1),2*min(xs),2*max(xs)+2))
    return D,H,o
def interp(o,T,i):
    p=sorted((q[0],q[i]) for q in o);return float(np.interp(T,[a for a,_ in p],[b for _,b in p]))
def stage(L):
    """list of (kind, address, handler, drawing, [per size: (w,h,dxright,dxleft)])"""
    r=[]
    for no,n in USE.items():
        M=master(n);H0,W0=M.shape[:2];h0=ITEMS[n]['h'];S=[]
        for T in LEV:
            h=max(3,round(h0*T/74));S.append((max(2,round(W0*h/H0)),h))
        for s,ty in WHERE.get(no,()):
            if s!=L:continue
            for left in(False,True):
                D,Hn,o=centre(L,ty,left);dx=[]
                for T,(w,h) in zip(LEV,S):
                    c=interp(o,T,1);k=min(T/74,1.1)
                    if left:
                        e=min(c+w/2,interp(o,T,3)+1)+8;x=e-w          # x+8 is where the CPC measures from on this side
                    else:x=max(c-w/2,interp(o,T,2)-1)
                    dx.append(round(x))
                r.append(('side',D,Hn,n,left,S,dx))
        for s,ad in ROAD.get(no,()):
            if s==L:
                m=audit.ram(L-1);wc=m[ad]*4;hc=m[ad+2]
                dx=[]
                for T,(w,h) in zip(LEV,S):
                    k=min(range(1,21),key=lambda b:abs(m[0xfe00+b]-T));cw=m[ad+5*(min(k-1,10)>>1)]*4;dx.append(round(cw/2-w/2))
                r.append(('road',ad,0,n,False,S,dx))
    if os.path.exists('art/'+FOES):
        m=audit.ram(L-1)
        for q,(c,ad) in enumerate(zip(STAGES[L],FOEAT[L])):
            n='foe%d%d'%(L,q);M=trim(foe(c)[0]);H0,W0=M.shape[:2];w0=CARS[c]['w']*WIDTH/50;FM.setdefault(n,M);ITEMS[n]=dict(h=w0*H0/W0,foe=c);S=[];dx=[]
            for T in LEV:
                w=max(4,round(w0*T/74));h=max(3,round(w*H0/W0));S.append((w,h));k=min(range(1,21),key=lambda b:abs(m[0xfe00+b]-T));dx.append(round(m[ad+5*(min(k-1,10)>>1)]*2-w/2))
            r.append(('road',ad,0,n,False,S,dx))
    return r
def hills(L):
    m=audit.ram(L-1);from collections import Counter
    c=Counter(p for a in range(0x59ab,0x59ab+24*22) for p in audit.P(m[a]));return c
def main():
    out=[];prev=[];cache={};total=0;SIL={};SID={}                # SIL: outlines and the first picture that has each
    CT,CP,CX=mkcar.build(choose,near)
    for L in range(1,6):
        E=stage(L);cols=[];w=[]
        names=sorted({e[3] for e in E})
        for n in names:                                   # the drawings, as they look scaled down
            if n[:3]=='foe' and n[-1]!='0':continue       # the traffic has to do with what is there
            M=master(n);S=[e[5] for e in E if e[3]==n][0];tot=0
            for (ww,hh),wt in((S[1],1.),(S[4],.5)):
                c,o=scale(M,ww,hh);p=c[o];wt*=FOEW if n[:3]=='foe' else 1;cols.append(p);w.append(np.full(len(p),wt*(3000/max(len(p),600))**.5*(1 if len(p)>400 else .6)))
        if CX:                                            # the player's car, on every stage
            for p,wt in zip(CX,(1.3,2.)):cols.append(p);w.append(np.full(len(p),wt))
        BD=backdrop(L);hc={} if BD else hills(L);s=sum(hc.values())
        for p,k in hc.items():cols.append(np.array([CPC[p]],float));w.append([2000*k/s])
        for p,k in ({14:.1,6:.15,7:.15} if FM else {1:1,2:.8,14:.35,15:.4,6:.1,7:.1}).items():cols.append(np.array([CPC[p]],float));w.append([1500*k])      # cars, for now
        FIX=[tuple(int(c,16)*17 for c in s) for s in mkcar.K.KEEP] if CX else []
        fx=[(0,0,0),SKY,(255,255,255)]+FIX;BX=[]
        if BD:
            from collections import Counter
            bc=Counter(map(tuple,BD[0][BD[1]]));t=sum(bc.values());cb=np.array(list(bc),float);wb=np.array([BACKW*v/t for v in bc.values()])
            P,BX=choose2(np.vstack(cols),np.concatenate(w),cb,wb,fx,11,BACKX)
        else:P=choose(np.vstack(cols),np.concatenate(w),fx,11)
        # colour 5 must be the sky and 2 is white for the text; the rest go anywhere
        rest=P[3:];pal=[P[0],None,P[2],None,None,P[1]]+[None]*5+[DAMAGE[0]];it=iter(sorted(rest,key=lambda c:lab(c)[0]))
        pal=[c if c else next(it) for c in pal]
        PA=np.array(pal);PA[METER]=(0,0,0);PS=PA.copy();PS[5]=(0,0,0)      # nothing else may use the meter's colour
        # drawings never use colour 5: above the horizon it is the changing sky
        pen=[0 if p<2 else int(near(np.array(CPC[p]),PA)) for p in range(16)]
        pen[2]=2
        if FM:                                            # paint the traffic: strong colours, unlike the chased car and each other
            use=[i for i in range(11) if i!=5];cand=paints(pal,use)
            r,b=foe(STAGES[L][0]);had=[lab(r[b][:,:3]).mean(0)];got=[]
            for q in(1,2):
                p=PAINT.get((L,q))
                if p:u=np.array([pal[i] for i in use]);p=[tuple(int(v) for v in u[int(near(np.array([int(h,16)*17 for h in c],float),u))]) for c in p]
                else:p=max(cand,key=lambda c:c[0]+2.5*min(.25,min(np.hypot(*(lab(np.array(c[1][1]))-h)[1:])+.25*abs((lab(np.array(c[1][1]))-h)[0]) for h in had)))[1]
                had.append(lab(np.array(p[1])));got.append(p);FM['foe%d%d'%(L,q)]=repaint(STAGES[L][q],p)
            print('  traffic paint',[(STAGES[L][q+1],' '.join('%x%x%x'%tuple(v//17 for v in c) for c in p)) for q,p in enumerate(got)])
        sprites={}
        for e in E:
            for mir in((False,True) if ITEMS[e[3]].get('mirror') else (False,)):
                key=(e[3],mir)
                if key in sprites:continue
                M=master(e[3]);M=M[:,::-1] if mir else M;z=[]
                for (ww,hh) in e[5]:
                    if ITEMS[e[3]].get('thin'):c,o=scale_thin(M,ww,hh,PS);z.append(np.where(o,c,-1));continue
                    c,o=scale(M,ww,hh);z.append(np.where(o,near(c,PS),-1))
                sprites[key]=z
        if BD:                                            # colour 5 = sky; its own colours are 12 and up
            idx=[0,1,2,3,4,6,7,8,9,10]+[12+i for i in range(len(BX))];q=np.array(idx)[nearb(BD[0].astype(float),np.array([pal[i] if i<12 else BX[i-12] for i in idx]))]
            q[~BD[1]]=5;bits=1<<np.arange(15,-1,-1);v=[]
            for row in q:
                for g in range(48):
                    for p in range(4):v.append(int(((row[g*16:g*16+16]>>p&1)*bits).sum()))
            enc=lambda c:((c[0]//17)>>1|(c[0]//17&1)<<3)<<8|((c[1]//17)>>1|(c[1]//17&1)<<3)<<4|((c[2]//17)>>1|(c[2]//17&1)<<3)
            xs=[enc(c) for c in BX]+[0xfff]*(4-len(BX));xs[0]|=0x8000
            out.append('	.balign 2\nABGP%d:	.dc.w %s	| lines, own colours\n'%(L,','.join('0x%x'%x for x in [len(q)]+xs)))
            out+=['	.dc.w '+','.join('0x%x'%x for x in v[i:i+24]) for i in range(0,len(v),24)]
            cm={5:SKYC,**{i:pal[i] for i in range(12) if i!=5},**{12+i:c for i,c in enumerate(BX)}};im=np.array([cm[i] for i in q.ravel()],np.uint8).reshape(q.shape+(3,))
            Image.fromarray(np.vstack([BD[0].astype(np.uint8),im])).save('art/backpreview%d.png'%L);print('  backdrop: own colours',' '.join('%x%x%x'%tuple(v//17 for v in c) for c in BX),'error %.1f'%(1e4*((lab(BD[0][BD[1]])-lab(im[BD[1]]))**2).sum(1).mean()))
        else:out.append('ABGP%d = 0'%L)
        # ---- output
        st=lambda v:((v//17)>>1)|((v//17)&1)<<3
        out.append('	.balign 2\nAPAL%d:	.dc.w '%L+','.join('0x%x'%(st(r)<<8|st(g)<<4|st(b)) for r,g,b in pal))
        out.append('APEN%d:	.byte '%L+','.join(map(str,pen)))
        out.append('ACAR%d:	.byte 255,'%L+(','.join(str(int(v)) for v in near(CP.astype(float),PS)) if CP is not None else ','.join(['0']*15)))
        out.append('ALST%d:'%L);ptr=[]
        for e in E:
            k,ad,hn,n,left,S,dx=e;mir=bool(ITEMS[n].get('mirror')) and not left       # drawn pointing right: left-hand side as it is
            lb='AT%d_%d'%(L,len(ptr));ptr.append((lb,(n,mir),dx));out.append('	.dc.w 0x%x\n	.dc.l %s'%(ad|(0x8000 if k=='side' and not left else 0),lb))
        out.append('	.dc.w 0')
        for lb,key,dx in ptr:
            out.append(lb+':');[out.append('	.dc.w %d\n	.dc.l AS%d_%s_%d'%(dx[i],L,key[0]+('m' if key[1] else ''),i)) for i in range(len(LEV))]
        for (n,mir),z in sprites.items():
            for i,q in enumerate(z):
                b=pack(q);nm=n+('m' if mir else '');h=b[1]
                if h in cache:out.append('AS%d_%s_%d = %s'%(L,nm,i,cache[h]));continue
                cache[h]='AS%d_%s_%d'%(L,nm,i);k=(q.shape[1],(q>=0).tobytes());SIL.setdefault(k,cache[h]);SID[k]=q.shape;assert q.shape[1]<=96;out.append('AS%d_%s_%d:	.dc.w %d,%d,0x%x+16*ACS_%s,%s'%(L,nm,i,b[0][0],b[0][1],b[0][2],SIL[k],','.join('0x%x'%v for v in b[0][3:])));total+=2*len(b[0])
        prev.append((L,pal,sprites,pen));print('stage',L,'colours',' '.join('%x%x%x'%tuple(v//17 for v in c) for c in pal),'pens',pen)
    st=lambda v:((v//17)>>1)|((v//17)&1)<<3
    out.append('ADMG:	.dc.w '+','.join('0x%x'%(st(r)<<8|st(g)<<4|st(b)) for r,g,b in DAMAGE))
    out.append('ALEV:	.byte '+','.join(str((LEV[i]+LEV[i+1]+1)//2) for i in range(len(LEV)-1))+',0\n	.balign 2')
    for t in('APAL','APEN','ABGP','ALST','ACAR'):out.append(t+':	.dc.l '+','.join(t+str(i) for i in range(1,6)))
    o=sorted(SIL,key=lambda k:SID[k][0]*((SID[k][1]+15)//16+1))       # for cspr.s: small ones first
    out+=['ACS_%s = %d'%(SIL[k],i+1) for i,k in enumerate(o)]+['ACSN = %d'%len(o),'	.balign 2','ACSL:']+['	.dc.l '+SIL[k] for k in o]+['	.dc.l 0'];print('outlines',len(o))
    open('st/art.s','w').write('| generated by mkart.py from art/%s\n'%SHEET+'\n'.join(out)+'\n'+CT);print('sprite data',total)
    # ---- preview
    im=Image.new('RGB',(1500,5*250),(60,90,60));d=ImageDraw.Draw(im);y=4
    for L,pal,sp,pen in prev:
        for i,c in enumerate(pal):d.rectangle((4+i*22,y,24+i*22,y+18),fill=tuple(c))
        x=4
        for k,z in sp.items():
            for i in(0,2,5):
                q=z[i];v=np.zeros(q.shape+(4,),np.uint8);v[q>=0,:3]=np.array(pal)[q[q>=0]];v[q>=0,3]=255;t=Image.fromarray(v)
                if x+t.width<1496:im.paste(t,(x,y+215-t.height),t)
                x+=t.width+3
        y+=248
    im.save('art/preview.png')
def pack(q):
    h,w=q.shape;W=(w+15)//16;v=[w,h,0];pl=0
    pad=np.full((h,W*16),-1);pad[:,:w]=q
    bit=1<<np.arange(15,-1,-1)
    for y in range(h):
        for g in range(W):
            r=pad[y,g*16:g*16+16];v.append(int(bit[r<0].sum()))
            for p in range(4):
                b=int(bit[(r>=0)&((r>>p&1)>0)].sum());v.append(b);pl|=(b>0)<<(3-p)
    v[2]=pl;v+=bands.table(bands.bands(q)[0]);return v,hash(tuple(v))
if __name__=='__main__':main()
