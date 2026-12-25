# place of the backdrop in every picture: new (thirds of a pixel) beside the game's own (steps of 4 pixels)
cd "$(dirname "$0")"; O=bgt; bash shot.sh $O $2 $3 $4 20 "${@:5}" >/dev/null; cd $O
S(){ awk -v s=$1 '$3==s{print $1}' t.sym; }; grep -v "VBL = " dbg.ini > d2.ini; l=0
for n in $1; do printf "savebin x$n.bin \$$(S NBX) 2\nsavebin c$n.bin \$$(S NSCR) 4\nsavebin r$n.bin 0 \$100000\n" > s$n.ini; echo "b (\$$(S FLIPS)).l = $n && pc = \$$(S NFADE) :once :trace :file s$n.ini" >> d2.ini; l=$n; done; echo "quit 0" >> s$l.ini
SDL_VIDEODRIVER=dummy SDL_AUDIODRIVER=dummy HOME=$PWD timeout 280 hatari --tos none --machine ste --memsize 1 --sound off --fast-forward on --frameskips 50 --confirm-quit off --parse d2.ini T.PRG </dev/null >h.log 2>&1
python3 - $1 <<'P'
import sys,numpy as np
from collections import Counter
N=[];G=[];I=[]
for f in sys.argv[1:]:
    r=open('r%s.bin'%f,'rb').read();ram=next(b for b in range(0,len(r)-65536,65536) if r[b+0x3e0b:b+0x3e11]==bytes([4,1,3,1,2,1]));N.append(int.from_bytes(open('x%s.bin'%f,'rb').read(),'big'));G.append(r[ram+0x4cc4])
    a=int.from_bytes(open('c%s.bin'%f,'rb').read(),'big');p=np.frombuffer(r[a:a+32000],np.uint8).reshape(200,20,4,2);b=np.unpackbits(p.transpose(0,2,1,3).reshape(200,4,40),axis=2);I.append(b[0:130,0]+2*b[0:130,1]+4*b[0:130,2]+8*b[0:130,3])
d=lambda L,m:[(b-a+m//2)%m-m//2 for a,b in zip(L,L[1:])]
dn=d(N,2304);dg=d(G,22)
px=d([n//3 for n in N],768)
print('pixels per picture:',sorted(Counter(px).items()));print('original pixels per picture:',sorted(Counter(-4*g for g in dg).items()))
print('total new',sum(dn)/3,'original',-4*sum(dg))
# what the screen shows: shift of the skyline (screen lines 56-63) from one picture to the next, against px
C=Counter()
top=lambda P:next((y for y in range(44,110) if (P[y]!=5).sum()>12),None)
for i in range(len(px)):
    A,B=I[i],I[i+1];ta,tb=top(A),top(B)
    if ta is None or tb is None:C['no backdrop']+=1;continue
    best=sorted((((B[tb:tb+9,16:304]!=A[ta+dy:ta+dy+9,16+k:304+k]).mean(),k,dy) for k in range(-10,11) for dy in(-1,0,1)))
    e,k,dy=best[0]
    if e<.06 and next(x[0] for x in best if x[1]!=k)>e+.02:C['as computed' if k==px[i] else 'other %d/%d'%(k,px[i])]+=1
    else:C['unclear']+=1
print('seen on screen:',C.most_common(8))
print('sample new',px[40:80]);print('sample old',[-4*g for g in dg[40:80]])
P
