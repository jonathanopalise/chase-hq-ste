# cscheck.py dir vbl: runs every piece of code cspr.s wrote, on every picture, through a small model of the blitter
import sys
d,v=sys.argv[1],sys.argv[2];sy={l.split()[2]:int(l.split()[0],16) for l in open(d+'/t.sym') if len(l.split())==3}
r=open(d+'/r%s.bin'%v,'rb').read();W=lambda a:r[a]<<8|r[a+1];L=lambda a:W(a)<<16|W(a+2);S=lambda x:x-65536 if x>32767 else x
pics=[];a=sy['ACSL'];n=0
while L(a):
    while L(a):pics.append(L(a));a+=4
    a+=4;n+=1
nart=len(pics);T=L(sy['CSTAB']);U=L(sy['CSUSED'])
for i in range((T-L(sy['CSCT']))//4):pics.append(L(sy['CARP']+4*i))
CV={0x323c:0,0x363c:1,0x383c:2,0x3a3c:3};GO={0x3c81:0,0x3c83:1,0x3c84:2,0x3c85:3}
bad=tot=none=0;cyc=0
for p in pics:
    w,h=W(p),W(p+2);g=(w+15)//16;st=g*10;src=p+6;tab,stm=L(p-8),L(p-4)
    if not stm:none+=1;continue
    if not T<=tab<U or not T<=stm<U:print('bad address',hex(p));bad+=1;continue
    sol0=[[~W(src+y*st+x*10)&0xffff for x in range(g)] for y in range(h)];size=sum(8*(max(k)-min(k)+1) for k in ([x for x,q in enumerate(q0) if q] for q0 in sol0) if k)
    if stm>>16!=(stm+max(size,1)-1)>>16:print('copy crosses 64K',hex(stm));bad+=1
    for s in range(16):
        pc=L(tab+4*s);tot+=1;scr={};sa=stm;da=0;em=[None]*3;xc=dyi=None;syi=2;cr=[None]*4;err=None;armed=False
        while 1:
            o=W(pc);i=W(pc+2)
            if o==0x4e75:break
            if o==0x31fc:
                q=W(pc+4);pc+=6
                if q==0x8a36:xc=i
                elif q==0x8a30:dyi=S(i)
                elif q==0x8a22:syi=S(i)
                else:err='register %x'%q;break
            elif o in CV:cr[CV[o]]=i;pc+=4
            elif o==0x0653:sa+=S(i);pc+=4
            elif o==0x0654:da+=S(i);pc+=4
            elif o==0xd554:da+=152;pc+=2
            elif o==0x34bc:em[0]=i;pc+=4
            elif o==0x32bc:em[2]=i;pc+=4
            elif o==0x24bc:em[0]=i;em[1]=W(pc+4);pc+=6
            elif o==0x357c and W(pc+4)==2:em[1]=i;pc+=6
            elif o==0x3a80:armed=True;pc+=2
            elif o in GO and armed:
                pc+=2;armed=False;c=cr[GO[o]];sk=c&15;fx=c>>7&1;nf=c>>6&1
                for pl in range(4):
                    buf=0;reads=xc+fx-nf;k=0
                    def rd():
                        global sa,k
                        t=W(sa);k+=1;sa+=syi if k==reads else 2;return t
                    if fx:buf=rd()
                    for x in range(xc):
                        last=x==xc-1;buf=(buf<<16)&0xffffffff
                        if not(last and nf):buf|=rd()
                        m=em[0] if x==0 else em[2] if last else em[1];val=(buf>>sk)&0xffff;z=scr.get(da,(0,0));scr[da]=(z[0]&~m|val&m,z[1]|m);da+=dyi if last else 8
            else:err='op %x'%o;break
        if not err:
            for y in range(h):
                for x in range(g+1):
                    pr=[]
                    for k in range(5):
                        e=0xffff if k==0 else 0;hi=W(src+y*st+(x-1)*10+2*k) if x else e;lo=W(src+y*st+x*10+2*k) if x<g else e;pr.append(((hi<<16|lo)>>s)&0xffff)
                    sol=~pr[0]&0xffff
                    for k in range(4):
                        c,m=scr.pop(y*160+x*8+2*k,(0,0))
                        if m!=sol or c&m!=pr[1+k]&sol:err=err or 'line %d word %d plane %d mask %04x is %04x'%(y,x,k,sol,m)
            if scr:err=err or 'more'
        if err:
            bad+=1
            if bad<12:print('%dx%d'%(w,h),'shift',s,err)
print('pictures',len(pics),'without code',none,'pieces of code run',tot,'wrong',bad,'memory %dK'%((U-L(sy['CSWP']))//1024))
for n in('SCR0','SCR1','SCR2'):
    q=L(sy[n]);print(n,hex(q),'crosses' if q>>16!=(q+31999)>>16 else 'ok',end='  ')
print()
