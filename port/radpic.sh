# radpic.sh: after radt.sh rt: is the radio's picture in memory still right at the end, and does nothing else use the borrowed tables?
cd "$(dirname "$0")/rt"; S(){ awk -v s=$1 '$3==s{print $1}' t.sym; }; B=$(python3 -c "print('%x'%(((0x$(S NBG)+255)&~255)))"); sed '/VBL = /d' dbg.ini > d5.ini
for l in NCONV NSPR NBGMK NFLUSH; do echo "b pc = \$$(S $l) && VBL > 134 && VBL < ${1:-172} :trace :quiet :file y$l.ini" >> d5.ini; echo "e VBL" > y$l.ini; done
echo "b VBL = ${1:-172} :once :quiet :file z.ini" >> d5.ini; printf "savebin z.bin \$$B \$ac80\nquit 0\n" > z.ini; SDL_VIDEODRIVER=dummy SDL_AUDIODRIVER=dummy HOME=$PWD timeout 60 hatari --tos none --machine ste --memsize 1 --sound off --fast-forward on --frameskips 50 --confirm-quit off --parse d5.ini T.PRG </dev/null 2>&1 | grep -c "from 'y"
python3 -c "
import sys;sys.path.insert(0,'..')
from mkradio import unlz4
r=bytes(1440)+unlz4(open('../dist/RADIO.DAT','rb').read()[44:],38400)+bytes(44160-39840);z=open('z.bin','rb').read();print('wrong bytes in the 276 lines:',sum(a!=b for a,b in zip(r,z)))"
