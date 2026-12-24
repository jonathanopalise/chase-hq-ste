# checks the unpacked program and samples in the simulated machine, and times it
import subprocess,struct,os,re
from syms import *
g=lambda n:base+G[n]
env=dict(os.environ,SDL_VIDEODRIVER='dummy',SDL_AUDIODRIVER='dummy',HOME=os.getcwd())
open('sr.ini','w').write('r sr=$2700\n')
open('a.ini','w').write('savebin u.bin $%x $%x\ne CycleCounter\n'%(base,G['BSSEND']))
open('b.ini','w').write('savebin v.bin $200002 $a0000\nm $%x 4\nm $%x 336\ne CycleCounter\nquit 0\n'%(g('SPLD'),g('SPTAB')))
open('c.ini','w').write('e CycleCounter\n')
open('l.ini','w').write('b pc = $%x :once :trace :file sr.ini\nb pc = $%x :once :trace :file c.ini\nb pc = $%x :once :trace :file a.ini\nb pc = $%x :once :trace :file c.ini\nb pc = $%x :once :trace :file b.ini\n'%(W['start'],base,g('SAYLD'),g('INFLATE'),g('ISSTE')+4))
subprocess.run(['timeout','100','hatari','--tos','none','--machine','ste','--memsize','4','--sound','off','--fast-forward','on','--frameskips','50','--confirm-quit','off','--joy1','none','--parse','l.ini','W.PRG'],env=env,stdin=subprocess.DEVNULL,stdout=open('l.log','w'),stderr=subprocess.STDOUT)
u=open('u.bin','rb').read();d=open('../st/CHASEHQ.PRG','rb').read();n=struct.unpack('>I',d[2:6])[0];t=bytearray(d[28:28+n]);r=d[28+n:];o=struct.unpack('>I',r[:4])[0];i=4
while 1:
    v=struct.unpack('>I',t[o:o+4])[0]+base;t[o:o+4]=struct.pack('>I',v)
    while r[i]==1:o+=254;i+=1
    if r[i]==0:break
    o+=r[i];i+=1
bad=[k for k in range(n) if u[k]!=t[k]];print('program: bytes wrong',len(bad),[hex(x) for x in bad[:5]])
import zlib,numpy as np
f=open('SPEECH.DAT','rb').read();k,un,pk,sp=struct.unpack('>IIII',f[4:20]);y=np.cumsum(np.frombuffer(zlib.decompress(f[20+8*k:],-15),np.int8).astype(np.int64)).astype(np.int8).tobytes()
v=open('v.bin','rb').read();print('speech: same',v[:un]==y,un)
print([l for l in open('l.log').read().splitlines() if re.search('=|^[0-9a-fA-F]{8}:',l) and 'CPU=' not in l and 'b pc' not in l][:12])
