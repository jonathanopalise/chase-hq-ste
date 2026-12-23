#!/bin/bash
# after a runt.sh mismatch: cmp.sh script seed [env]
F=$(grep -A2 '^> m' ${ST:-st}/h.log | grep -v '^>\|^--' | sed -n '3p' | cut -c47-57 | tr -d ' '); N=$((16#$F-1)); S=$1;R=$2;shift 2
echo "flip index $N"; rm -f ref${ST}.bin; env "$@" REFN=ref${ST}.bin CKS=/tmp/x${ST} DUMPFLIP=$N timeout 100 ./trace2 snap.bin /tmp/rt2${ST} $S 100000 $R >/dev/null & P=$!; for i in $(seq 60); do sleep 0.3; [ -s ref${ST}.bin ] && break; done; sleep 0.3; kill $P 2>/dev/null
python3 - <<EOF
a=open('${ST:-st}/dump.bin','rb').read();b=open('ref${ST}.bin','rb').read();import struct
w=struct.unpack('<65536H',b[65536:]);d=[i for i in range(0x300,65536) if a[i]!=b[i] and i!=0xf11 and not(i>=0x8000 and i%2048<1536) and i not in [*range(0x1696,0x16a7),*range(0x16a9,0x16b5),0x1789,0x178a,0x4a45,0x4a46,0x4a7b,0x4a9d,0x4abf,0x4004,0x4011,0x401b,0x4020,0x5213,0x5222,0x4d21,0x4d22,0x2636,0x2637,0x26ac,0x26ad,0x2644,0x2623,0x2624,0x276d,0x282d,0x283b,0x283c,0x283e,0x27f5,0x2838,0x2839,0x2846,0x2847,0x28b2,0x28b3,0x295e,0x295f,0x2a0f,0x2a10,0x2aed,0x2aee,0x250c,0x253c,0x31ea,0x31fa,0x3764,0x3789,0x378f,0x3792]]
print(len(d),'diffs');r=[]
for i in d:
    if r and i-r[-1][1]<=2 and w[i]==r[-1][2]:r[-1][1]=i
    else:r.append([i,i,w[i]])
for x in r[:24]:print('%04x-%04x by %04x st=%s ref=%s'%(x[0],x[1],x[2],a[x[0]:min(x[1]+1,x[0]+8)].hex(),b[x[0]:min(x[1]+1,x[0]+8)].hex()))
EOF
