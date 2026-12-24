import re,sys,os
sys.path.insert(0,'..')
from mkpack import SAY
ram=open('init.bin','rb').read();b={int(l.split()[0],16):l.split()[2] for l in open('t.sym') if len(l.split())==3}
t={l.split()[2]:int(l.split()[0],16) for l in open('t.sym') if len(l.split())==3}
d=open('m.bin','rb').read() if os.path.exists('m.bin') else b''
e=open('t.elf','rb').read()
import subprocess;subprocess.run('m68k-linux-gnu-objcopy -O binary -j .text t.elf x.bin',shell=True);x=open('x.bin','rb').read()
L=open('h.log').read();out=[]
for m in re.finditer(r'\(bin\), #(\d+) \(dec\).*?A1 (\w+)',L,re.S):
    v=int(m[1]);a=int(m[2],16);n=x[a-0x1100]<<8|x[a-0x10ff];out.append((v,SAY[n-1] if n else '-'))
print(len(out),' '.join('%d:%s'%o for o in out))

import wave,numpy as np
w=wave.open('o.wav');r=w.getframerate();c=w.getnchannels();X=np.frombuffer(w.readframes(w.getnframes()),'<i2').reshape(-1,c)[:,0].astype(float)
B=open('../say.bin','rb').read();good=0;R=8021247/640
for v,n in out:
    if n=='-':continue
    i=SAY.index(n);o,m=struct.unpack('>II',B[8*i:8*i+8]) if 0 else (int.from_bytes(B[8*i:8*i+4],'big'),int.from_bytes(B[8*i+4:8*i+8],'big'))
    s=np.frombuffer(B[320+o:320+o+m],np.int8).astype(float);q=np.interp(np.arange(int(m*r/R)-2)*R/r,np.arange(m),s)
    a=max(0,int((v/50.05-.7)*r));g=X[a:a+len(q)+int(1.2*r)];k=1<<int(np.ceil(np.log2(len(g)+len(q))))
    cc=np.fft.irfft(np.fft.rfft(g,k)*np.conj(np.fft.rfft(q,k)),k)[:max(1,len(g)-len(q))];j=int(np.argmax(np.abs(cc)))
    z=g[j:j+len(q)];q=q[:len(z)];co=np.corrcoef(z,q)[0,1] if len(z)>100 else 0;print('%d %s match %.2f at %+.2fs'%(v,n,co,(a+j)/r-v/50.05),end=' | ')
