# tear.sh script polls seed first last env..: is a screen ever changed while it is on show?
V=$(seq $4 $5 | tr '\n' ' '); bash shot.sh trr $1 $2 $3 "$V" "${@:6}" >/dev/null; cd trr; python3 - $V <<'P'
import sys,re
h=open('h.log').read();B={}
for b in h.split("Reading debugger commands from ")[1:]:
    m=re.match(r"'s(\d+).ini'",b)
    if m:
        r=[int(x,16) for x in [l for l in b.splitlines() if re.match(r'^[0-9A-Fa-f]{8}:',l)][0][10:].split()[:16]];B[int(m[1])]=r[1]<<16|r[3]<<8|r[13]
v=sorted(B);n=bad=0
for a,b in zip(v,v[1:]):
    if B[a]!=B[b]:continue
    x=open('r%d.bin'%a,'rb').read()[B[a]:B[a]+32000];y=open('r%d.bin'%b,'rb').read()[B[a]:B[a]+32000];n+=1
    d=[i for i in range(0,32000,2) if x[i:i+2]!=y[i:i+2]]
    if d:bad+=1;print(a,b,'%x'%B[a],len(d),'words; lines',sorted({i//160 for i in d})[:12])
print('pairs',n,'changed while shown',bad)
P
rm -f r*.bin
