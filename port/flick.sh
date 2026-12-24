#!/bin/bash
# flick.sh srcdir script polls seed "vbl count" env... : records the emulator's real picture, frame by frame, and counts
# how often one new game picture takes more than one step to appear
D=$1;S=$2;P=$3;R=$4;N=$5;shift 5; cd "$(dirname "$0")"; O=flk_$D; rm -rf $O; mkdir $O; cp $D/*.s $D/*.py $D/*.ld $O/
env "$@" KEYS=$O/keys.bin INITRAM=$O/init.bin ./trace2 snap.bin /tmp/rt$O $S $P $R >/dev/null
cd $O; sed -i 's#"[^"]*snap[ste]*.bin"#"init.bin"#' main.s; python3 mkp.py main.s T.PRG --defsym BARE=1 --defsym DEMO=1 $TR 2>&1 | grep -i "error"
m68k-linux-gnu-ld -Ttext 0x1100 -e 0 -T prg.ld --defsym BASE=0x1100 -o t.elf m.o 2>/dev/null; m68k-linux-gnu-nm t.elf | sort > t.sym
sy(){ awk -v s=$1 '$3==s{print $1}' t.sym; }; printf 'r sr=$2700\n' > sr.ini; python3 ../fix8.py >> sr.ini; printf "b pc = \$$(sy start) :once :trace :file sr.ini\n" > d.ini
SDL_VIDEODRIVER=dummy SDL_AUDIODRIVER=dummy HOME=$PWD timeout 280 hatari --tos none --machine ste --memsize ${MEM:-1} --sound off --fast-forward on --confirm-quit off --borders off --statusbar off --drive-led off --frameskips 0 --avirecord --avi-vcodec png --avi-file $PWD/a.avi --run-vbls $N --parse d.ini T.PRG < /dev/null > h.log 2>&1
ffmpeg -loglevel error -y -i a.avi -vf "select='gte(n,300)',scale=320:200:flags=neighbor" -fps_mode passthrough -f rawvideo -pix_fmt gray a.raw
python3 - <<'P'
import numpy as np
a=np.memmap('a.raw',np.uint8).reshape(-1,200,320)
n=len(a);ch=[0]+[int((abs(a[i].astype(np.int16)-a[i-1])>12).sum()) for i in range(1,n)]
big=[i for i in range(n) if ch[i]>300];dbl=[i for i in big if i+1<n and ch[i+1]>300]
small=[i for i in range(n) if 0<ch[i]<=300 ]
print('frames',n,'picture changes',len(big),'in two steps',len(dbl),'small changes',len(small),dbl[:6])
P
python3 ../late.py
