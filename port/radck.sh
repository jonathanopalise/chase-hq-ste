# radck.sh dir: were both borders open in every frame of the radio? (after radt2.sh)
cd "$(dirname "$0")"; python3 - $1 <<'P'
import re,sys
from collections import Counter
F=[];c=None
for l in open(sys.argv[1]+'/h.log',errors='replace'):
    if 'detect vsync=on' in l:
        if c:F.append(c)
        c=[]
    elif c is not None:
        m=re.search(r'sync=0x0([02]) .*line_cyc_w=(\d+) @ nHBL=\d+/video_hbl_w=(\d+)',l)
        if m:c.append((m[1],int(m[3]),int(m[2])))
        elif 'remove top' in l:c.append('T')
        elif 'remove bottom' in l and '60Hz' not in l:c.append('B')
R=[f for f in F if any(x[0]=='0' for x in f if x not in('T','B'))]
print('frames with switches',len(R),'both open',sum('T' in f and 'B' in f for f in R),'others',[f for f in R if not('T' in f and 'B' in f)][:3])
print({k:(min(v),max(v)) for k,v in {(s,l):[x[2] for f in R for x in f if x not in('T','B') and x[:2]==(s,l)] for s,l in {x[:2] for f in R for x in f if x not in('T','B')}}.items()})
P
