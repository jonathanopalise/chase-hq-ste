# fpsf.sh first last script polls seed env..: speed between two game pictures (the same stretch of road for every build)
A=$1;B=$2;shift 2;O=ff_$$; bash shot.sh $O $1 $2 $3 "20" "${@:4}" >/dev/null; cd $O; S(){ awk -v s=$1 '$3==s{print $1}' t.sym; }
head -1 dbg.ini > d5.ini; printf 'e VBL\n' > p.ini; printf 'e VBL\nquit 0\n' > q.ini
echo "b (\$$(S FLIPS)).l = $A && pc = \$$(S VBL) :once :trace :file p.ini
b (\$$(S FLIPS)).l = 1 && pc = \$$(S VBL) :once :trace :file p.ini
b (\$$(S FLIPS)).l = $B && pc = \$$(S VBL) :once :file q.ini" >> d5.ini
SDL_VIDEODRIVER=dummy SDL_AUDIODRIVER=dummy HOME=$PWD timeout 280 hatari --tos none --machine ste --memsize ${MEM:-1} --sound off --fast-forward on --frameskips 50 --confirm-quit off --parse d5.ini T.PRG < /dev/null > h5.log 2>&1
grep -o "#[0-9]* (dec)" h5.log | tr -dc '0-9\n' | awk -v n=$((B-A)) '{v[NR]=$1} END{printf "first picture at VBL %d; %.2f VBL a picture = %.2f fps\n",v[1],(v[3]-v[2])/n,50*n/(v[3]-v[2])}'; cd ..; rm -rf $O
