#!/bin/bash
# shot.sh outdir script polls seed "vbl list" env...   bare demo build with recorded keys; dump RAM at VBLs
O=$1;S=$2;P=$3;R=$4;V=$5;shift 5; cd "$(dirname "$0")"; rm -rf $O; mkdir $O; cp st/*.s st/*.py st/*.ld $O/
env "$@" KEYS=$O/keys.bin CKS=/tmp/cks INITRAM=$O/init.bin ./trace2 snap.bin /tmp/rt$O $S $P $R | tail -1
cd $O; sed -i 's#"[^"]*snap[ste]*.bin"#"init.bin"#' main.s; python3 mkp.py main.s T.PRG --defsym BARE=1 --defsym DEMO=1 $TR 2>&1 | grep text
m68k-linux-gnu-ld -Ttext 0x1100 -e 0 -T prg.ld --defsym BASE=0x1100 -o t.elf m.o 2>/dev/null; m68k-linux-gnu-nm t.elf | sort > t.sym
sy(){ awk -v s=$1 '$3==s{print $1}' t.sym; }
printf 'r sr=$2700\n' > sr.ini; python3 ../fix8.py >> sr.ini; printf "b pc = \$$(sy start) :once :trace :file sr.ini\nb pc = \$$(sy TRAP) :once :file tr.ini\n" > dbg.ini
printf "r\nm \$$(sy TRAPINF) 16\nquit 0\n" > tr.ini
L=""; for v in $V; do printf "savebin r$v.bin 0 \$${DUMP:-100000}\nm \$ff8200 16\nm \$ff8240 32\nm \$$(sy FLIPS) 8\n" > s$v.ini; echo "b VBL = $v :once :trace :file s$v.ini" >> dbg.ini; L=$v; done
printf "quit 0\n" >> s$L.ini
export SDL_VIDEODRIVER=dummy SDL_AUDIODRIVER=dummy HOME=$PWD
timeout ${TMO:-100} hatari --tos none --machine ste --memsize ${MEM:-1} --sound off --fast-forward on --frameskips 50 --confirm-quit off --parse dbg.ini T.PRG < /dev/null > h.log 2>&1
python3 - $V <<'EOF'
import re,sys
from PIL import Image
h=open('h.log').read();blk=h.split("Reading debugger commands from ")
for b in blk[1:]:
    m=re.match(r"'s(\d+).ini'",b)
    if not m:
        if b.startswith("'tr.ini"):print('TRAP',b[:900])
        continue
    v=m[1];ls=[l for l in b.splitlines() if re.match(r'^[0-9A-Fa-f]{8}:',l)]
    by=lambda l:[int(x,16) for x in l[10:].split()[:16]]
    r=by(ls[0]);base=r[1]<<16|r[3]<<8|r[13]
    p=by(ls[1])+by(ls[2]);pal=[]
    for i in range(16):
        w=p[2*i]<<8|p[2*i+1];f=lambda n:(((n&7)<<1)|(n>>3))*17;pal.append((f(w>>8&15),f(w>>4&15),f(w&15)))
    ram=open('r%s.bin'%v,'rb').read();sy={l.split()[2]:int(l.split()[0],16) for l in open('t.sym') if len(l.split())==3}
    lp=[pal]*200
    if 'NBCUR' in sy:
        L4=lambda a:int.from_bytes(ram[a:a+4],'big');q=L4(sy['NBCUR']);q=q and sy['NBND%d'%[L4(sy['SCR%d'%k]) for k in(0,1,2) if 'SCR%d'%k in sy].index(base)];W2=lambda a:ram[a]<<8|ram[a+1]
        if q:
            y=0;cur=list(pal);z=W2(sy['NPALP']+10);cur[5]=tuple((((z>>k&7)<<1)|(z>>k+3&1))*17 for k in(8,4,0))
            
            if 'NHPAL' in sy:
                g=lambda w:tuple((((w>>k&7)<<1)|(w>>k+3&1))*17 for k in(8,4,0));cur[11]=g(W2(sy['NPALP']+22))
                for k in range(4):cur[12+k]=g(W2(sy['NHPAL']+2*k))
            for yy in range(200):lp[yy]=list(cur)
            if 'NLEND' in sy:
                y=ram[q+1];d=ram[q+15];e=q+28
                while 1:
                    if y>199:break
                    cur[5]=g(W2(e+10));cur[11]=g(W2(e+12))
                    for k in range(4):cur[12+k]=g(W2(e+2+2*k))
                    for yy in range(y,200):lp[yy]=list(cur)
                    y+=d;d=ram[e+1];e+=14
                q=0;ram=bytes([0,255])+ram[2:]
            while W2(q)!=255:
                y+=W2(q)&255
                f=lambda n:(((n&7)<<1)|(n>>3))*17;g=lambda w:(f(w>>8&15),f(w>>4&15),f(w&15));z=W2(q+2)
                if z&0x8000:
                    cur[5]=g(z)
                    if W2(q+4)&0x8000 and 'NBGX' in sy:
                        for k in range(3):cur[12+k]=g(W2(q+4+2*k))
                else:
                    for k in range(4):cur[12+k]=g(W2(q+2+2*k))
                    if W2(q+8)&0x8000 and 'NBLU' in sy:cur[5]=g(W2(sy['NBLU']))
                    if W2(q+6)&0x8000 and 'NRED' in sy:cur[11]=g(W2(sy['NHPAL']+8))
                for yy in range(y,200):lp[yy]=list(cur)
                q+=10
    im=Image.new('RGB',(320,200));px=im.load()
    for y in range(200):
        for g in range(20):
            o=base+y*160+g*8;w=[ram[o+2*k]<<8|ram[o+2*k+1] for k in range(4)]
            for x in range(16):px[g*16+x,y]=lp[y][sum(((w[k]>>(15-x))&1)<<k for k in range(4))]
    im.save('v%s.png'%v);f=by(ls[3]);print('vbl',v,'screen %06x'%base,'flips',f[0]<<24|f[1]<<16|f[2]<<8|f[3])
EOF
