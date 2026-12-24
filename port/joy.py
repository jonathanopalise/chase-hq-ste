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
# English only: the French texts are blanked (file, from, up to and including the first of its characters that ends this many strings)
def wipe(d,a,n,first):
    b=a;k=0
    while k<n:k+=d[b]>>7;b+=1
    t=bytes(c&127 for c in d[a:b]);assert t.find(first)>=0 and t.find(first)<8,(hex(a),t)
    d[a:b]=bytes(b-a);return b-a
s=bytearray(open('snapste.bin','rb').read());l=bytearray(open('levelste.bin','rb').read());n=0
n+=wipe(s,0x1b0b,sum(c>>7 for c in s[0x1b0b:0x1db4]),b'ICI NANCY')     # radio
n+=wipe(s,0x11ff,1,b'C:EN VUE')+wipe(s,0x123d,1,b'J:OK! GARES')        # sighting, pull over
i=bytes(c&127 for c in s[:0x900]).find(b'F1-ENGLISH');assert s[i-4:i]==bytes([0x28,1,0xc9,0x3c]) and s[0x785:0x789]==bytes([8,1,0x4c,0x3c])
n+=wipe(s,i,1,b'F1-ENGLISH');s[i-4:i]=bytes(4);s[0x785]=0x28           # the title's language line: the one above is the last now
w=lambda d,o,a:d[a-o]|d[a-o+1]<<8
def level(d,o):
    r=wipe(d,w(d,o,0x5be2)-o,w3(d,o),b'VOUS ETES')                     # arrest
    a=0x5c10-o
    while d[a]!=0xfe:                                                   # briefing: pairs of pointers, English and French
        p=(d[a+2]|d[a+3]<<8);a+=4
        if p>0x5000:r+=wipe(d,p-o,1,bytes(c&127 for c in d[p-o:p-o+4]))
    return r
def w3(d,o):
    # strings in the arrest text: entries of (kind, place, text), several of them, up to a kind of 0
    a=w(d,o,0x5be2)-o;t=bytes(c&127 for c in d[a:a+90]);last=max(t.find(x)+len(x) for x in(b'PREMEDITATION',b'MAIN ARMEE',b'DE DROGUE',b'DE KIDNAPPING.',b"D'ESPIONNAGE") if x in t)
    return sum(c>>7 for c in d[a:a+last])
n+=level(s,0)
for k in range(5):b=l[k*8192:k*8192+8192];n+=level(b,0x59ab);l[k*8192:k*8192+8192]=b
i=bytes(c&127 for c in l).find(b'JE VOUDRAIS');e=bytes(c&127 for c in l).find(b'LONGTEMPS')
n+=wipe(l,i,sum(c>>7 for c in l[i:e+9]),b'JE VOUDRAIS')                # the end
for d in(s,l):
    t=bytes(c&127 for c in d)
    for x in(b'FRANCAIS',b'VOUS',b'URGENCE',b'VEHICULE',b'NANCY DU',b'HEROISME',b'SOUPCA',b'VOITURE'):assert x not in t,x
open('snapste.bin','wb').write(s);open('levelste.bin','wb').write(l);print('French texts removed:',n,'bytes')
