import sys,struct,subprocess
def run(*a):subprocess.run(a,check=True)
def mk(src,out,defs=(),base0=None):
    run('m68k-linux-gnu-as','-m68000',*defs,'-o','m.o',src)
    bins=[]
    for base in(0,0x12340000):
        run('m68k-linux-gnu-ld','-Ttext',hex(base),'-e','0','-T','prg.ld','--defsym','BASE=%d'%base,'-o','m%d.elf'%len(bins),'m.o')
        run('m68k-linux-gnu-objcopy','-O','binary','-j','.text','m%d.elf'%len(bins),'m.bin');bins.append(open('m.bin','rb').read())
    nm=dict((l.split()[2],int(l.split()[0],16)) for l in subprocess.run(['m68k-linux-gnu-nm','m0.elf'],capture_output=True,text=True).stdout.splitlines())
    assert nm.get('POOL2',0)-nm.get('SNAP',0) in(0,65536),'POOL2 has to follow SNAP'
    a,b=bins;assert len(a)==len(b) and len(a)%4==0
    rel=[];i=0
    while i<len(a)-3:
        if a[i]!=b[i]:
            x=struct.unpack('>I',a[i:i+4])[0];y=struct.unpack('>I',b[i:i+4])[0];assert (y-x)&0xffffffff==0x12340000,(hex(i),hex(x),hex(y));rel.append(i);i+=4
        else:i+=1
    t=struct.pack('>I',rel[0]);p=rel[0]
    for r in rel[1:]:
        d=r-p
        while d>254:t+=b'\1';d-=254
        t+=bytes([d]);p=r
    t+=b'\0'
    bss=nm['BSSEND']-len(a)
    open(out,'wb').write(struct.pack('>HIIIIIIH',0x601a,len(a),0,bss,0,0,0,0)+a+t)
    print('text+data',len(a),'bss',bss,'total mem',len(a)+bss,'file',28+len(a)+len(t),'relocs',len(rel));return nm
if __name__=='__main__':mk(sys.argv[1],sys.argv[2],sys.argv[3:])
