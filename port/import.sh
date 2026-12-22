#!/bin/bash
# import.sh Chase-HQ_Amstrad-CPC_EN.zip
# Rebuilds every input the port needs from your own copy of the CPC game. Nothing this makes belongs in the repository.
set -e
Z=$(realpath "$1"); cd "$(dirname "$0")"; rm -rf orig; mkdir -p orig smp log
unzip -qo "$Z" -d orig
gcc -O2 -w -o cpc cpc.c z80.c; gcc -O2 -w -o snd snd.c z80.c -lm; gcc -O2 -w -o trace trace.c z80.c; cp trace trace2
for m in 64 128; do SNAP=snap$m.bin ./cpc orig log $m 3000; done     # load it on an emulated CPC, stop as the game starts
python3 - <<'P'
s=open('snap128.bin','rb').read()
open('snap.bin','wb').write(s[:0x10000]);open('speech.bin','wb').write(s[0x10000:0x14000])
open('levels.bin','wb').write(s[0x59ab:0x79ab]+s[0x16000:0x20000])
P
# record the original's bit-banged sound effects and speech as samples: name, entry point, A', D, E, level
while read -r n a; do ./snd smp/$n.raw $a > /dev/null; done <<'P'
fx1 9a3 0 6 0
fx2 9a3 0 a 0
fx3 a1a 0 2 0
fx4 a1a 0 6 0
fx5 a7a 0 50 1
fx6 a7a 0 1a 2
fx7 a7a 0 2 64
fx8 a9b 0 78 78
fx9 a9b 0 a0 f0
fx10 a9b 0 c8 c8
fx11 a9b 0 1 1
sp1 b7e 1 0 0 115
sp2 b7e 2 0 0 115
sp3 b7e 3 0 0 115
sp4 b7e 4 0 0 115
sp5 b7e 5 0 0 115
P
sha256sum -c inputs.sha256
echo "Tracing the original game (several minutes)..."; bash runs.sh
