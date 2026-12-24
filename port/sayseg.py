# how well each piece of a sample is found in the recorded sound (run in say_t after saytest.sh)
import sys,wave,numpy as np
sys.path.insert(0,'..');from mkpack import SAY
w=wave.open('o.wav');r=w.getframerate();X=np.frombuffer(w.readframes(w.getnframes()),'<i2').reshape(-1,w.getnchannels())[:,0].astype(float);B=open('../say.bin','rb').read();R=8021247/640
hp=lambda x:np.diff(x)-0
for a in sys.argv[1:]:
    v,n=a.split(':');i=SAY.index(n);o=int.from_bytes(B[8*i:8*i+4],'big');m=int.from_bytes(B[8*i+4:8*i+8],'big');s=np.frombuffer(B[320+o:320+o+m],np.int8).astype(float)
    q=np.interp(np.arange(int(m*r/R)-2)*R/r,np.arange(m),s);t0=int((int(v)/50.05-.22)*r);L=[]
    for k in range(0,len(q)-5000,5000):
        p=hp(q[k:k+5000]);g=hp(X[t0+k-1500:t0+k+6500]);c=np.correlate(g,p,'valid');j=int(np.argmax(abs(c)));z=g[j:j+len(p)];L.append('%.2f@%d'%(np.corrcoef(z,p)[0,1],j-1500))
    print(a,' '.join(L))
