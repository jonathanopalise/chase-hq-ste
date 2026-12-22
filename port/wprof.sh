# wprof.sh script polls seed env: profile the full wide build between VBL 300 and 2300
bash shot.sh sp $1 $2 $3 "2300" "${@:4}" | grep flips; cd sp
sed -i 's/^b VBL = 2300.*//' dbg.ini; printf 'profile on\n' > pon.ini; printf 'profile off\nprofile save prof.txt\nquit 0\n' > poff.ini
printf 'b VBL = 300 :once :trace :file pon.ini\nb VBL = 2300 :once :file poff.ini\n' >> dbg.ini
SDL_VIDEODRIVER=dummy SDL_AUDIODRIVER=dummy HOME=$PWD timeout 100 hatari --tos none --machine ste --memsize 1 --sound off --fast-forward on --frameskips 50 --confirm-quit off --parse dbg.ini T.PRG < /dev/null > h2.log 2>&1
