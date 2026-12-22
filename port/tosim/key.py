# run W.PRG in Hatari with scripted key events. usage: key.py name "vbl:action ..." shots
import subprocess,os,sys,time
from syms import *
name,evs,shots=sys.argv[1],sys.argv[2].split(),sys.argv[3].split()
env=dict(os.environ,SDL_VIDEODRIVER='dummy',SDL_AUDIODRIVER='dummy',HOME=os.getcwd())
g=lambda n:base+G[n]
open('sr.ini','w').write('r sr=$2700\n')
d='b pc = $%x :once :trace :file sr.ini\nb pc = $%x :once :trace :file fin.ini\nb pc = $%x :once :file bad.ini\nb pc = $%x :once :file bad.ini\n'%(W['start'],W['FIN2'],W['BADEX'],g('TRAP'))
open('fin.ini','w').write('r\nm $%x 2\nm $ff8240 32\nm $70 4\nm $118 4\nm $fffffa07 16\nquit 0\n'%W['CALLS']);open('bad.ini','w').write('r\nm $%x 8\nquit 1\n'%g('TRAPINF'))
for v in shots:
    open('s%s.ini'%v,'w').write('savebin r%s.bin 0 $1c0000\nm $ff8200 16\nm $ff8240 32\nm $%x 4\nm $ff8900 34\nm $%x 12\n'%(v,g('FLIPS'),g('KMAT')))
    d+='b VBL = %s :once :trace :file s%s.ini\n'%(v,v)
open('s%s.ini'%shots[-1],'a').write('' if name=='quit' else 'quit 0\n')
# key events: patch via debugger-triggered shell is slow; use event commands inside debugger files
for k,e in enumerate(evs):
    v,act=e.split(':',1);open('e%d.ini'%k,'w').write(act.replace('+',' ')+'\n');d+='b VBL = %s :once :trace :file e%d.ini\n'%(v,k)
open('dbg.ini','w').write(d)
r=subprocess.run(['timeout','100','hatari','--tos','none','--machine','ste','--memsize','2','--sound','off','--fast-forward','on','--frameskips','50','--confirm-quit','off','--joy1','none','--parse','dbg.ini','W.PRG'],env=env,stdin=subprocess.DEVNULL,stdout=open('h.log','w'),stderr=subprocess.STDOUT);print('rc',r.returncode)
