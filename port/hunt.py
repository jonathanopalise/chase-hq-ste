import sys,re,glob,os
D=sys.argv[1];os.chdir(D)
sym={l.split()[2]:int(l.split()[0],16) for l in open('t.sym') if len(l.split())==3}
out={}
for f in glob.glob('r*.bin'):
    v=int(f[1:-4]);ram=open(f,'rb').read();z=int.from_bytes(ram[sym['RAMB']:sym['RAMB']+4],'big');m=ram[z:z+65536]
    fl=[]
    if m[0x23a9]==0xcd:fl.append('tunnel')
    if m[0x1766]==2:fl.append('fade')
    for k in range(6):
        r=0x16b8+20*k
        x=int.from_bytes(m[r+2:r+4],'little');x-=65536*(x>32767)
        if m[r] not in(0,) and m[r+7]==0 and m[r+1]<12 and (-60<x<0 or 200<x<288):fl.append('car%d@seg%d'%(x,m[r+1]))
    if fl:out[v]=fl
for v in sorted(out):print(v,out[v])
