# exact.sh "frames" script polls seed env: finished pictures (bits and line colours, taken where NEND hands them over), old build against new
cd "$(dirname "$0")"; OLD=${OLD:-st_v35}; T=$$
one(){ d=$1; shift; O=ex_${d}_$T; sed "s#cp st/\*.s st/\*.py st/\*.ld#cp $d/*.s $d/*.py $d/*.ld#" shot.sh > sx_$O.sh; bash sx_$O.sh $O $2 $3 $4 "20" "${@:5}" > /dev/null; cd $O
S(){ awk -v s=$1 '$3==s{print $1}' t.sym; }; grep -v "VBL = " dbg.ini > d2.ini; l=0
for n in $1; do printf "savebin n$n.bin \$$(S NSCR) 4\nsavebin k$n.bin \$$(S NKEY) 512\nsavebin r$n.bin 0 \$${DUMP:-100000}\n" > s$n.ini; echo "b (\$$(S FLIPS)).l = $n && pc = \$$(S NFADE) :once :trace :file s$n.ini" >> d2.ini; l=$n; done; echo "quit 0" >> s$l.ini
SDL_VIDEODRIVER=dummy SDL_AUDIODRIVER=dummy HOME=$PWD timeout 280 hatari --tos none --machine ste --memsize ${MEM:-1} --sound off --fast-forward on --frameskips 50 --confirm-quit off --parse d2.ini T.PRG < /dev/null > h.log 2>&1; cd ..; }
one $OLD "$@" & one st "$@" & wait
python3 - ex_${OLD}_$T ex_st_$T $1 <<'P'
import sys
def g(d,f):
    n=int.from_bytes(open(f'{d}/n{f}.bin','rb').read(),'big');r=open(f'{d}/r{f}.bin','rb').read();assert len(r)>n+32000,(n,len(r))
    return r[n:n+32000],open(f'{d}/k{f}.bin','rb').read()
same=0;bad=[]
for f in sys.argv[3:]:
    a,b=g(sys.argv[1],f),g(sys.argv[2],f)
    if a==b:same+=1
    else:
        L=[i for i in range(200) if a[0][i*160:i*160+160]!=b[0][i*160:i*160+160]];K=[i for i in range(128) if a[1][i*4:i*4+4]!=b[1][i*4:i*4+4]]
        bad.append((f,'lines',L[:1]+L[-1:],len(L),'colours',K[:1]+K[-1:],len(K)))
print('identical',same,'of',len(sys.argv)-3,bad[:12])
P
