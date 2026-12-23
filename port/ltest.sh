# ltest.sh olddir: same frames at several load positions, against another build
V="500 1100 1700 2300 2900"; sed "s#cp st/\*.s st/\*.py st/\*.ld#cp $1/*.s $1/*.py $1/*.ld#" shot.sh > shotd.sh; bash shotd.sh p_old 1 1500 14 "$V" CHEAT=1 STAGE=3 >/dev/null
for pad in ${PADS:-0 9000 21000 33000 47000 60000}; do sed "s#cp st/\*.s st/\*.py st/\*.ld \$O/#&; sed -i 's/^SNAP:/	.space $pad\\\\nSNAP:/' \$O/main.s#" shot.sh > shotd.sh; bash shotd.sh p_$pad 1 1500 14 "$V" CHEAT=1 STAGE=3 >/dev/null; python3 - $pad <<'P'
import sys,numpy as np
from PIL import Image
p=sys.argv[1];sy={l.split()[2]:int(l.split()[0],16) for l in open('p_%s/t.sym'%p) if len(l.split())==3};r=open('p_%s/r2900.bin'%p,'rb').read();L=lambda a:int.from_bytes(r[a:a+4],'big')
N=sy['NARN'];A=[(L(N+8*i),L(N+8*i+4)) for i in range(3)];print('pad',p,'SNAP %x RAM %x screens %x %x'%(sy['SNAP'],L(sy['RAMB']),L(sy['SCR0']),L(sy['SCR1'])),'sprite places',[b-a for a,b in A],'=',sum(b-a for a,b in A),end=' ')
d=[]
for v in(500,1100,1700,2300,2900):
    a,b=[np.array(Image.open('p_%s/v%d.png'%(q,v)).convert('RGB')).astype(int) for q in('old',p)];d.append(int((abs(a-b).max(2)>60).sum()))
print('| pixels different',d)
P
done; rm shotd.sh
