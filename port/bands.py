# bands.py: cuts a sprite into rectangles that are cheap for the blitter: solid ones are copied, the others cut out and laid over
import numpy as np
RECT,PASS=520,150                      # processor cycles per rectangle, per pass
def words(a,b):return (b-a+15)/16+.44  # destination words for pixels a..b-1, average over 16 positions (about)
def bands(q):
    """q: h x w colours, -1 transparent -> list of (solid,y0,y1,x0,x1,kinds); kinds: per plane 0 both/copy, 1 all clear, 2 all set"""
    h,w=q.shape;op=q>=0;INF=1e18
    n0=np.zeros((h+1,4),int);n1=np.zeros((h+1,4),int)
    lo=[int(r.argmax()) if r.any() else w for r in op];hi=[w-int(r[::-1].argmax()) if r.any() else 0 for r in op]
    # longest solid run of each row
    run=[]
    for r in op:
        b=(0,0);s=None
        for x in range(w+1):
            v=x<w and r[x]
            if v and s is None:s=x
            if not v and s is not None:
                if x-s>b[1]-b[0]:b=(s,x)
                s=None
        run.append(b)
    pl=[[bool((q[y][op[y]]>>p&1).any()) for p in range(4)] for y in range(h)];nl=[[bool((~q[y][op[y]]>>p&1).any()) for p in range(4)] for y in range(h)]
    def cost(solid,n,x0,x1,a,b):
        W=words(x0,x1);c=RECT
        for p in range(4):
            if solid:c+=PASS+n*((W*8 if a[p] and b[p] else W*4)+6)
            else:c+=(2*PASS+n*W*24) if a[p] and b[p] else PASS+n*W*12
        return c
    C=[0]+[INF]*h;B=[None]*(h+1)
    for y in range(h):
        if C[y]>=INF:continue
        a=[False]*4;b=[False]*4;l,r=w,0;s,e=0,w
        for z in range(y,h):
            a=[i or j for i,j in zip(a,pl[z])];b=[i or j for i,j in zip(b,nl[z])];l=min(l,lo[z]);r=max(r,hi[z]);n=z-y+1
            s=max(s,run[z][0]);e=min(e,run[z][1])
            if r<=l:c,o=0,[]
            else:
                c=cost(0,n,l,r,a,b);o=[(0,l,r)]
                if e-s>=8:
                    k=cost(1,n,s,e,a,b)+(cost(0,n,l,s,a,b) if l<s else 0)+(cost(0,n,e,r,a,b) if e<r else 0)
                    if k<c:c=k;o=[(1,s,e)]+([(0,l,s)] if l<s else [])+([(0,e,r)] if e<r else [])
            if C[y]+c<C[z+1]-1e-6:C[z+1]=C[y]+c;B[z+1]=(y,o)
    R=[];z=h
    while z:
        y,o=B[z]
        for s,l,r in o:
            m=op[y:z,l:r];v=q[y:z,l:r][m]
            if not len(v):continue
            R.append((s,y,z,l,r,[0 if (v>>p&1).any() and (~v>>p&1).any() else 2 if (v>>p&1).any() else 1 for p in range(4)]))
        z=y
    return R[::-1],C[h]
def table(R,known=1):
    """for NBANDS in nat.s: how many; first line, lines, first pixel, pixels, solid, kinds (2 bits a plane, plane 0 lowest)"""
    v=[len(R)]
    for s,y0,y1,x0,x1,k in R:v+=[y0,y1-y0,x0,x1-x0,s,sum(p<<2*i for i,p in enumerate(k)) if known else 0]
    return v
def full(q):
    op=q>=0;v=q[op];h,w=q.shape;return RECT+sum((2*PASS if (v>>p&1).any() else PASS)+h*words(0,w)*(24 if (v>>p&1).any() else 12) for p in range(4))
def draw(q,R):
    """the same picture from the rectangles (check)"""
    o=np.full(q.shape,-1)
    for s,y0,y1,x0,x1,k in R:
        t=q[y0:y1,x0:x1];m=t>=0;assert not s or m.all();o[y0:y1,x0:x1][m]=t[m]
    return (o==q).all()
