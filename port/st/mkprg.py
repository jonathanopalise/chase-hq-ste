import sys,struct,subprocess
# link ELF (absolute base 0 + relocs) -> PRG
def run(*a):subprocess.run(a,check=True)
def mk(src,out,defs=()):
    run('m68k-linux-gnu-as','-m68000','--register-prefix-optional' if False else '-m68000',*defs,'-o','o.o',src)
    bins=[]
    for base in(0,0x12340000+0):
        run('m68k-linux-gnu-ld','-Ttext',hex(base),'--oformat','binary','-e','0','-T','flat.ld','--defsym','BASE=%d'%base,'-o','o%d.bin'%len(bins),'o.o');bins.append(open('o%d.bin'%len(bins),'rb').read())
    a,b=bins; assert len(a)==len(b)
    if len(a)&1:a+=b'\0';b+=b'\0'
    rel=[];i=0
    # find relocated longs: differences of 0x12340000 in the high word
    while i<len(a)-3:
        if a[i:i+4]!=b[i:i+4] and a[i]!=b[i]:
            x=struct.unpack('>I',a[i:i+4])[0];y=struct.unpack('>I',b[i:i+4])[0]
            assert (y-x)&0xffffffff==0x12340000,(hex(i),hex(x),hex(y));rel.append(i);i+=4
        else:i+=1
    t=b''
    if rel:
        t=struct.pack('>I',rel[0]);p=rel[0]
        for r in rel[1:]:
            d=r-p
            while d>254:t+=b'\1';d-=254
            t+=bytes([d]);p=r
        t+=b'\0'
    else:t=b'\0\0\0\0'
    bss=int(subprocess.run(['m68k-linux-gnu-nm','o.o'],capture_output=True,text=True).stdout.split('bss_size')[0].split()[-2],16) if 'bss_size' in subprocess.run(['m68k-linux-gnu-nm','o.o'],capture_output=True,text=True).stdout else 0
    open(out,'wb').write(struct.pack('>HIIIIIIH',0x601a,len(a),0,bss,0,0,0,0)+a+t)
    return len(a),len(rel),bss
if __name__=='__main__':print(mk(sys.argv[1],sys.argv[2]))
