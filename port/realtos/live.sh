# live.sh out mem disk vbls "t:key:down ..." [opts]: in real time, with keys (seconds from the start)
O=$1;M=$2;D=$3;V=$4;E=$5;shift 5; cd "$(dirname "$0")"; rm -rf $O; mkdir -p $O; [ -f "$D" ] && cp $D $O/D.ST; cd $O; cp ../etos512us.img .; : > d.ini
[ -n "$OUT" ] && { printf "setopt --disk-a none\n" > out.ini; echo "b VBL = $OUT :once :trace :quiet :file out.ini" >> d.ini; }
l=0; for v in $V; do printf "screenshot v$v.png\n" > s$v.ini; echo "b VBL = $v :once :trace :quiet :file s$v.ini" >> d.ini; l=$v; done; echo "quit 0" >> s$l.ini
Xvfb :${DISPN:-77} -screen 0 1000x800x24 >/dev/null 2>&1 & X=$!; sleep 1; export DISPLAY=:${DISPN:-77}
SDL_AUDIODRIVER=dummy HOME=$PWD timeout 400 hatari --tos etos512us.img --machine ste --memsize $M --monitor tv --borders on --statusbar on --sound off --confirm-quit off --disk-a D.ST --fastfdc off --joy1 keys --parse d.ini "$@" </dev/null > h.log 2>&1 & H=$!
s=$(date +%s.%N); for e in $E; do IFS=: read t k a <<< "$e"; python3 -c "import time;time.sleep(max(0,$s+$t-time.time()))"; kill -0 $H 2>/dev/null || break; xdotool key$a $k; done
wait $H; kill $X
