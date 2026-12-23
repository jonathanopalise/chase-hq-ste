# joystick build: on-screen prompts (same length, last-character flag preserved)
P=[(b'PRESS GEAR TO PLAY',b'PRESS FIRE TO PLAY'),(b'ESC TO REDEFINE KEYS',b'HOLD FIRE FOR TURBO.'),(b'PUSH GEAR BUTTON',b'PUSH FIRE BUTTON'),(b'PRESS GEAR TO CONTINUE',b'PRESS FIRE TO CONTINUE')]
import os
if os.path.exists('art/foes.png'):P.append((b'BLUE BRITISH SPORTS CAR.. OVER',b'WHITE BRITISH SPORTS CAR. OVER'))       # the drawn one is white
for f,o in(('snap.bin','snapste.bin'),('levels.bin','levelste.bin')):
    d=bytearray(open(f,'rb').read()[:65536]);s=bytes(c&127 for c in d)
    for a,b in P:
        assert len(a)==len(b);i=s.find(a)
        while i>=0:
            for k in range(len(a)):d[i+k]=d[i+k]&128|b[k]
            print(o,hex(i),b);i=s.find(a,i+1)
    open(o,'wb').write(d)

# stage 3: the biggest tower's roof was never drawn (its pointer lands in a table; the CPC's dashboard always hid it)
def B(a,b):
    v=0
    for p,q in((a,(7,3,5,1)),(b,(6,2,4,0))):
        for k in range(4):v|=(p>>k&1)<<q[k]
    return v
d=bytearray(open('levelste.bin','rb').read());o=lambda a:2*8192+a-0x59ab
rows=['f'+'d'+'f'*28+'d1','f'+'d'*30+'1','1'*32,'0000'+'1'*24+'0000'] # bottom row first
new=bytes(B(int(r[i],16),int(r[i+1],16)) for r in rows for i in range(0,32,2));assert len(new)==64
A=0x791b;assert not any(d[o(A):o(A)+64]) and d[o(0x6bd6):o(0x6bd6)+5]==bytes([16,0,5,0x9f,0x6b])
d[o(A):o(A)+64]=new;d[o(0x6bd8):o(0x6bd8)+3]=bytes([4,A&255,A>>8]);open('levelste.bin','wb').write(d);print('roof patched')
# the faces on the radio are not used any more
for f,L in(('snapste.bin',(0xd600,0xde00)),('levelste.bin',(1*8192+0x6e0e-0x59ab,3*8192+0x6d4a-0x59ab))):
    d=bytearray(open(f,'rb').read())
    for a in L:d[a:a+320]=bytes(320)
    open(f,'wb').write(d)
print('faces removed')
