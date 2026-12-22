# dbgn.sh dir "bp condition" extra-commands : show state when the condition first holds
cd $1; sy(){ awk -v s=$1 '$3==s{print $1}' t.sym; }
( echo r; echo "history 63"; for v in NVEC NS_X NBUF0 NYMIN CUR; do echo "e \$$(sy $v)"; echo "m \$$(sy $v) 32"; done; echo -e "$3"; echo quit 0 ) > ex.ini
printf "history cpu 60\nr sr=\$2700\n" > sr.ini; printf "b pc = \$$(sy start) :once :trace :file sr.ini\nb $2 :once :file ex.ini\n" > d9.ini
SDL_VIDEODRIVER=dummy SDL_AUDIODRIVER=dummy HOME=$PWD timeout ${TMO:-60} hatari --tos none --machine ste --memsize 1 --sound off --fast-forward on --frameskips 50 --confirm-quit off --parse d9.ini T.PRG < /dev/null 2>&1 > dn.log 2>&1; grep -A400 "commands from .ex.ini" dn.log
