# saytest.sh script polls seed vbls env..: plays a recorded drive with speech on; lists what is said and when, checks the sound
S=$1;P=$2;R=$3;N=$4;shift 4; cd "$(dirname "$0")"; O=say_t; rm -rf $O; mkdir $O; cp st/*.s st/*.py st/*.ld $O/
env "$@" KEYS=$O/keys.bin INITRAM=$O/init.bin ./trace2 snap.bin /tmp/rt$O $S $P $R >/dev/null
cd $O; sed -i 's#"[^"]*snap[ste]*.bin"#"init.bin"#' main.s; python3 mkp.py main.s T.PRG --defsym BARE=1 --defsym DEMO=1 $TR --defsym SAYTEST=1 2>&1 | grep -i "error"
m68k-linux-gnu-ld -Ttext 0x1100 -e 0 -T prg.ld --defsym BASE=0x1100 -o t.elf m.o 2>/dev/null; m68k-linux-gnu-nm t.elf | sort > t.sym
sy(){ awk -v s=$1 '$3==s{print $1}' t.sym; }; printf 'r sr=$2700\nloadbin ../say.bin $%x\n' $((0x200000-320)) > sr.ini; printf 'e VBL\nr\nm $%s 8\n' $(sy FLIPS) > n.ini
printf 'b pc = $%s :once :trace :file sr.ini\nb pc = $%s :trace :file n.ini\n' $(sy start) $(sy SAYNX) > d.ini
SDL_VIDEODRIVER=dummy SDL_AUDIODRIVER=dummy HOME=$PWD timeout 400 hatari --tos none --machine ste --memsize 4 --sound 25033 --fast-forward on --confirm-quit off --frameskips 0 --borders off --statusbar off --drive-led off --avirecord --avi-vcodec png --avi-file $PWD/a.avi --run-vbls $N --parse d.ini T.PRG < /dev/null > h.log 2>&1
ffmpeg -loglevel error -y -i a.avi -vn o.wav; python3 ../saylog.py
