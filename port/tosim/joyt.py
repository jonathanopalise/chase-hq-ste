import subprocess,os,sys,time
from syms import *
EV=[e.split(':') for e in sys.argv[1].split()];shots=sys.argv[2].split()
src=open('key.py').read().split("r=subprocess.run")[0];sys.argv=['x','quit','',' '.join(shots)];exec(src)
env['SDL_VIDEODRIVER']='x11';env['DISPLAY']=':77'
X=subprocess.Popen(['Xvfb',':77','-screen','0','1024x768x24'],stderr=subprocess.DEVNULL);time.sleep(1)
p=subprocess.Popen(['timeout','100','hatari','--tos','none','--machine','ste','--memsize','2','--sound','25033','--confirm-quit','off','--joy1','keys','--joy0','none','--window',*(os.environ.get('TRC','').split()),'--parse','dbg.ini','W.PRG'],env=env,stdin=subprocess.DEVNULL,stdout=open('h.log','w'),stderr=subprocess.STDOUT)
t0=time.time();xd=lambda *a:subprocess.run(['xdotool',*a],env=env,capture_output=True,text=True)
time.sleep(1.5);w=xd('search','--name','atari').stdout.split();print('win',w);[xd('windowfocus',i) for i in w[-1:]]
for t,k,a in EV:
    d=float(t)-(time.time()-t0)
    if d>0:time.sleep(d)
    if a=='down':xd('mousemove','300','200');[(xd('windowfocus',i)) for i in xd('search','--name','atari').stdout.split()[-1:]]
    xd('key'+a,k)
p.wait();X.terminate();print('rc',p.returncode)
