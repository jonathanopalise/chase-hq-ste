# psg.sh dir out script polls seed vbls env..: every write to the sound chip in a drive (st dir)
cd "$(dirname "$0")"; D=$1; O=$2; V=$6; sed "s#cp st/\*.s st/\*.py st/\*.ld#cp $D/*.s $D/*.py $D/*.ld#" shot.sh > sp_$O.sh; bash sp_$O.sh $O $3 $4 $5 20 "${@:7}" >/dev/null; cd $O
S(){ awk -v s=$1 '$3==s{print $1}' t.sym; }; grep -v "VBL = " dbg.ini > d2.ini; echo "quit 0" > qq.ini; echo "b VBL = $V :once :file qq.ini" >> d2.ini
for l in SPSEE MUSST L031e L159f L0b75 L1590 L1166 L10f8; do a=$(S $l); [ -n "$a" ] && echo "b pc = \$$a :trace :quiet :file m_$l.ini" >> d2.ini && printf "e VBL\ne \$$a\n" > m_$l.ini; done
SDL_VIDEODRIVER=dummy SDL_AUDIODRIVER=dummy HOME=$PWD timeout 280 hatari --tos none --machine ste --memsize 1 --sound off --fast-forward on --frameskips 50 --confirm-quit off --trace psg_write --parse d2.ini T.PRG </dev/null >h.log 2>&1; ls -la h.log; grep -c "" h.log
