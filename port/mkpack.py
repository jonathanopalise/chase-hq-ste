# mkpack.py: packs the program, and the speech samples if there are any (smp/say/*.wav), for the disk
#   python3 mkpack.py st/CHASEHQ.PRG dist      ->  dist/CHASEHQ.PRG (unpacks itself), dist/SPEECH.DAT
import sys,os,struct,zlib,subprocess,wave,glob
import numpy as np
RATE=8021247/640      # the STE's 12.5 kHz
LB=[3,4,5,6,7,8,9,10,11,13,15,17,19,23,27,31,35,43,51,59,67,83,99,115,131,163,195,227,258]
LX=[0]*8+[1]*4+[2]*4+[3]*4+[4]*4+[5]*4+[0]
DX=[0,0,0,0]+[k//2 for k in range(2,28)]
def check(z,want):
    """goes through the packed data as inflate.s does: finds unpacked blocks (not supported there) and how much room
    unpacking in place needs behind the end of the result"""
    p=0;out=0;gap=0;bits=int.from_bytes(z,'little');N=len(z)*8;B=1<<16
    w=[int.from_bytes(z[i:i+4],'little') for i in range(len(z))]+[0]*4
    def get(n):
        nonlocal p
        v=(w[p>>3]>>(p&7))&((1<<n)-1);p+=n;return v
    def tab(L):
        t={};c=0
        for n in range(1,16):
            for s,l in enumerate(L):
                if l==n:t[(n,int(format(c,'0%db'%n)[::-1],2))]=s;c+=1
            c<<=1
        m=[None]*32768
        for (n,c),s in t.items():
            for k in range(c,32768,1<<n):m[k]=(n,s)
        return m
    def sym(m):
        nonlocal p
        n,s=m[(w[p>>3]>>(p&7))&32767];p+=n;return s
    while 1:
        last=get(1);t=get(2)
        if t==0:return None
        if t==1:L=[8]*144+[9]*112+[7]*24+[8]*8;D=[5]*30
        else:
            a=get(5)+257;b=get(5)+1;c=get(4)+4;C=[0]*19
            for i in range(c):C[[16,17,18,0,8,7,9,6,10,5,11,4,12,3,13,2,14,1,15][i]]=get(3)
            m=tab(C);L=[]
            while len(L)<a+b:
                s=sym(m)
                if s<16:L.append(s)
                elif s==16:L+=[L[-1]]*(3+get(2))
                elif s==17:L+=[0]*(3+get(3))
                else:L+=[0]*(11+get(7))
            D=L[a:];L=L[:a]
        ml=tab(L);md=tab(D)
        while 1:
            s=sym(ml)
            if s<256:out+=1
            elif s==256:break
            else:
                out+=LB[s-257]+get(LX[s-257]);s=sym(md);get(DX[s])
            gap=max(gap,out-(p>>3))      # what has been written may not catch up with what is still to be read
        if last:break
    assert out==want,(out,want)
    return max(0,gap-(want-len(z)))
def pack(d):
    best=None
    for st in(zlib.Z_DEFAULT_STRATEGY,zlib.Z_FILTERED,zlib.Z_HUFFMAN_ONLY):
        for ml in(7,8,9):
            c=zlib.compressobj(9,zlib.DEFLATED,-15,ml,st);z=c.compress(d)+c.flush()
            if best is None or len(z)<len(best[0]):
                r=check(z,len(d))
                if r is not None:best=(z,r)
    assert best;z,r=best;z+=b'\0'*(-len(z)%4);return z,(r+64+3)&~3
def program(src,out):
    d=open(src,'rb').read();h,t,da,bss,_,_,_,_=struct.unpack('>HIIIIIIH',d[:28]);assert da==0
    body=d[28:];body+=b'\0'*(-len(body)%4);z,room=pack(body)
    here=os.path.dirname(os.path.abspath(__file__))
    for k in range(2):
        a=['m68k-linux-gnu-as','-m68000','-I','st','--defsym','ZLEN=%d'%len(z),'--defsym','ULEN=%d'%len(body),'--defsym','ROOM=%d'%room,'--defsym','TLEN=%d'%t,'--defsym','BLEN=%d'%bss,'-o','/tmp/unp.o','st/unp.s']
        subprocess.run(a,check=True,cwd=here)
    subprocess.run('m68k-linux-gnu-ld -Ttext 0 -e 0 -o /tmp/unp.elf /tmp/unp.o 2>/dev/null; m68k-linux-gnu-objcopy -O binary -j .text /tmp/unp.elf /tmp/unp.bin',shell=True,check=True)
    s=open('/tmp/unp.bin','rb').read();s+=b'\0'*(-len(s)%4);f=s+z+b'\0\0\0\0'      # (an empty relocation table: the unpacker needs none)
    need=max(t+bss,len(body)+room+len(s)+8192)
    open(out,'wb').write(struct.pack('>HIIIIIIH',0x601a,len(f)-4,0,need-len(f)+4,0,0,0,0)+f)
    print('program %d -> %d (%.0f%%), needs %d of memory'%(len(d),28+len(f),100*(28+len(f))/len(d),need))
def samples(names,out):
    D=[];A=[]
    for n in names:
        w=wave.open(n);assert w.getnchannels()==1 and w.getsampwidth()==2
        x=np.frombuffer(w.readframes(w.getnframes()),'<i2').astype(float)
        k=w.getframerate()/RATE;m=int(len(x)/k)//2*2
        # low-pass, so that nothing above half the new rate folds back; then read off at the new rate
        t=np.arange(-32,33);fc=.92/k;f=np.sinc(t*fc)*np.hamming(65)
        x=np.convolve(x,f/f.sum(),'same');y=np.interp(np.arange(m)*k,np.arange(len(x)),x)
        y=np.clip(np.round(y/256),-127,127).astype(int)
        e=np.minimum(1,np.minimum(np.arange(m),np.arange(m)[::-1])/40);y=np.round(y*e).astype(int)    # ends at silence: no clicks
        D.append(m);A.append(y)
    y=np.concatenate(A);dl=np.diff(y,prepend=0).astype(np.int8).tobytes();dl+=b'\0'*(-len(dl)%4)
    z,room=pack(dl);o=0;t=b''
    for m in D:t+=struct.pack('>II',o,m);o+=m
    # file: 'SAY1', samples, bytes unpacked, bytes packed, space needed, then per sample start and length, then the packed data
    open(out,'wb').write(b'SAY1'+struct.pack('>IIII',len(D),len(dl),len(z),len(dl)+room)+t+z)
    print('speech: %d samples, %.1f s, %d -> %d (%.0f%%), space %d'%(len(D),o/RATE,len(dl),20+len(t)+len(z),100*len(z)/len(dl),len(dl)+room))
SAY='F009 F013 F014 F015 F017 F018 F019 F020 F021 F022 F023 F025 F027 F029 F030 F032 F038 F039 F040 F041 F042 F043 F044 F046 F048 V010 V011 V012 V019'.split()   # order as in say.s
if __name__=='__main__':
    src,o=sys.argv[1:3];program(src,o+'/CHASEHQ.PRG');n=['smp/say/%s.wav'%s for s in SAY];f=o+'/SPEECH.DAT'
    if os.path.exists(f):os.remove(f)
    if all(map(os.path.exists,n)):samples(n,f)
    else:print('no speech samples: captions only')
