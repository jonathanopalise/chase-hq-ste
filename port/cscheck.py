# cscheck.py dir vbl: runs every piece of code cspr.s wrote through a small model of the blitter, against the pictures
import sys,struct
d,v=sys.argv[1],sys.argv[2];sy={l.split()[2]:int(l.split()[0],16) for l in open(d+'/t.sym') if len(l.split())==3}
r=open(d+'/r%s.bin'%v,'rb').read();W=lambda a:r[a]<<8|r[a+1];L=lambda a:W(a)<<16|W(a+2);S=lambda x:x-65536 if x>32767 else x
T=L(sy['CSTAB']);N=sum(1 for _ in iter(int,1)) if 0 else 0;lst=sy['ACSL'];pics=[];n=1
while L(lst):pics.append((n,L(lst)));n+=1;lst+=4
ncar=(sy['CARIMG'] and 0) or None;cn=n;a=sy['CARP']
while L(a) and len(pics)-cn+1<40 and 0<W(L(a))<200 and a<sy['CARP']+4*40:pics.append((cn+(a-sy['CARP'])//4,L(a)));a+=4
bad=tot=0;cyc=0;first=None
for id_,p in pics:
    w,h=W(p),W(p+2);g=(w+15)//16;st=g*10;src=p+6
    for s in range(16):
        code=L(T+id_*64+s*4)
        if not code:continue
        tot+=1;scr={};a0=src+2;a1=0;em=[None]*3;xc=dyi=syi=d1=0;pc=code;err=None;dm=None
        while 1:
            o=W(pc)
            if o==0x4e75:break
            if o==0x31fc:
                q=W(pc+4)
                if q==0x8a36:xc=W(pc+2)
                elif q==0x8a30:dyi=S(W(pc+2))
                elif q==0x8a22:syi=S(W(pc+2))
                else:err='reg';break
                pc+=6
            elif o==0x323c:d1=W(pc+2);pc+=4
            elif o==0x41e8:a0+=S(W(pc+2));pc+=4
            elif o==0x43e9:a1+=S(W(pc+2));pc+=4
            elif o==0x34bc:em[0]=W(pc+2);pc+=4
            elif o==0x24bc:em[0]=W(pc+2);em[1]=W(pc+4);pc+=6
            elif o==0x357c:em[W(pc+4)//2]=W(pc+2);pc+=6
            elif o==0x3c3c:cnt=W(pc+2);pc+=4;top=pc
            elif o==0x51ce:
                if pc+2+S(W(pc+2))!=top:err='dbra';break
                cnt-=1;pc=top if cnt>=0 else pc+4
            elif o==0x2688 and W(pc+2)==0x2889 and L(pc+4)==0x3a803c81:
                sa,da=a0,a1;sk=d1&15;fx=d1>>7&1;nf=d1>>6&1
                for pl in range(4):
                    buf=0
                    if fx:buf=W(sa);sa+=10
                    for x in range(xc):
                        last=x==xc-1
                        buf=(buf<<16)&0xffffffff
                        if not(last and nf):
                            buf|=W(sa)
                            sa+=syi if last else 10
                        else:sa+=syi-10 if xc>1 or fx else syi       # the step after the word before was the last one's
                        val=(buf>>sk)&0xffff;m=em[0] if x==0 else em[2] if last else em[1]
                        scr[da]=(scr.get(da,(0,0))[0]&~m|val&m,scr.get(da,(0,0))[1]|m);da+=dyi if last else 8
                pc+=8
            elif o==0xd0c3:a0+=st;pc+=2
            elif o==0xd2c2:a1+=160;pc+=2
            else:err='op %x'%o;break
        if not err:
            for y in range(h):
                for x in range(g+1):
                    pr=[0]*5
                    for k in range(5):
                        hi=W(src+y*st+(x-1)*10+2*k) if x else (0xffff if k==0 else 0);lo=W(src+y*st+x*10+2*k) if x<g else (0xffff if k==0 else 0)
                        pr[k]=((hi<<16|lo)>>s)&0xffff
                    sol=~pr[0]&0xffff
                    for k in range(4):
                        c,m=scr.pop(y*160+x*8+2*k,(0,0))
                        if m!=sol or c&m!=pr[1+k]&sol:err=err or 'line %d word %d plane %d mask %04x is %04x'%(y,x,k,sol,m)
            if scr:err=err or 'more'
        if err:
            bad+=1
            if bad<12:print('picture',id_,'%dx%d'%(w,h),'shift',s,err)
print('pieces of code',tot,'wrong',bad)
