#!/bin/bash
# runt.sh script polls seed [env..]   -> build test and run in hatari
S=$1;P=$2;R=$3;shift 3
env "$@" KEYS=${ST:-st}/keys.bin CKS=${ST:-st}/hash.bin INITRAM=${ST:-st}/init.bin ./trace2 snap.bin /tmp/rt${ST} $S $P $R | tail -1
cd ${ST:-st}; sed 's#"[^"]*snap.bin"#"init.bin"#' test.s > test2.s
python3 -c "
import mkprg;print(mkprg.mk('test2.s','T.PRG',('--defsym','CHECK=1')+tuple('$WDEF'.split())))"
B=$((0x1100)); m68k-linux-gnu-ld -Ttext 0x1100 --defsym BASE=0x1100 -e 0 -T flat2.ld -o t.elf o.o; m68k-linux-gnu-nm t.elf | sort > t.sym
sy(){ awk -v s=$1 '$3==s{print $1}' t.sym; }
cat > trap.ini <<EOF
r
d
m \$$(sy TRAPINF) 32
m \$$(sy LEVPTR) 32
savebin dump.bin \$90000 \$10000
quit 0
EOF
cat > dbg.ini <<EOF
b pc = \$$(sy start) :once :trace :file sr.ini
b pc = \$$(sy TRAP) :once :file trap.ini
b pc = \$$(sy MISM) :once :file trap.ini
b pc = \$$(sy DONE) :once :file trap.ini
b VBL = ${VBLS:-190000} :once :file trap.ini
EOF
printf 'r sr=$2700\n' > sr.ini
export SDL_VIDEODRIVER=dummy SDL_AUDIODRIVER=dummy HOME=$PWD; echo "TRAP $(sy TRAP) MISM $(sy MISM) DONE $(sy DONE)"
timeout ${TMO:-100} hatari --tos none --machine ste --memsize 4 --sound off --fast-forward on --frameskips 50 --confirm-quit off --debug-except bus,address,illegal,zerodiv,chk,trapv,privilege --run-vbls 200000 --parse dbg.ini T.PRG < /dev/null > h.log 2>&1; echo rc $?
grep -A12 "Reading debugger commands from 'trap.ini'" h.log | cut -c1-110; grep -A6 "^> m" h.log
