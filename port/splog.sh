#!/bin/bash
# splog.sh out script polls seed "vbl" env..: logs every sprite drawn (size, planes, place)
bash shot.sh $1 $2 $3 $4 "$5" "${@:6}" | tail -1; cd $1; sy(){ awk -v s=$1 '$3==s{print $1}' t.sym; }
sed -n "/^b pc/p" dbg.ini | head -1 > d3.ini
printf "m \$$(sy NS_PW) 8\nm \$$(sy NS_P) 4\nm \$$(sy NS_X) 14\nm \$$(sy FLIPS) 4\n" > sp.ini
echo "b pc = \$$(sy NBLIT) && VBL > 300 :trace :quiet :file sp.ini" >> d3.ini
printf 'quit 0\n' > q.ini; echo "b VBL = $5 :once :file q.ini" >> d3.ini
SDL_VIDEODRIVER=dummy SDL_AUDIODRIVER=dummy HOME=$PWD timeout 280 hatari --tos none --machine ste --memsize ${MEM:-1} --sound off --fast-forward on --frameskips 50 --confirm-quit off --parse d3.ini T.PRG < /dev/null > sl.log 2>&1
grep -E '^[0-9A-Fa-f]{8}:' sl.log | wc -l
