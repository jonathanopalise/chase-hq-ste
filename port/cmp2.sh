# cmpv.sh "frame numbers" script polls seed env: same game frame drawn by the old and new builds, side by side
for d in st_v34 st; do sed "s#cp st/\*.s st/\*.py st/\*.ld#cp $d/*.s $d/*.py $d/*.ld#" shot.sh > shotc.tmp.sh; bash shotc.tmp.sh c_$d $2 $3 $4 "20000" "${@:5}" > /dev/null & wait
cd c_$d; F=$(awk '$3=="FLIPS"{print $1}' t.sym); P=$(awk '$3=="VBL"{print $1}' t.sym); rm -f r*.bin v*.png
grep -v "VBL = " dbg.ini > d2.ini; for n in $1; do sed "s/r20000.bin/r$n.bin/;/^quit/d" s20000.ini > s$n.ini; echo "b (\$$F).l = $((n+1)) && pc = \$$P :once :trace :file s$n.ini" >> d2.ini; l=$n; done; echo "quit 0" >> s$l.ini
SDL_VIDEODRIVER=dummy SDL_AUDIODRIVER=dummy HOME=$PWD timeout 280 hatari --tos none --machine ste --memsize ${MEM:-1} --sound off --fast-forward on --frameskips 50 --confirm-quit off --parse d2.ini T.PRG < /dev/null > h.log 2>&1
sed -n '/^python3 - \$V/,/^EOF$/p' ../shot.sh | sed "s/python3 - \$V/python3 - $1/" > dec.sh; bash dec.sh | tail -1; rm -f r*.bin; cd ..; done
