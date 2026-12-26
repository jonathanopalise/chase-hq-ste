import math
def ym(f):
    d=open(f,'rb').read();assert d[:12]==b'YM6!LeOnArD!'
    n=int.from_bytes(d[12:16],'big');assert int.from_bytes(d[16:20],'big')&1;assert not int.from_bytes(d[20:22],'big')
    ck=int.from_bytes(d[22:26],'big');hz=int.from_bytes(d[26:28],'big');lp=int.from_bytes(d[28:32],'big');p=34+int.from_bytes(d[32:34],'big');s=[]
    for _ in range(3):e=d.index(b'\0',p);s.append(d[p:e].decode('latin1'));p=e+1
    return dict(n=n,clock=ck,hz=hz,loop=lp,text=s,R=[d[p+i*n:p+i*n+n] for i in range(16)])
NN='C C# D D# E F F# G G# A A# B'.split()
def note(per,ck=2000000):
    if per<1:return '---'
    m=round(69+12*math.log2(ck/16/per/440));return NN[m%12]+str(m//12-1)
