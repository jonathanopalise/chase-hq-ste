# the emulator writes 8 bytes at $17ff8 before a test build starts: what should be there, as a debugger command
import subprocess
subprocess.run('m68k-linux-gnu-objcopy -O binary -j .text t.elf t.bin',shell=True);b=open('t.bin','rb').read()[0x17ff8-0x1100:][:8];print('w b $17ff8 '+' '.join('$%02x'%x for x in b))
