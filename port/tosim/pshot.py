import re,sys
from PIL import Image
h=open('h.log').read()
for b in h.split("Reading debugger commands from ")[1:]:
    m=re.match(r"'s(\d+).ini'",b)
    if not m:continue
    v=m[1];ls=[l for l in b.splitlines() if re.match(r'^[0-9A-Fa-f]{8}:',l)]
    by=lambda l:[int(x,16) for x in l[10:].split()[:16]]
    r=by(ls[0]);sb=r[1]<<16|r[3]<<8|r[13];p=by(ls[1])+by(ls[2]);pal=[]
    for i in range(16):
        w=p[2*i]<<8|p[2*i+1];f=lambda n:(((n&7)<<1)|(n>>3))*17;pal.append((f(w>>8&15),f(w>>4&15),f(w&15)))
    ram=open('r%s.bin'%v,'rb').read()+b'\0'*2000000;im=Image.new('RGB',(320,200));px=im.load()
    for y in range(200):
        for g in range(20):
            o=sb+y*160+g*8;w=[ram[o+2*k]<<8|ram[o+2*k+1] for k in range(4)]
            for x in range(16):px[g*16+x,y]=pal[sum(((w[k]>>(15-x))&1)<<k for k in range(4))]
    im.save('v%s.png'%v);print(v,'flips',by(ls[3])[:4],'snd',ls[4][10:58],'kmat',ls[7][10:46])
