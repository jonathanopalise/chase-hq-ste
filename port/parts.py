from PIL import Image,ImageDraw
snap=bytearray(open('snap.bin','rb').read()[:65536]);lev=open('levels.bin','rb').read()
P=lambda v:((v>>7&1)|(v>>3&1)<<1|(v>>5&1)<<2|(v>>1&1)<<3,(v>>6&1)|(v>>2&1)<<1|(v>>4&1)<<2|(v&1)<<3)
PAL=[(90,0,90),(0,0,0),(255,255,255),(136,255,136),(0,0,136),(0,0,255),(255,136,0),(255,255,0),(0,136,0),(136,255,0),(136,0,255),(255,136,136),(0,255,255),(136,136,0),(136,0,0),(136,136,136)]
o=Image.new('RGB',(1500,1500),(60,60,60));dr=ImageDraw.Draw(o);X=Y=4;rowh=0
for L in range(5):
    m=bytearray(snap);m[0x59ab:0x79ab]=lev[L*8192:L*8192+8192];w=lambda a:m[a]|m[a+1]<<8;seen=set()
    for tab in(0x5bce,0x5bd4):
        t=w(tab)
        for ty in range(1,16):
            e=t+7*ty;data=w(e);h=w(e+2)
            if h not in(0x25d9,0x25d4) or data in seen:continue
            seen.add(data)
            for k in(1,2):
                hl=data;c=0;s=[]
                for _ in range(8):
                    n=m[hl]
                    if n==1:break
                    ptr=w(hl+1);hl+=3
                    d=w(ptr)+m[ptr+2*k+1]-2;W,F,H,A=m[d],m[d+1],m[d+2],w(d+3);s.append((n,hex(d),W,F,H,hex(A)))
                    if W>40 or H>130:continue
                    if X+W*8+6>1500:X=4;Y+=rowh+14;rowh=0
                    for y in range(H):
                        for x in range(W):
                            for q,p in enumerate(P(m[(A+(H-1-y)*W+x)&65535])):dr.rectangle((X+x*8+q*4,Y+12+y*2,X+x*8+q*4+3,Y+13+y*2),fill=PAL[p])
                    dr.text((X,Y),'%d:%x'%(L+1,d),fill=(255,255,255));X+=max(W*8,48)+6;rowh=max(rowh,H*2)
                print(L+1,ty,'k',k,s)
o.save('parts.png')
