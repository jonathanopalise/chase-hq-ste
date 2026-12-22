import sys,subprocess,re
f,a,b=sys.argv[1],int(sys.argv[2],16),int(sys.argv[3],16)
d=open(f,'rb').read()[a:b];open('/tmp/x.bin','wb').write(d)
o=subprocess.run(['z80dasm','-a','-t','-g',hex(a),'/tmp/x.bin'],capture_output=True,text=True).stdout
for l in o.splitlines():
    m=re.match(r'(.*?)\t+;([0-9a-f]{4})\t([0-9a-f ]*)',l)
    if m and not (m[3].strip()=="00"):print(m[2],m[3].ljust(12),m[1].strip())
