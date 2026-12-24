# cmpc.sh "stages": same game pictures without (cx_st0) and with (c_st) the ready-made sprite code
F="60 100 150 200 250 300 350 400 500 600 700 800 840 900 950 1000 1050 1080"
export DUMP=400000
A=("" "1 1500 4 X=1" "1 6000 12 CHEAT=1 STAGE=2" "1 5000 13 CHEAT=1 STAGE=3" "1 6000 14 CHEAT=1 ONEHIT=1 STAGE=4 TURBO=1" "1 5000 15 CHEAT=1 ONEHIT=1 STAGE=5 TURBO=1")
for i in $1; do for k in 0 1; do rm -rf c_st; if [ $k = 1 ]; then export TR="--defsym TRIP=1 --defsym CSPRT=0x1c0000"; else export TR="--defsym TRIP=1"; fi; MEM=4 bash cmpn.sh "$F" ${A[$i]} > /dev/null; rm -rf /tmp/cq$k; mkdir /tmp/cq$k; mv c_st/v*.png /tmp/cq$k/; done
python3 - $i $F <<'P'
import sys,os,numpy as np
from PIL import Image
o=[]
for f in sys.argv[2:]:
    p=['/tmp/cq%d/v%s.png'%(k,f) for k in(0,1)]
    if not all(map(os.path.exists,p)):o.append(f+':missing');continue
    a,b=[np.array(Image.open(x).convert('RGB')).astype(int) for x in p];m=abs(a-b).max(2)>17;r=np.where(m.any(1))[0];o.append('%s:%d%s'%(f,m.sum(),' rows %d-%d'%(r[0],r[-1]) if len(r) else ''))
print('stage',sys.argv[1],' | '.join(o))
P
done
