from audit import *
F=lambda s,b=1:ImageFont.truetype('/usr/share/fonts/truetype/dejavu/DejaVuSans%s.ttf'%('-Bold' if b else ''),s)
IT=[('Tunnel lamp',1,1,'1, 2, 4, 5'),('Blue marker post',1,3,'1-5'),('Leafy tree',1,4,'1'),('Leafy bush',1,5,'1'),('Street lamp, single arm',1,6,'1, 5'),('Telegraph pole',1,7,'1, 3, 5'),('Sign, bend left',1,8,'1, 4'),('Sign, bend right',1,9,'1, 4'),('Rock column',2,4,'2, 5'),('Tall palm',2,5,'2'),('Low palm',2,6,'2'),('Street lamp, double arm',2,7,'2, 4'),('Overhead gantry',3,2,'3, 5'),('Tower block',3,4,'3'),('Brick pillar',4,4,'4'),('Rock pile',4,6,'4'),('Cactus',5,4,'5')]
B=(1,3,5,7,9,13)
def car(m,ds,b):
    k=min(b-1,10)//2;px={};d=ds+5*k;put(px,m,d,0,0,None);return px
rows=[]
for n,(nm,L,ty,st) in enumerate(IT,1):
    m=ram(L-1);W=lambda a:m[a]|m[a+1]<<8;t=W(0x5bce)+7*ty;D,H=W(t),W(t+2);pics=[]
    for b in B:
        px=obj(m,D,H,b)[0]
        if n==14:px={k:p for k,p in px.items() if k[1]<max(y for _,y in px)-(4 if b<3 else -1)}
        if n==13:
            q=dict(px);w0=max(x for x,_ in px)+1;lo=min(x for x,_ in px);g=int(48*(w0-lo)/16)
            pd=W(0x5bd4)+7*ty;DD=W(pd);l=m[DD+1]|m[DD+2]<<8;de=l+2;kk=min(b-1,9);h=m[de+3*kk+0x14];src=m[de+3*kk+0x15]|m[de+3*kk+0x16]<<8;val=m[0xfe00+b];y0=val+val//2-0
            for (x,y),p in list(px.items()):q[(2*w0+g-1-x,y)]=p
            for r in range(h):
                a,c=P(m[src+h-1-r] if 0 else m[src+r])
                for x in range(w0,w0+g):
                    if (a,c)[x&1]:q[(x,y0+r-h if 0 else max(y for _,y in px)-h+1+r)]=(a,c)[x&1]
            px=q
        pics.append(img(px,2))
    rows.append((str(n),nm,'Stage '+st if len(st)==1 else 'Stages '+st,pics))
for c,(nm,L,ds,st) in zip('ABC',(('Barrels',1,0x56a1,'1-5'),('Loose bush',1,0x6ded,'1, 3'),('Boulder',4,0x7450,'4'))):
    m=ram(L-1);rows.append((c,nm,'Stage'+('s ' if len(st)>1 else ' ')+st,[img(car(m,ds,b),2) for b in B]))
WID=1500;hs=[max(max(p[2]*2 for p in r[3])+44,86) for r in rows];o=Image.new('RGB',(WID,sum(hs)+70),(236,236,240));d=ImageDraw.Draw(o);y=46
d.text((16,12),'Chase H.Q. CPC: unique roadside items. Shown at 2x, sizes in STE pixels, nearest to farthest.',fill=(20,20,30),font=F(18))
for i,(n,nm,st,p) in enumerate(rows):
    if n=='A':d.text((16,y),'In the road, not at the side',fill=(20,20,30),font=F(18));y+=26
    if i%2==0:d.rectangle((0,y,WID,y+hs[i]),fill=(222,224,232))
    d.text((16,y+10),n,fill=(170,20,20),font=F(34));d.text((80,y+12),nm,fill=(20,20,30),font=F(17));d.text((80,y+36),st,fill=(80,80,90),font=F(14,0));x=330;last=None
    for im,w,h in p:
        if x+im.width>WID-6:break
        o.paste(im,(x,y+hs[i]-26-im.height),im);d.text((x,y+hs[i]-21),'%dx%d'%(w,h),fill=(60,60,70),font=F(12,0));x+=max(im.width,56)+16
    y+=hs[i]
o.crop((0,0,WID,y)).save('roadside-items.png');print(o.size)
