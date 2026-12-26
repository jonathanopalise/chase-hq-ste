# radt.sh out "extra defsyms" "vbls" : the radio in the test rig (file built in), pictures with borders, border trace
cd "$(dirname "$0")"; O=$1; TRX="--defsym RADT=1 $2"; 
sed 's#cd "\$O"#cd "$O"#' shot.sh > shr.sh; MEM=1 TR="$TRX" bash shr.sh $O 1 6000 4 20 X=1 > /tmp/radt.log 2>&1; cd $O; [ -f T.PRG ] || { tail /tmp/radt.log; exit 1; }
grep -v "VBL = " dbg.ini > d2.ini; l=0; for v in $3; do printf "screenshot v$v.png\n" > p$v.ini; echo "b VBL = $v :once :quiet :file p$v.ini" >> d2.ini; l=$v; done; echo "quit 0" >> p$l.ini
Xvfb :78 -screen 0 1000x800x24 >/dev/null 2>&1 & X=$!; sleep 1
DISPLAY=:78 SDL_AUDIODRIVER=dummy HOME=$PWD timeout 100 hatari --tos none --machine ste --memsize 1 --monitor tv --borders on --statusbar off --frameskips 0 --sound off --fast-forward on --confirm-quit off --trace video_border_v,video_border_h,video_sync --parse d2.ini T.PRG </dev/null > h.log 2>&1
kill $X
