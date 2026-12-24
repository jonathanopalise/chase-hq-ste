cd "$(dirname "$0")/../st" && python3 mkp.py main.s CHASEHQ.PRG 2>&1 | grep text; cd ..; mkdir -p dist; python3 mkpack.py st/CHASEHQ.PRG dist; cp dist/CHASEHQ.PRG dist/SPEECH.DAT st/prg.ld tosim/; cd tosim; [ -n "$NOSAY" ] && : > SPEECH.DAT
m68k-linux-gnu-as -m68000 $WDEF -o w.o wrap.s && python3 - <<'EOF'
import subprocess,struct
subprocess.run('m68k-linux-gnu-ld -Ttext 0x1100 -e 0 -T prg.ld --defsym BASE=0x1100 -o w.elf w.o 2>/dev/null; m68k-linux-gnu-objcopy -O binary -j .text w.elf w.bin; m68k-linux-gnu-nm w.elf|sort > w.sym; m68k-linux-gnu-ld -Ttext 0 -e 0 -T prg.ld --defsym BASE=0 -o m0.elf ../st/m.o 2>/dev/null; m68k-linux-gnu-nm m0.elf | sort > g.sym',shell=True)
b=open('w.bin','rb').read();b+=b'\0'*(len(b)&1);open('W.PRG','wb').write(struct.pack('>HIIIIIIH',0x601a,len(b),0,0,0,0,0,1)+b)
W={l.split()[2]:int(l.split()[0],16) for l in open('w.sym')};G={l.split()[2]:int(l.split()[0],16) for l in open('g.sym') if len(l.split())==3}
base=((W['PEND0']+255)&~255)+0x100
open('syms.py','w').write('W=%r\nG=%r\nbase=%d\n'%(W,{k:v for k,v in G.items() if k[0] not in 'LXVEJ' or k in('LASTF','LEVPTR')},base))
EOF
