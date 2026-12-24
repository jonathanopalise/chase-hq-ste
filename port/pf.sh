# pf.sh script polls seed env..: profile between game pictures 50 and 1450
O=pfl; bash shot.sh $O $1 $2 $3 "20" "${@:4}" >/dev/null; cd $O; S(){ awk -v s=$1 '$3==s{print $1}' t.sym; }
head -1 dbg.ini > d5.ini; printf 'profile on\n' > p.ini; printf 'profile off\nprofile save prof.txt\nquit 0\n' > q.ini
echo "b (\$$(S FLIPS)).l = 50 && pc = \$$(S VBL) :once :trace :file p.ini
b (\$$(S FLIPS)).l = 1450 && pc = \$$(S VBL) :once :file q.ini" >> d5.ini
SDL_VIDEODRIVER=dummy SDL_AUDIODRIVER=dummy HOME=$PWD timeout 280 hatari --tos none --machine ste --memsize ${MEM:-1} --sound off --fast-forward on --frameskips 50 --confirm-quit off --parse d5.ini T.PRG < /dev/null > h5.log 2>&1
cp prof.txt ./p1.txt; cp t.sym ./s1.sym
